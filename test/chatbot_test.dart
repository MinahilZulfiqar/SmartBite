import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/core/widgets/restaurant_card.dart';
import 'package:smartbite/data/models/chat_search.dart';
import 'package:smartbite/data/models/menu.dart';
import 'package:smartbite/data/models/opening_hours.dart';
import 'package:smartbite/data/models/restaurant.dart';
import 'package:smartbite/features/budget/widgets/budget_plan_card.dart';
import 'package:smartbite/features/chatbot/widgets/dish_list_card.dart';
import 'package:smartbite/features/restaurant/restaurant_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show FunctionException, FunctionsFetchException;

import 'fakes.dart';

Restaurant place(
  String name,
  String area, {
  OpeningHours hours = const OpeningHours({}),
}) => Restaurant(
  openingHours: hours,
  id: name,
  name: name,
  category: Category.desi,
  area: area,
  menus: const [
    Menu(
      id: 'm',
      name: 'Main menu',
      items: [
        MenuItem(
          id: 'k',
          name: 'Chicken Karahi',
          portion: Portion.full,
          price: 2300,
          course: Course.main,
          serves: 4,
        ),
      ],
    ),
  ],
);

final dera = place('Lahori Dera', 'Fort Road');
const karahi = ChatFilters(search: 'karahi', people: 4, budget: 3000);

