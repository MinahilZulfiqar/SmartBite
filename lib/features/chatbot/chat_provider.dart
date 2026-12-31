import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show FunctionException, FunctionsFetchException;

import '../../core/utils/formats.dart';
import '../../data/models/budget_plan.dart' show maxPeople;
import '../../data/models/chat_search.dart';
import '../../data/models/restaurant.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/chat_repository.dart';
import '../../data/repositories/restaurant_repository.dart';

/// One bubble in the chat.
class ChatMessage {
  const ChatMessage.fromUser(this.text)
    : isFromUser = true,
      isError = false,
      result = null;

  const ChatMessage.answer(this.text, this.result)
    : isFromUser = false,
      isError = false;

  const ChatMessage.error(this.text)
    : isFromUser = false,
      isError = true,
      result = null;

  final String text;
  final bool isFromUser;
  final bool isError; // shows "Try again" and "Open Explore"
  final ChatResult? result; // the cards under an answer
}

class ChatState {
  const ChatState({this.messages = const [], this.isWaiting = false});

  final List<ChatMessage> messages;
  final bool isWaiting; // the AI is busy
}

/// Runs the three steps of the chatbot: the AI understands the message, our
/// own code finds real restaurants, and the AI writes a reply about them.
/// The chat is forgotten when the app closes.
class ChatNotifier extends Notifier<ChatState> {
  ChatFilters? _earlier; // what the last food question was about
  int _chat = 0; // changes with "New chat", so old answers are dropped

  @override
  ChatState build() {
    // Runs again after a login or logout, so the next person who uses this
    // phone does not see the chat
    ref.watch(userIdProvider);
    _chat++;
    _earlier = null;
    return const ChatState();
  }

  Future<void> send(String text) async {
    final message = text.trim();
    if (message.isEmpty || state.isWaiting) return;
    await _answer([...state.messages, ChatMessage.fromUser(message)]);
  }

  /// Asks the last question again after an error.
  Future<void> tryAgain() async {
    if (state.isWaiting || !(state.messages.lastOrNull?.isError ?? false)) {
      return;
    }
    await _answer(state.messages.sublist(0, state.messages.length - 1));
  }

  void startNewChat() => ref.invalidateSelf();

  /// Answers the last of these [messages].
  Future<void> _answer(List<ChatMessage> messages) async {
    final chat = _chat;
    state = ChatState(messages: messages, isWaiting: true);
    final answer = await _findAnswer(messages.last.text);
    // The user may have started a new chat in the meantime
    if (!ref.mounted || chat != _chat) return;
    if (answer.result case final result? when result.filters.isAboutFood) {
      _earlier = result.filters;
    }
    state = ChatState(messages: [...messages, answer]);
  }

  Future<ChatMessage> _findAnswer(String message) async {
    final chat = ref.read(chatRepositoryProvider);
    final ChatResult result;
    final now = DateTime.now();
    try {
      final restaurants = await _loadRestaurants();
      result = searchForChat(
        restaurants,
        await _understand(message, restaurants),
        now,
      );
    } catch (error) {
      debugPrint('Chat failed: $error');
      return ChatMessage.error(
        // The function answered, so the internet works. A "fetch" error means
        // that the message never reached it.
        error is FunctionException && error is! FunctionsFetchException
            ? 'The assistant is busy right now. Please wait a minute and try '
                  'again, or search in Explore.'
            : 'I need internet to answer. Check your connection and try '
                  'again. Search in Explore also works offline.',
      );
    }

    final facts = result.factsForAi(now);
    if (facts == null) return ChatMessage.answer(ownReply(result), result);
    try {
      return ChatMessage.answer(await chat.writeReply(message, facts), result);
    } catch (error) {
      // We already have the restaurants, so show them with our own text
      debugPrint('Chat reply failed: $error');
      return ChatMessage.answer(ownReply(result), result);
    }
  }

  Future<ChatFilters> _understand(
    String message,
    List<Restaurant> restaurants,
  ) async {
    final earlier = _earlier;
    // "4 people" after a question with a budget: the same question for 4
    if (earlier != null && earlier.budget > 0) {
      if (peopleIn(message) case final people?) {
        return earlier.withPeople(people);
      }
    }
    final understood = await ref
        .read(chatRepositoryProvider)
        .understand(
          message,
          areas: {for (final place in restaurants) place.area}.toList(),
          earlier: earlier,
        );
    return addNamedPlaces(
      completeFilters(understood, message, restaurants, earlier: earlier),
      message,
      restaurants,
      earlier: earlier,
    );
  }

  Future<List<Restaurant>> _loadRestaurants() {
    if (ref.read(publishedRestaurantsProvider).hasError) {
      ref.invalidate(publishedRestaurantsProvider); // load them again
    }
    return ref.read(publishedRestaurantsProvider.future);
  }
}

/// The app's own text, for questions that need no AI, or when the AI could not
/// write the reply.
String ownReply(ChatResult result) {
  final filters = result.filters;
  return switch (result.type) {
    ChatResultType.notAboutFood =>
      'I can help you find food in Lahore. Tell me a dish, an area or your '
          'budget.',
    ChatResultType.needsDetails =>
      'What would you like to eat? You can also tell me an area or your '
          'total budget.',
    ChatResultType.tooManyPeople =>
      'I can plan a meal for up to $maxPeople people. For a bigger group, '
          'please call the restaurant.',
    ChatResultType.unknownArea =>
      'SmartBite has no restaurants in ${filters.area} yet.',
    ChatResultType.nothingFound =>
      'I could not find that. Try another dish or area.',
    ChatResultType.noDeals =>
      'I could not find an active deal for this right now.',
    ChatResultType.overBudget =>
      'Nothing fits this budget. The lowest budget that works for '
          '${peopleText(result.lowestPlan!.request.people)} is '
          '${formatRupees(result.lowestPlan!.total)}.',
    ChatResultType.meals =>
      'Here is what fits your budget of ${formatRupees(filters.budget)}.',
    ChatResultType.dishes => _dishesText(result),
    ChatResultType.places when result.isDishMissing =>
      'I could not find "${filters.search}" at '
          '${result.places.map((place) => place.name).join(' or ')}. You can '
          'open the full menu there.',
    ChatResultType.places when result.noMealNow =>
      'These places match, but I could not plan a meal for your budget.',
    ChatResultType.places when result.asksForPeople =>
      'At these places a typical dish is within '
          '${formatRupees(filters.budget)}. For how many people is it? Then I '
          'can plan a meal close to your budget.',
    ChatResultType.places => 'Here is what I found.',
  };
}

/// "GRUB SHACK has 3 dishes for "burger" within Rs. 1,500."
String _dishesText(ChatResult result) {
  final wish =
      '"${result.filters.search}" within '
      '${formatRupees(result.filters.budget)}';
  if (result.totalFound > 1) {
    final isMore = result.totalFound > result.dishes.length;
    return '${result.totalFound} places have $wish.'
        '${isMore ? ' Here are ${result.dishes.length} of them.' : ''}';
  }
  final (:restaurant, :dishes) = result.dishes.single;
  final count = dishes.length == 1 ? '1 dish' : '${dishes.length} dishes';
  return '${restaurant.name} has $count for $wish.';
}

final chatProvider = NotifierProvider<ChatNotifier, ChatState>(
  ChatNotifier.new,
);
