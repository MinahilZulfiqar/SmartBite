import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

/// Purple top with a white card, as in the "Create account" mockup.
/// Also used for the password reset screens.
class AuthCardPage extends StatelessWidget {
  const AuthCardPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    // White time and battery icons, because the top is dark
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.primaryLight,
        body: Stack(
          children: [
            Container(height: 280, color: AppColors.primary),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  children: [
                    Row(
                      children: [
                        // Only shown if there is a page to go back to
                        if (Navigator.canPop(context))
                          const BackButton(color: Colors.white)
                        else
                          const SizedBox(width: 48, height: 48),
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const _RoundLogo(),
                              const SizedBox(width: AppSpacing.sm),
                              // Flexible stops large text from overflowing
                              Flexible(
                                child: Text(
                                  'SmartBite',
                                  style: text.headlineMedium?.copyWith(
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 48), // keeps the name centred
                      ],
                    ),
                    Text(
                      'Discover. Compare. Eat Smart.',
                      style: text.bodyMedium?.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(title, style: text.headlineMedium),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              subtitle,
                              style: text.bodyMedium?.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            child,
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The white logo inside a thin circle, for dark backgrounds.
class _RoundLogo extends StatelessWidget {
  const _RoundLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white54),
      ),
      child: Image.asset(
        'assets/images/logo_white.png',
        excludeFromSemantics: true,
      ),
    );
  }
}