void main() {
  late FakeChatRepository chat;
  setUp(() => chat = FakeChatRepository());

  Future<void> openChat(
    WidgetTester tester, {
    FakeRestaurantRepository? restaurants,
    FakeAuthRepository? auth,
    Size size = const Size(400, 800),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      testApp(
        chat: chat,
        auth: auth,
        restaurants:
            restaurants ?? FakeRestaurantRepository(() async => [dera]),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('AI Assistant'));
    await tester.pumpAndSettle();
  }

  Future<void> ask(WidgetTester tester, String message) async {
    await tester.enterText(find.byType(TextField).last, message);
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder button) async {
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('A budget question shows the reply and a real meal', (
    tester,
  ) async {
    chat.onUnderstand = (_) async => karahi;
    await openChat(tester);
    await ask(tester, '  karahi for 4 under 3000 ');

    expect(chat.messages, ['karahi for 4 under 3000']);
    expect(chat.areas, ['Fort Road']);
    expect(chat.facts.single['budget'], 3000);
    expect(find.text('A reply from the AI.'), findsOneWidget);
    expect(find.text('Rs. 2,300'), findsWidgets);
    expect(find.text('Coffee shops in DHA'), findsNothing); // examples gone

    await tap(tester, find.byType(BudgetPlanCard));
    expect(find.byType(RestaurantScreen), findsOneWidget);
  });

  testWidgets('An example can be tapped, and a new chat starts empty', (
    tester,
  ) async {
    await openChat(tester);
    await tap(tester, find.text('Where can I get karahi?'));
    expect(chat.messages, ['Where can I get karahi?']);
    expect(find.textContaining('I can help you find food'), findsOneWidget);
    expect(chat.facts, isEmpty); // our own text, so no second request

    await tap(tester, find.byTooltip('New chat'));
    expect(find.textContaining('I can help you find food'), findsNothing);
    expect(find.text('Where can I get karahi?'), findsOneWidget); // example
  });

  testWidgets('While waiting: a sign, no second message, and new chat drops '
      'the old answer', (tester) async {
    final answer = Completer<ChatFilters>();
    chat.onUnderstand = (_) => answer.future;
    await openChat(tester);
    await tester.enterText(find.byType(TextField).last, 'karahi');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Looking for food...'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'pizza');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump();
    expect(chat.messages, ['karahi']);
    // The text is still there, so nothing is lost
    expect(find.text('pizza'), findsOneWidget);

    await tester.tap(find.byTooltip('New chat'));
    await tester.pumpAndSettle();
    answer.complete(karahi);
    await tester.pumpAndSettle();
    expect(find.byType(BudgetPlanCard), findsNothing);
    expect(find.text('Looking for food...'), findsNothing);
  });

  testWidgets('Remembers the last food question, also after "thanks"', (
    tester,
  ) async {
    chat.onUnderstand = (message) async =>
        message == 'thanks' ? const ChatFilters(isAboutFood: false) : karahi;
    await openChat(tester);
    await ask(tester, 'karahi for 4');
    await ask(tester, 'thanks');
    await ask(tester, 'and in Gulberg?');
    expect(chat.earlier.first, isNull);
    expect(chat.earlier[1]!.search, 'karahi');
    expect(chat.earlier[2]!.search, 'karahi');

    await tap(tester, find.byTooltip('New chat'));
    await ask(tester, 'hello');
    expect(chat.earlier.last, isNull);
  });

  testWidgets('Both AIs busy: try again or open Explore', (tester) async {
    chat.onUnderstand = (_) async => throw const FunctionException(status: 503);
    await openChat(tester);
    await ask(tester, 'karahi');
    expect(find.textContaining('busy right now'), findsOneWidget);

    chat.onUnderstand = (_) async => karahi;
    await tap(tester, find.text('Try again'));
    expect(chat.messages, ['karahi', 'karahi']);
    expect(find.textContaining('busy right now'), findsNothing);
    expect(find.byType(BudgetPlanCard), findsOneWidget);

    chat.onUnderstand = (_) async => throw TimeoutException('slow');
    await ask(tester, 'pizza');
    expect(find.textContaining('I need internet to answer'), findsOneWidget);
    await tap(tester, find.text('Open Explore'));
    expect(find.text('Restaurant, cuisine or dish'), findsOneWidget);
  });

  testWidgets('Restaurants that did not load are loaded again', (tester) async {
    final restaurants = FakeRestaurantRepository(() async => throw 'offline');
    chat.onUnderstand = (_) async => karahi;
    await openChat(tester, restaurants: restaurants);
    await ask(tester, 'karahi');
    expect(find.textContaining('I need internet to answer'), findsOneWidget);
    restaurants.load = () async => [dera];
    await tap(tester, find.text('Try again'));
    expect(find.byType(BudgetPlanCard), findsOneWidget);
  });

  testWidgets('Offline: says that it needs internet, not busy', (tester) async {
    // This is what Supabase gives when there is no internet
    chat.onUnderstand = (_) async => throw const FunctionsFetchException();
    await openChat(tester);
    await ask(tester, 'karahi');
    expect(find.textContaining('I need internet to answer'), findsOneWidget);
    expect(find.textContaining('busy right now'), findsNothing);
    expect(find.text('Open Explore'), findsOneWidget);
  });

  testWidgets('Reply fails: our own text with the cards', (tester) async {
    chat.onUnderstand = (_) async => karahi;
    chat.onReply = () async => throw const FunctionException(status: 503);
    await openChat(tester);
    await ask(tester, 'karahi');
    expect(
      find.text('Here is what fits your budget of Rs. 3,000.'),
      findsOneWidget,
    );
    expect(find.byType(BudgetPlanCard), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('Says for how many people, and asks when it does not know', (
    tester,
  ) async {
    chat.onUnderstand = (_) async =>
        const ChatFilters(category: Category.desi, budget: 3000);
    await openChat(tester);
    await ask(tester, 'desi under 3000');
    expect(find.textContaining('For how many people is it?'), findsOneWidget);
    expect(find.byType(RestaurantCard), findsOneWidget);
    expect(chat.facts, isEmpty); // the app's own text

    // The app reads the answer itself and keeps the rest of the question
    await ask(tester, '4 people');
    expect(chat.messages, ['desi under 3000']);
    expect(find.text('For 4 people within Rs. 3,000'), findsOneWidget);
    expect(find.byType(BudgetPlanCard), findsOneWidget);
  });

  testWidgets('Closed for the night: a meal and when it opens', (tester) async {
    final opening = DateTime.now().add(const Duration(hours: 2));
    chat.onUnderstand = (_) async => karahi;
    await openChat(
      tester,
      restaurants: FakeRestaurantRepository(
        () async => [
          place(
            'Night Dera',
            'Gulberg',
            hours: OpeningHours({
              opening.weekday: (
                open: opening.hour * 60 + opening.minute,
                close: (opening.hour * 60 + opening.minute + 30) % 1440,
              ),
            }),
          ),
        ],
      ),
    );
    await ask(tester, 'karahi for 4 under 3000');
    expect(find.byType(BudgetPlanCard), findsOneWidget);
    expect(find.textContaining('Closed now • opens'), findsOneWidget);

    // Without a budget it is a place card, with the same label
    chat.onUnderstand = (_) async => const ChatFilters(search: 'karahi');
    await ask(tester, 'karahi');
    expect(find.byType(RestaurantCard), findsOneWidget);
    expect(find.textContaining('Closed now • opens'), findsNWidgets(2));
  });

  testWidgets('Every way the reply can fail still shows the cards', (
    tester,
  ) async {
    await openChat(tester);
    final failures = <Object>[
      const FunctionException(status: 503), // both AIs are busy
      TimeoutException('slow'),
      Exception('no internet'),
      TypeError(), // a strange answer
    ];
    for (final (index, failure) in failures.indexed) {
      chat.onReply = () async => throw failure;
      chat.onUnderstand = (_) async => const ChatFilters(search: 'karahi');
      await ask(tester, 'karahi $index');
      expect(find.text('Here is what I found.'), findsOneWidget);
      expect(find.byType(RestaurantCard), findsOneWidget);
      expect(find.text('Try again'), findsNothing);
      await tap(tester, find.byTooltip('New chat'));
    }
  });

  testWidgets('A dish list is short, also with many places and dishes', (
    tester,
  ) async {
    Restaurant shop(int number, int dishes) => Restaurant(
      id: '$number',
      name: 'Shop $number',
      category: Category.fastFood,
      area: 'Gulberg',
      menus: [
        Menu(
          id: 'm',
          name: 'Main menu',
          items: [
            for (var i = 1; i <= dishes; i++)
              MenuItem(
                id: '$number-$i',
                name: 'Burger $number$i',
                portion: i == 1 ? Portion.half : Portion.full,
                price: 100 * number + i,
              ),
          ],
        ),
      ],
    );
    chat.onUnderstand = (_) async =>
        const ChatFilters(search: 'burger', budget: 1500);
    await openChat(
      tester,
      restaurants: FakeRestaurantRepository(() async => [shop(1, 7)]),
      size: const Size(360, 2400),
    );
    await ask(tester, 'burger under 1500');
    expect(
      find.text('Shop 1 has 7 dishes for "burger" within Rs. 1,500.'),
      findsOneWidget,
    );
    expect(find.text('Burger 11 (Half)'), findsOneWidget);
    expect(find.text('Burger 13'), findsOneWidget);
    expect(find.text('Burger 14'), findsNothing);
    expect(find.text('+4 more'), findsOneWidget);
    expect(find.byType(BudgetPlanCard), findsNothing);
    expect(chat.facts, isEmpty); // needs no second request to the AI
    await tap(tester, find.text('Shop 1'));
    expect(find.byType(RestaurantScreen), findsOneWidget);
  });

  testWidgets('A dish list with more than three places', (tester) async {
    chat.onUnderstand = (_) async =>
        const ChatFilters(search: 'karahi', budget: 3000);
    await openChat(
      tester,
      restaurants: FakeRestaurantRepository(
        () async => [for (var i = 1; i <= 5; i++) place('Place $i', 'Gulberg')],
      ),
      size: const Size(360, 2400),
    );
    await ask(tester, 'karahi under 3000');
    expect(
      find.text('5 places have "karahi" within Rs. 3,000. Here are 3 of them.'),
      findsOneWidget,
    );
    expect(find.byType(DishListCard), findsNWidgets(3));
    expect(find.text('See all 5 in Explore'), findsOneWidget);
  });

  testWidgets('A named restaurant stays in a follow-up, not in a new chat', (
    tester,
  ) async {
    final grub = place('GRUB SHACK', 'Gulberg');
    await openChat(
      tester,
      restaurants: FakeRestaurantRepository(() async => [dera, grub]),
    );
    chat.onUnderstand = (_) async => karahi;
    await ask(tester, 'karahi for 4 from grub shack under 3000');
    expect(find.text('GRUB SHACK'), findsOneWidget);
    expect(find.text('Lahori Dera'), findsNothing);

    const cheaper = ChatFilters(
      search: 'karahi',
      people: 4,
      budget: 2500,
      isFollowUp: true,
    );
    chat.onUnderstand = (_) async => cheaper;
    await ask(tester, 'and under 2500?');
    expect(find.text('Lahori Dera'), findsNothing);

    // A dish that it does not have
    chat.onUnderstand = (_) async => const ChatFilters(search: 'sushi');
    await ask(tester, 'sushi at grub shack');
    expect(
      find.textContaining('I could not find "sushi" at GRUB SHACK'),
      findsOneWidget,
    );

    await tap(tester, find.byTooltip('New chat'));
    chat.onUnderstand = (_) async => cheaper;
    await ask(tester, 'and under 2500?');
    expect(find.text('Lahori Dera'), findsOneWidget);
  });

  testWidgets('More than 50 people: says so, without a second request', (
    tester,
  ) async {
    chat.onUnderstand = (_) async =>
        const ChatFilters(people: 100, budget: 150000);
    await openChat(tester);
    await ask(tester, 'dinner for 100 people under 150000');
    expect(find.textContaining('up to 50 people'), findsOneWidget);
    expect(find.byType(BudgetPlanCard), findsNothing);
    expect(chat.facts, isEmpty);
  });

  testWidgets('Another area: the app says so, whatever the AI writes', (
    tester,
  ) async {
    chat.onUnderstand = (_) async =>
        const ChatFilters(search: 'karahi', area: 'Gulberg');
    await openChat(tester);
    await ask(tester, 'karahi in gulberg');
    expect(
      find.text('Nothing found in Gulberg. Showing other areas.'),
      findsOneWidget,
    );
    expect(find.text('Lahori Dera'), findsOneWidget);
  });

  testWidgets('A low budget shows the lowest one and its restaurant', (
    tester,
  ) async {
    chat.onUnderstand = (_) async =>
        const ChatFilters(search: 'karahi', people: 4, budget: 500);
    chat.onReply = () async => throw 'busy';
    await openChat(tester);
    await ask(tester, 'karahi for 4 under 500');
    expect(find.textContaining('for 4 people is Rs. 2,300'), findsOneWidget);
    expect(find.text('Lahori Dera'), findsOneWidget);
  });

  testWidgets('More than three places: see all in Explore', (tester) async {
    chat.onUnderstand = (_) async =>
        const ChatFilters(search: 'karahi', area: 'DHA');
    await openChat(
      tester,
      restaurants: FakeRestaurantRepository(
        () async => [
          for (final name in ['A1', 'B1', 'C1', 'D1'])
            place(name, 'DHA Phase 5'),
          dera,
        ],
      ),
    );
    await ask(tester, 'karahi in dha');
    await tap(tester, find.text('See all 4 in Explore'));
    expect(find.widgetWithText(TextField, 'karahi'), findsOneWidget);
    expect(find.textContaining('4 restaurants'), findsOneWidget);
  });

  testWidgets('The chat is empty after a logout', (tester) async {
    final auth = FakeAuthRepository(loggedIn: true);
    await openChat(tester, auth: auth);
    await ask(tester, 'my secret craving');
    await auth.logOut();
    await tester.pumpAndSettle();
    // Guests can stay on this tab, but they see a new chat
    expect(find.text('SmartBite AI'), findsOneWidget);
    expect(find.text('my secret craving'), findsNothing);
  });

  testWidgets('Fits a small phone with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    chat.onUnderstand = (_) async => karahi;
    await openChat(tester, size: const Size(320, 568));
    await ask(tester, 'karahi for 4 people please, somewhere near Fort Road');
    expect(tester.takeException(), isNull);
  });
}
