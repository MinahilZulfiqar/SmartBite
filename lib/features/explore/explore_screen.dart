import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart'; // MAP PAGE
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart'; // MAP PAGE
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/pull_to_refresh.dart';
import '../../core/widgets/restaurant_card.dart';
import '../../core/widgets/restaurants_loader.dart';
import '../../data/models/restaurant_filter.dart';
import '../../data/repositories/restaurant_repository.dart';
import 'explore_provider.dart';
import 'widgets/dish_results.dart'; // DISH SEARCH
import 'widgets/explore_search_field.dart';
import 'widgets/filter_chips.dart';
import 'widgets/filter_sheet.dart';

/// Search and filter all restaurants.
class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore restaurants'),
        // MAP PAGE start
        actions: [
          TextButton.icon(
            onPressed: () => context.push(AppRoutes.map),
            icon: const Icon(Icons.map_outlined, size: 20),
            label: const Text('Map'),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
        // MAP PAGE end
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              spacing: AppSpacing.sm,
              children: [
                Expanded(child: ExploreSearchField()),
                _FilterButton(),
              ],
            ),
          ),
          // DISH SEARCH start
          const SizedBox(height: AppSpacing.sm),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: ExploreTabs(),
          ),
          // DISH SEARCH end
          const SizedBox(height: AppSpacing.sm),
          const FilterChips(),
          const Expanded(
            child: PullToRefresh(
              child: CustomScrollView(
                physics: AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    sliver: _Results(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Opens the filter sheet and shows how many choices are active in it.
class _FilterButton extends ConsumerWidget {
  const _FilterButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(exploreFilterProvider);
    final restaurants = ref.watch(publishedRestaurantsProvider).value ?? [];

    Future<void> openSheet() async {
      final newFilter = await showFilterSheet(
        context,
        filter: filter,
        restaurants: restaurants,
      );
      if (newFilter != null && context.mounted) {
        ref.read(exploreFilterProvider.notifier).use(newFilter);
      }
    }

    return Badge.count(
      count: filter.sheetCount,
      isLabelVisible: filter.sheetCount > 0,
      child: IconButton.filledTonal(
        tooltip: 'Filters',
        // The choices come from the restaurants, so wait until they are loaded
        onPressed: restaurants.isEmpty ? null : openSheet,
        style: IconButton.styleFrom(
          minimumSize: const Size(52, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.small),
          ),
        ),
        icon: const Icon(Icons.filter_list),
      ),
    );
  }
}

/// The number of matches and their cards.
class _Results extends ConsumerWidget {
  const _Results();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // DISH SEARCH start
    final showsDishes = ref.watch(showDishesProvider);
    if (showsDishes) return const DishResults();
    // DISH SEARCH end

    final restaurants = ref.watch(publishedRestaurantsProvider).value ?? [];
    if (restaurants.isEmpty) {
      // Shows loading, an error or "No restaurants yet" by itself
      return SliverToBoxAdapter(
        child: RestaurantsLoader(builder: (_) => const SizedBox.shrink()),
      );
    }

    final filter = ref.watch(exploreFilterProvider);
    final now = DateTime.now();
    final me = ref.watch(nearMeProvider);
    final matches = filter.apply(restaurants, now);
    final results = me == null ? matches : nearestFirst(matches, me);

    if (results.isEmpty) {
      // The search may be fine, and only the filters hide the results
      final hidden = RestaurantFilter(query: filter.query)
          .apply(restaurants, now)
          .length;
      if (filter.query.trim().isNotEmpty && hidden > 0) {
        return SliverToBoxAdapter(
          child: EmptyState(
            icon: Icons.filter_list_off,
            title: 'Hidden by your filters',
            message: hidden == 1
                ? '1 restaurant matches your search, but not your filters.'
                : '$hidden restaurants match your search, but not your filters.',
            action: FilledButton(
              onPressed: ref.read(exploreFilterProvider.notifier).clearFilters,
              child: const Text('Remove filters'),
            ),
          ),
        );
      }
      return SliverToBoxAdapter(
        child: EmptyState(
          icon: Icons.search_off,
          title: 'Nothing found',
          message: 'Try another search, or remove some filters.',
          action: OutlinedButton(
            onPressed: ref.read(exploreFilterProvider.notifier).clear,
            child: const Text('Clear search and filters'),
          ),
        ),
      );
    }

    // Builds only the cards near the screen, so a long list stays fast
    return SliverList.separated(
      itemCount: results.length + 1, // the first row is the number of results
      separatorBuilder: (context, index) =>
          const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Text(
            [
              results.length == 1
                  ? '1 restaurant in Lahore'
                  : '${results.length} restaurants in Lahore',
              if (me != null) 'nearest first',
            ].join(', '),
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          );
        }
        final restaurant = results[index - 1];
        return RestaurantCard(
          restaurant: restaurant,
          matchingDishes: filter.matchingDishes(restaurant),
          distanceKm: me == null ? null : restaurant.location?.kmTo(me),
        );
      },
    );
  }
}
