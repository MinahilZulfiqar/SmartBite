import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/pull_to_refresh.dart';
import '../../core/widgets/restaurants_loader.dart';
import '../../data/models/restaurant.dart';
import '../../data/repositories/restaurant_repository.dart';
import 'widgets/dish_preview.dart';
import 'widgets/photo_app_bar.dart';
import 'widgets/restaurant_deals.dart';
import 'widgets/restaurant_info.dart';
import 'widgets/restaurant_title.dart';

/// Everything about one restaurant. The full menu and the order and booking
/// buttons are the next part of Day 3.
class RestaurantScreen extends ConsumerWidget {
  const RestaurantScreen({super.key, required this.restaurantId});

  final String restaurantId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restaurants = ref.watch(publishedRestaurantsProvider).value ?? [];
    final matches = restaurants.where((r) => r.id == restaurantId);
    if (matches.isNotEmpty) return _Details(restaurant: matches.first);

    return Scaffold(
      appBar: AppBar(title: const Text('Restaurant')),
      // Shows loading or an error by itself. If the list did load, the
      // restaurant is simply not in it any more.
      body: RestaurantsLoader(
        builder: (_) => const EmptyState(
          icon: Icons.search_off,
          title: 'Restaurant not found',
          message: 'It may have been removed.',
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.restaurant});

  final Restaurant restaurant;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PullToRefresh(
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            PhotoAppBar(restaurant: restaurant),
            SliverSafeArea(
              top: false, // the photo bar already takes care of the top
              sliver: SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.lg,
                ),
                // Each part hides itself when it has nothing to show
                sliver: SliverList.list(
                  children: [
                    RestaurantTitle(restaurant: restaurant),
                    RestaurantInfo(restaurant: restaurant),
                    RestaurantDeals(restaurant: restaurant),
                    DishPreview(restaurant: restaurant),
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
