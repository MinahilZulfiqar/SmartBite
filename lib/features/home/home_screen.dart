import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/repositories/restaurant_repository.dart';

/// A simple first Home screen with the categories and restaurant names.
/// The full Home screen from the mockups is built on Day 2.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero, // lets the purple header reach the top edge
        children: [
          const _Header(),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('What are you craving?', style: text.headlineMedium),
                const SizedBox(height: AppSpacing.md),
                const Row(
                  children: [
                    _CategoryCard(icon: Icons.rice_bowl, label: 'Desi'),
                    SizedBox(width: AppSpacing.md),
                    _CategoryCard(icon: Icons.lunch_dining, label: 'Fast Food'),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                const Row(
                  children: [
                    _CategoryCard(
                      icon: Icons.dinner_dining,
                      label: 'Continental',
                    ),
                    SizedBox(width: AppSpacing.md),
                    _CategoryCard(icon: Icons.coffee, label: 'Coffee Shops'),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  onPressed: () => context.go(AppRoutes.explore),
                  child: const Text('Explore restaurants'),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text('Restaurants in Lahore', style: text.titleLarge),
                const SizedBox(height: AppSpacing.md),
                const _RestaurantList(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Purple top area with the app name.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    // White time and battery icons, because this header is dark
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.primaryDark, AppColors.primaryBright],
          ),
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(AppRadius.large),
          ),
        ),
        child: SafeArea(
          bottom: false, // only the top needs to avoid the phone's status bar
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              children: [
                // Placeholder until we add the real logo image
                const Icon(Icons.restaurant, size: 48, color: Colors.white),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'SmartBite',
                  style: text.headlineMedium?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Discover. Compare. Eat Smart.',
                  style: text.bodyMedium?.copyWith(color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The published restaurants, or a loading, error or empty message.
class _RestaurantList extends ConsumerWidget {
  const _RestaurantList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restaurants = ref.watch(publishedRestaurantsProvider);

    return restaurants.when(
      // Show the loading circle again after tapping "Try again"
      skipLoadingOnRefresh: false,
      loading: () => const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Center(
          child: CircularProgressIndicator(
            semanticsLabel: 'Loading restaurants',
          ),
        ),
      ),
      error: (error, stackTrace) => EmptyState(
        icon: Icons.cloud_off,
        title: 'Could not load restaurants',
        message: 'Check your internet connection and try again.',
        action: OutlinedButton(
          onPressed: () => ref.invalidate(publishedRestaurantsProvider),
          child: const Text('Try again'),
        ),
      ),
      data: (list) => list.isEmpty
          ? const EmptyState(
              icon: Icons.storefront_outlined,
              title: 'No restaurants yet',
              message: 'Please check back soon.',
            )
          : Column(
              children: [
                for (final restaurant in list)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Card(
                      child: ListTile(
                        title: Text(
                          restaurant.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        subtitle: Text(restaurant.area),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

/// White card with an icon and a category name.
class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    // Expanded makes the two cards in a row share the width equally.
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            children: [
              Icon(icon, size: 32, color: AppColors.primary),
              const SizedBox(height: AppSpacing.sm),
              Text(
                label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
