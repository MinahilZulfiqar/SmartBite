import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../data/repositories/auth_repository.dart';
import 'widgets/auth_card_page.dart';
import 'widgets/auth_form.dart';

/// Step 2 of a password reset. It opens from the link in the email, which has
/// already logged the person in.
class NewPasswordScreen extends ConsumerStatefulWidget {
  const NewPasswordScreen({super.key});

  @override
  ConsumerState<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends ConsumerState<NewPasswordScreen> {
  final _password = TextEditingController();
  final _repeat = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await ref.read(authRepositoryProvider).changePassword(_password.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Your password has been changed')),
    );
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    return AuthCardPage(
      title: 'New password',
      subtitle: 'Choose a new password for your account.',
      child: AuthForm(
        buttonLabel: 'Save password',
        onSubmit: _save,
        fields: [
          AuthField(
            label: 'New password',
            hint: 'At least 8 characters',
            controller: _password,
            validator: validateNewPassword,
            isPassword: true,
            autofillHints: const [AutofillHints.newPassword],
          ),
          AuthField(
            label: 'Repeat password',
            hint: 'Type it again',
            controller: _repeat,
            validator: (value) => value == _password.text
                ? null
                : 'The two passwords are not the same',
            isPassword: true,
            autofillHints: const [AutofillHints.newPassword],
          ),
        ],
      ),
    );
  }
}
