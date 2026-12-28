import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/empty_state.dart';
import '../../data/repositories/auth_repository.dart';
import 'widgets/auth_card_page.dart';
import 'widgets/auth_form.dart';

/// Step 1 of a password reset: ask for the email and send a link.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _email = TextEditingController();
  bool _emailSent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _sendLink() async {
    await ref
        .read(authRepositoryProvider)
        .sendPasswordReset(_email.text.trim());
    if (mounted) setState(() => _emailSent = true);
  }

  @override
  Widget build(BuildContext context) {
    return AuthCardPage(
      title: 'Forgot password?',
      subtitle: 'We will email you a link to choose a new one.',
      child: _emailSent
          ? EmptyState(
              icon: Icons.mark_email_read_outlined,
              title: 'Check your email',
              // "If" keeps it private whether an email has an account.
              message:
                  'If ${_email.text.trim()} has an account, a link is on its '
                  'way. Open it on this phone.',
            )
          : AuthForm(
              buttonLabel: 'Send link',
              onSubmit: _sendLink,
              fields: [
                AuthField(
                  label: 'Email address',
                  hint: 'you@example.com',
                  controller: _email,
                  validator: validateEmail,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                ),
              ],
            ),
    );
  }
}
