import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/auth_repository.dart';
import '../auth/widgets/auth_form.dart';

/// Login for admins. It uses the same accounts as the normal login. The
/// difference is where it goes next: the admin area, where AdminGate checks
/// the role.
class AdminLoginScreen extends ConsumerStatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  ConsumerState<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends ConsumerState<AdminLoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  // After a login, the router notices it and opens the dashboard by itself.
  Future<void> _logIn() => ref
      .read(authRepositoryProvider)
      .logIn(email: _email.text.trim(), password: _password.text);

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.adminLogin,
      // White time and battery icons, because the top is dark
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: AppColors.adminBlue,
          body: SafeArea(
            bottom: false, // the white panel goes down to the edge
            child: CustomScrollView(
              slivers: [
                const SliverToBoxAdapter(child: _Header()),
                // Fills the rest of the screen, and scrolls if it is too long
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _WhitePanel(
                    children: [
                      const _PanelTitle(),
                      const SizedBox(height: AppSpacing.md),
                      AuthForm(
                        buttonLabel: 'Log in as Administrator',
                        onSubmit: _logIn,
                        fields: [
                          AuthField(
                            label: 'Email address',
                            hint: 'admin@example.com',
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
                      const SizedBox(height: AppSpacing.sm),
                      const _RestrictedNote(),
                      const SizedBox(height: AppSpacing.sm),
                      TextButton.icon(
                        onPressed: () => context.go(AppRoutes.login),
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('Back to user login'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Back button, icon and title on the blue part.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: BackButton(
              color: Colors.white,
              style: _softSquare,
              onPressed: () => context.go(AppRoutes.login),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: Colors.white12,
              borderRadius: BorderRadius.circular(AppRadius.medium),
            ),
            child: const Icon(
              Icons.storefront_outlined,
              size: 32,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Administrator Login',
            textAlign: TextAlign.center,
            style: text.headlineMedium?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Manage SmartBite restaurants, menus and deals',
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: Colors.white),
          ),
        ],
      ),
    );
  }

  static final _softSquare = IconButton.styleFrom(
    backgroundColor: Colors.white12,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.small),
    ),
  );
}

class _WhitePanel extends StatelessWidget {
  const _WhitePanel({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg).copyWith(
        // Keeps the last button above the phone's navigation bar
        bottom: AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.large),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _PanelTitle extends StatelessWidget {
  const _PanelTitle();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: AppColors.adminBlue,
    );

    // Wrap moves the label to a new line if the text is large
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        const Text('SMARTBITE ADMIN CONSOLE', style: style),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: AppColors.adminLight,
            borderRadius: BorderRadius.circular(AppRadius.small),
          ),
          child: const Text('Authorized access', style: style),
        ),
      ],
    );
  }
}

class _RestrictedNote extends StatelessWidget {
  const _RestrictedNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.adminLight,
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: const Row(
        spacing: AppSpacing.sm,
        children: [
          Icon(Icons.check, size: 20, color: AppColors.adminBlue),
          Expanded(
            child: Text(
              'Restricted to authorized SmartBite platform administrators.',
              style: TextStyle(fontSize: 12, color: AppColors.adminBlue),
            ),
          ),
        ],
      ),
    );
  }
}
