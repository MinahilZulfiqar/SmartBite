import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/admin_restaurant.dart';
import '../../data/repositories/admin_repository.dart';
import '../../data/repositories/auth_repository.dart';
import 'widgets/admin_async.dart';
import 'widgets/admin_menu.dart';
import 'widgets/recent_restaurants.dart';
import 'widgets/total_card.dart';

/// The first admin page: how many restaurants there are, and the newest ones.
class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final name = ref.watch(profileProvider).value?.fullName ?? '';
    final restaurants = ref.watch(adminRestaurantsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: const [AdminMenu()],
      ),
      body: AdminRefresh(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Text(
              'Welcome back, ${name.isEmpty ? 'Administrator' : name}',
              style: text.titleLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Here is what SmartBite has right now.',
              style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: AppSpacing.md),
            AdminAsync(
              value: restaurants,
              errorTitle: 'Could not load the numbers',
              onRetry: () => ref.invalidate(adminRestaurantsProvider),
              builder: (list) => _Overview(restaurants: list),
            ),
          ],
        ),
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.restaurants});

  /// Newest first
  final List<AdminRestaurant> restaurants;

  @override
  Widget build(BuildContext context) {
    final total = restaurants.length;
    final published = restaurants.where((r) => r.isPublished).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        TotalCard(
          icon: Icons.storefront_outlined,
          color: AppColors.adminBlue,
          background: AppColors.adminLight,
          label: 'All restaurants',
          total: total,
          note: 'Published and draft together',
        ),
        TotalCard(
          icon: Icons.check,
          color: AppColors.success,
          background: AppColors.successLight,
          label: 'Published',
          total: published,
          note: 'Everyone can see these',
        ),
        TotalCard(
          icon: Icons.schedule,
          color: AppColors.primary,
          background: AppColors.primaryLight,
          label: 'Draft',
          total: total - published,
          note: 'Only admins can see these',
        ),
        FilledButton.icon(
          onPressed: () => context.push(AppRoutes.adminRestaurants),
          icon: const Icon(Icons.storefront_outlined),
          label: const Text('Manage restaurants'),
        ),
        RecentRestaurants(restaurants: restaurants.take(4).toList()),
      ],
    );
  }
}
