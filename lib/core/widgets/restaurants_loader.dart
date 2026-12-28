import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/restaurant.dart';
import '../../data/repositories/restaurant_repository.dart';
import '../theme/app_theme.dart';
import 'empty_state.dart';

/// Shows loading, error or "no restaurants" by itself, and calls [builder]
/// when there are restaurants. Every screen with restaurants can use it.
class RestaurantsLoader extends ConsumerWidget {
  const RestaurantsLoader({super.key, required this.builder});

  final Widget Function(List<Restaurant> restaurants) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restaurants = ref.watch(publishedRestaurantsProvider);

    return restaurants.when(
      // If we already have a list, keep it on screen while refreshing, and
      // also if the refresh fails.
      skipLoadingOnRefresh: restaurants.hasValue,
      skipError: true,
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
          : builder(list),
    );
  }
}
