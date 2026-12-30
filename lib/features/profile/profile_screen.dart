import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/user_avatar.dart';
import '../../data/repositories/auth_repository.dart';
import '../auth/log_out.dart';

/// Shows the account, or a Log in button for guests.
/// Preferences are added later.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isGuest = ref.watch(userIdProvider) == null;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: isGuest
          ? EmptyState(
              icon: Icons.person_outline,
              title: 'You are browsing as a guest',
              message: 'Log in to save your favourite restaurants.',
              action: FilledButton(
                onPressed: () => context.go(AppRoutes.login),
                child: const Text('Log in'),
              ),
            )
          : const _Account(),
    );
  }
}

class _Account extends ConsumerWidget {
  const _Account();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final profile = ref.watch(profileProvider);
    final isAdmin = profile.value?.isAdmin ?? false;
    final email = ref.watch(authRepositoryProvider).email ?? '';

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        profile.when(
          skipLoadingOnRefresh: false,
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: CircularProgressIndicator(
                semanticsLabel: 'Loading profile',
              ),
            ),
          ),
          error: (error, stackTrace) => EmptyState(
            icon: Icons.cloud_off,
            title: 'Could not load your profile',
            message: 'Check your internet connection and try again.',
            action: OutlinedButton(
              onPressed: () => ref.invalidate(profileProvider),
              child: const Text('Try again'),
            ),
          ),
          data: (profile) {
            final name = profile?.fullName ?? '';
            return Column(
              children: [
                const UserAvatar(radius: 40),
                const SizedBox(height: AppSpacing.md),
                if (name.isNotEmpty)
                  Text(
                    name,
                    style: text.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                Text(
                  email,
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        Card(
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            leading: const Icon(
              Icons.favorite_border,
              color: AppColors.primary,
            ),
            title: Text('Favourites', style: text.titleMedium),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(AppRoutes.favourites),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (isAdmin) ...[
          Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: const Icon(
                Icons.admin_panel_settings_outlined,
                color: AppColors.adminNavy,
              ),
              title: Text('Platform administration', style: text.titleMedium),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(AppRoutes.admin),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Card(
          clipBehavior: Clip.antiAlias, // keeps the tap effect inside corners
          child: ListTile(
            leading: const Icon(Icons.logout, color: AppColors.danger),
            title: Text(
              'Log out',
              style: text.titleMedium?.copyWith(color: AppColors.danger),
            ),
            onTap: () => logOut(ref.read(authRepositoryProvider)),
          ),
        ),
      ],
    );
  }
}
