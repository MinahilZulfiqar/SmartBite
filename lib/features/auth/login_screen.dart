import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/auth_repository.dart';
import 'widgets/auth_form.dart';

/// The first screen for people who are not logged in.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  // After a login, the router notices it and opens Home by itself, or
  // the page where the person tapped a heart.
  Future<void> _logIn() => ref
      .read(authRepositoryProvider)
      .logIn(email: _email.text.trim(), password: _password.text);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: AppColors.textMuted);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The name is written below, so screen readers can skip this.
                Image.asset(
                  'assets/images/logo.png',
                  height: 72,
                  excludeFromSemantics: true,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'SmartBite',
                  textAlign: TextAlign.center,
                  style: text.headlineMedium?.copyWith(
                    color: AppColors.primary,
                  ),
                ),
                Text(
                  'Find what to eat, within your budget',
                  textAlign: TextAlign.center,
                  style: muted,
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('Welcome back', style: text.headlineMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Log in to discover your next favorite meal.',
                  style: muted,
                ),
                const SizedBox(height: AppSpacing.lg),
                AuthForm(
                  buttonLabel: 'Log In',
                  onSubmit: _logIn,
                  fields: [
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
                      hint: 'Enter your password',
                      controller: _password,
                      validator: validatePassword,
                      isPassword: true,
                      autofillHints: const [AutofillHints.password],
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () => context.push(AppRoutes.forgotPassword),
                  child: const Text('Forgot password?'),
                ),
                // Wrap moves the button to a new line if the text is large
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text("Don't have an account?", style: muted),
                    TextButton(
                      onPressed: () => context.push(AppRoutes.signUp),
                      child: const Text('Sign up'),
                    ),
                  ],
                ),
                Row(
                  children: [
                    const Expanded(child: Divider()),
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Text('or', style: muted),
                    ),
                    const Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  // Back to the page with the heart, if people came from there
                  onPressed: () => context.canPop()
                      ? context.pop()
                      : context.go(AppRoutes.home),
                  child: const Text('Continue as guest'),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Icon(
                      Icons.admin_panel_settings_outlined,
                      size: 20,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text('Platform administrator?', style: muted),
                    TextButton(
                      onPressed: () => context.go(AppRoutes.adminLogin),
                      child: const Text('Log in here'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
