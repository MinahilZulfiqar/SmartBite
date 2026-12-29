import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

/// Asks before something important happens. True only when the person taps the
/// [action] button, so closing the dialog is always safe.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  bool isDanger = false,
}) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      scrollable: true, // for large text on small phones
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: isDanger
              ? FilledButton.styleFrom(backgroundColor: AppColors.danger)
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return answer ?? false;
}
