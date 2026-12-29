import 'package:material_ui/material_ui.dart';

import 'confirm_dialog.dart';

/// Checks all fields. If something is wrong, it scrolls to the first problem,
/// because that can be far away from the button.
bool checkForm(GlobalKey<FormState> formKey) {
  final problems = formKey.currentState!.validateGranularly();
  if (problems.isEmpty) return true;
  Scrollable.ensureVisible(
    problems.first.context,
    alignment: 0.2,
    duration: const Duration(milliseconds: 300),
  );
  return false;
}

/// Asks before leaving a form that is not saved.
class FormGuard extends StatelessWidget {
  const FormGuard({
    super.key,
    required this.hasChanges,
    required this.isSaving,
    required this.child,
  });

  final bool hasChanges;
  final bool isSaving;
  final Widget child;

  Future<void> _askToLeave(BuildContext context) async {
    final isSure = await confirm(
      context,
      title: 'Leave without saving?',
      message: 'Your changes will be lost.',
      action: 'Leave',
      isDanger: true,
    );
    if (isSure && context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    // Stops the back button when there is something to lose
    canPop: !hasChanges && !isSaving,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop && !isSaving) _askToLeave(context);
    },
    child: child,
  );
}
