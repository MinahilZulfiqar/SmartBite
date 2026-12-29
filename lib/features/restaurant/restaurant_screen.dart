import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/pull_to_refresh.dart';
import '../../data/models/restaurant.dart';
import '../compare/widgets/compare_button.dart';
import 'widgets/dish_preview.dart';
import 'widgets/link_buttons.dart';
import 'widgets/photo_app_bar.dart';
import 'widgets/restaurant_by_id.dart';
import 'widgets/restaurant_deals.dart';
import 'widgets/restaurant_info.dart';
import 'widgets/restaurant_title.dart';

/// Everything about one restaurant.
class RestaurantScreen extends StatelessWidget {
  const RestaurantScreen({super.key, required this.restaurantId});

  final String restaurantId;

  @override
  Widget build(BuildContext context) => RestaurantById(
    id: restaurantId,
    builder: (restaurant) => _Details(restaurant: restaurant),
  );
}

class _Details extends StatelessWidget {
  const _Details({required this.restaurant});

  final Restaurant restaurant;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Always visible, so people do not have to scroll to find the menu
      bottomNavigationBar: _BottomButtons(restaurant: restaurant),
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
                    LinkButtons(restaurant: restaurant),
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

/// "Compare" and "View full menu". The menu button needs dishes.
class _BottomButtons extends StatelessWidget {
  const _BottomButtons({required this.restaurant});

  final Restaurant restaurant;

  @override
  Widget build(BuildContext context) {
    final compareButton = CompareButton(restaurant: restaurant);
    final menuButton = restaurant.availableItems.isEmpty
        ? null
        : FilledButton(
            onPressed: () => context.push(AppRoutes.menu(restaurant.id)),
            child: const Text('View full menu'),
          );
    // With very large text, two buttons do not fit next to each other
    final isLargeText = MediaQuery.textScalerOf(context).scale(16) > 22;

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.all(AppSpacing.md),
        child: isLargeText || menuButton == null
            ? Column(
                mainAxisSize: MainAxisSize.min, // only as tall as the buttons
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.sm,
                children: [?menuButton, compareButton],
              )
            : Row(
                spacing: AppSpacing.sm,
                children: [
                  Expanded(flex: 2, child: compareButton),
                  Expanded(flex: 3, child: menuButton), // the main button
                ],
              ),
      ),
    );
  }
}
