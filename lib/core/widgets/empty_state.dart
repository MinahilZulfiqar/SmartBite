import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Icon, title and short message for a screen that has nothing to show, or
/// that could not load. Every screen uses it, so they always look the same.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;

  /// Optional button under the message, such as "Try again".
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // Purple in the app, navy in the admin area
    final colors = Theme.of(context).colorScheme;

    return Center(
      // Scrolls if the phone uses very large text
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: [
            CircleAvatar(
              radius: 40,
              backgroundColor: colors.secondaryContainer,
              child: Icon(icon, size: 36, color: colors.onSecondaryContainer),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(title, style: text.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
            ),
            if (action != null) ...[
              const SizedBox(height: AppSpacing.md),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
