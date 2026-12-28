import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/repositories/auth_repository.dart';

/// Shows the account, or a Log in button for guests.
/// Favourites and preferences are added later.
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
              message: 'Log in to save favourites and write reviews.',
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

  Future<void> _logOut(WidgetRef ref) async {
    try {
      await ref.read(authRepositoryProvider).logOut();
    } catch (error) {
      // The phone is logged out even if Supabase could not be reached, so
      // there is nothing for the person to fix.
      debugPrint('Log out: $error');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final email = ref.watch(authRepositoryProvider).email ?? '';

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        ref
            .watch(profileProvider)
            .when(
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
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: AppColors.primary,
                      child: Text(
                        _initials(name.isEmpty ? email : name),
                        style: text.headlineMedium?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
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
                      style: text.bodyMedium?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                );
              },
            ),
        const SizedBox(height: AppSpacing.lg),
        Card(
          clipBehavior: Clip.antiAlias, // keeps the tap effect inside corners
          child: ListTile(
            leading: const Icon(Icons.logout, color: AppColors.danger),
            title: Text(
              'Log out',
              style: text.titleMedium?.copyWith(color: AppColors.danger),
            ),
            onTap: () => _logOut(ref),
          ),
        ),
      ],
    );
  }
}

/// "Ayesha Khan" becomes "AK".
String _initials(String name) => name
    .split(' ')
    .where((word) => word.isNotEmpty)
    .take(2)
    .map((word) => word.characters.first.toUpperCase())
    .join();
