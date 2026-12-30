import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/repositories/auth_repository.dart';
import 'widgets/auth_card_page.dart';
import 'widgets/auth_form.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _emailSent = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    final mustConfirm = await ref
        .read(authRepositoryProvider)
        .signUp(
          fullName: _name.text.trim(),
          email: _email.text.trim(),
          password: _password.text,
        );
    if (mounted && mustConfirm) setState(() => _emailSent = true);
  }

  @override
  Widget build(BuildContext context) {
    final logInButton = TextButton(
      // Sign up opens on top of the login page, so go back to that one
      onPressed: () =>
          context.canPop() ? context.pop() : context.go(AppRoutes.login),
      child: const Text('Log in'),
    );

    if (_emailSent) {
      return AuthCardPage(
        title: 'Almost done',
        subtitle: 'One more step to finish your account.',
        // Supabase gives the same answer if the email already has an account,
        // so this message has to fit both cases.
        child: EmptyState(
          icon: Icons.mark_email_read_outlined,
          title: 'Check your email',
          message:
              'If ${_email.text.trim()} is new here, we sent a link to confirm '
              'it. If you already have an account, just log in.',
          action: logInButton,
        ),
      );
    }

    return AuthCardPage(
      title: 'Create your account',
      subtitle: 'Join SmartBite and make every meal count.',
      child: Column(
        children: [
          AuthForm(
            buttonLabel: 'Create account',
            onSubmit: _signUp,
            fields: [
              AuthField(
                label: 'Full name',
                hint: 'Ayesha Khan',
                controller: _name,
                validator: validateName,
                keyboardType: TextInputType.name,
                autofillHints: const [AutofillHints.name],
              ),
              AuthField(
                label: 'Email address',
                hint: 'you@example.com',
                controller: _email,
                validator: validateEmail,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
              ),
              AuthField(
                label: 'Password',
                hint: 'At least 8 characters',
                controller: _password,
                validator: validateNewPassword,
                isPassword: true,
                autofillHints: const [AutofillHints.newPassword],
              ),
            ],
          ),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [const Text('Already have an account?'), logInButton],
          ),
        ],
      ),
    );
  }
}
