import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

/// The user's messages are purple on the right. The assistant's are white on
/// the left, with a small icon.
class ChatBubble extends StatelessWidget {
  const ChatBubble({super.key, required this.child, this.isFromUser = false});

  final Widget child;
  final bool isFromUser;

  @override
  Widget build(BuildContext context) {
    const corner = Radius.circular(AppRadius.medium);

    return Row(
      mainAxisAlignment: isFromUser
          ? MainAxisAlignment.end
          : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: AppSpacing.sm,
      children: [
        if (isFromUser)
          const SizedBox(width: AppSpacing.xl) // never the full width
        else
          const AssistantIcon(size: 28),
        Flexible(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isFromUser ? AppColors.primary : AppColors.surface,
              border: isFromUser ? null : Border.all(color: AppColors.border),
              // One sharp corner points to who is talking
              borderRadius: BorderRadius.only(
                topLeft: corner,
                topRight: corner,
                bottomLeft: isFromUser ? corner : Radius.zero,
                bottomRight: isFromUser ? Radius.zero : corner,
              ),
            ),
            child: DefaultTextStyle.merge(
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: isFromUser ? Colors.white : AppColors.textDark,
                height: 1.4,
              ),
              child: child,
            ),
          ),
        ),
        if (!isFromUser) const SizedBox(width: AppSpacing.lg),
      ],
    );
  }
}

/// Purple circle with stars.
class AssistantIcon extends StatelessWidget {
  const AssistantIcon({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: AppColors.primaryLight,
      child: Icon(
        Icons.auto_awesome,
        size: size * 0.6,
        color: AppColors.primary,
      ),
    );
  }
}
