import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import 'chat_provider.dart';
import 'widgets/chat_bubble.dart';
import 'widgets/chat_results.dart';

/// The AI Assistant tab. The steps behind it are in chat_provider.dart.
class ChatbotScreen extends ConsumerStatefulWidget {
  const ChatbotScreen({super.key});

  @override
  ConsumerState<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends ConsumerState<ChatbotScreen> {
  final _text = TextEditingController();
  final _lastQuestionKey = GlobalKey();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send(String message) {
    if (message.trim().isEmpty || ref.read(chatProvider).isWaiting) return;
    _text.clear();
    FocusScope.of(context).unfocus(); // more room for the answer
    ref.read(chatProvider.notifier).send(message);
  }

  /// Puts the last question at the top, so a long answer is read from its
  /// start.
  void _scrollToLastQuestion() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_lastQuestionKey.currentContext case final question?) {
        Scrollable.ensureVisible(
          question,
          duration: const Duration(milliseconds: 300),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final chat = ref.watch(chatProvider);
    ref.listen(chatProvider, (before, now) => _scrollToLastQuestion());

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          spacing: AppSpacing.sm,
          children: [
            AssistantIcon(size: 36),
            Flexible(child: Text('SmartBite AI')),
          ],
        ),
        actions: [
          if (chat.messages.isNotEmpty)
            IconButton(
              onPressed: ref.read(chatProvider.notifier).startNewChat,
              tooltip: 'New chat',
              icon: const Icon(Icons.add_comment_outlined),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.md,
                children: _buildMessages(chat),
              ),
            ),
          ),
          _MessageField(
            controller: _text,
            canSend: !chat.isWaiting,
            onSend: _send,
          ),
        ],
      ),
    );
  }

  List<Widget> _buildMessages(ChatState chat) {
    final lastQuestion = chat.messages.lastIndexWhere((m) => m.isFromUser);

    return [
      const ChatBubble(
        child: Text(
          'Hi! Tell me what you are craving, your budget, or where you want to '
          'eat.',
        ),
      ),
      if (chat.messages.isEmpty) _Examples(onTap: _send),
      for (final (index, message) in chat.messages.indexed) ...[
        // The newest answer is also read out by screen readers
        Semantics(
          key: index == lastQuestion ? _lastQuestionKey : null,
          liveRegion: !message.isFromUser && index == chat.messages.length - 1,
          child: ChatBubble(
            isFromUser: message.isFromUser,
            child: Text(message.text),
          ),
        ),
        if (message.result case final result?
            when result.meals.isNotEmpty ||
                result.dishes.isNotEmpty ||
                result.places.isNotEmpty ||
                result.lowestPlan != null)
          ChatResults(result: result),
        // Only under the newest message, because older ones are answered
        if (message.isError && index == chat.messages.length - 1)
          const _ErrorButtons(),
      ],
      if (chat.isWaiting) const _WaitingBubble(),
    ];
  }
}

/// Questions to tap, so people see what they can ask.
class _Examples extends StatelessWidget {
  const _Examples({required this.onTap});

  final ValueChanged<String> onTap;

  static const _questions = [
    'Dinner for 4 under Rs. 3,000',
    'Where can I get karahi?',
    'Coffee shops in DHA',
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        for (final question in _questions)
          ActionChip(label: Text(question), onPressed: () => onTap(question)),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Your messages are sent to an AI service. Please do not write '
          'personal details, such as your name or phone number.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _WaitingBubble extends StatelessWidget {
  const _WaitingBubble();

  @override
  Widget build(BuildContext context) {
    return const ChatBubble(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.sm,
        children: [
          SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          Flexible(child: Text('Looking for food...')),
        ],
      ),
    );
  }
}

class _ErrorButtons extends ConsumerWidget {
  const _ErrorButtons();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        FilledButton(
          onPressed: ref.read(chatProvider.notifier).tryAgain,
          child: const Text('Try again'),
        ),
        OutlinedButton(
          onPressed: () => context.go(AppRoutes.explore),
          child: const Text('Open Explore'),
        ),
      ],
    );
  }
}

/// The text field and send button at the bottom.
class _MessageField extends StatelessWidget {
  const _MessageField({
    required this.controller,
    required this.canSend,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool canSend;
  final ValueChanged<String> onSend;

  static const _maxLetters = 300; // our Supabase function refuses more

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: AppSpacing.sm,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 4,
              // Shows "send" on the keyboard instead of a new line
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.send,
              textCapitalization: TextCapitalization.sentences,
              inputFormatters: [LengthLimitingTextInputFormatter(_maxLetters)],
              onEditingComplete: () => onSend(controller.text),
              decoration: const InputDecoration(hintText: 'Ask about food...'),
            ),
          ),
          IconButton.filled(
            onPressed: canSend ? () => onSend(controller.text) : null,
            tooltip: 'Send',
            style: IconButton.styleFrom(
              minimumSize: const Size.square(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.small),
              ),
            ),
            icon: const Icon(Icons.send),
          ),
        ],
      ),
    );
  }
}
