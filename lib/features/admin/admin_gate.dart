import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/repositories/auth_repository.dart';

/// Stands in front of every admin page. The page is only built after we know
/// that this account is an admin. It also gives the pages the navy theme.
class AdminGate extends ConsumerWidget {
  const AdminGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Theme(
      data: AppTheme.admin,
      child: ref
          .watch(profileProvider)
          .when(
            skipLoadingOnRefresh: false, // shows the circle on "Try again"
            loading: () => const Scaffold(
              body: Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Checking your account',
                ),
              ),
            ),
            error: (error, stackTrace) => _Message(
              icon: Icons.cloud_off,
              title: 'Could not check your account',
              message: 'The admin area needs internet. Check your connection and try again.',
              action: OutlinedButton(
                onPressed: () => ref.invalidate(profileProvider),
                child: const Text('Try again'),
              ),
            ),
            data: (profile) => profile != null && profile.isAdmin
                ? child
                : _Message(
                    icon: Icons.lock_outline,
                    title: 'Administrators only',
                    message: 'This account cannot open the admin area.',
                    action: FilledButton(
                      onPressed: () => context.go(AppRoutes.home),
                      child: const Text('Go to Home'),
                    ),
                  ),
          ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.message,
    required this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Admin')),
      body: EmptyState(
        icon: icon,
        title: title,
        message: message,
        action: action,
      ),
    );
  }
}
