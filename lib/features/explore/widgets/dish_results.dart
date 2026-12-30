import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/restaurants_loader.dart';
import '../../../data/models/dish_search.dart';
import '../../../data/repositories/restaurant_repository.dart';
import '../explore_provider.dart';
import 'dish_card.dart';

/// "Restaurants" or "Dishes", for the same search field and filters.
class ExploreTabs extends ConsumerWidget {
  const ExploreTabs({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SegmentedButton<bool>(
      showSelectedIcon: false, // more room for large text
      segments: const [
        ButtonSegment(value: false, label: Text('Restaurants')),
        ButtonSegment(value: true, label: Text('Dishes')),
      ],
      selected: {ref.watch(showDishesProvider)},
      onSelectionChanged: (choice) =>
          ref.read(showDishesProvider.notifier).show(choice.first),
    );
  }
}

/// The dishes that match the search, from every restaurant that passes the
/// filters.
class DishResults extends ConsumerWidget {
  const DishResults({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restaurants = ref.watch(publishedRestaurantsProvider).value ?? [];
    if (restaurants.isEmpty) {
      // Shows loading, an error or "No restaurants yet" by itself
      return SliverToBoxAdapter(
        child: RestaurantsLoader(builder: (_) => const SizedBox.shrink()),
      );
    }

    final filter = ref.watch(exploreFilterProvider);
    if (filter.query.trim().isEmpty) {
      return const SliverToBoxAdapter(
        child: EmptyState(
          icon: Icons.restaurant_menu,
          title: 'Which dish do you want?',
          message: 'Type a dish, such as karahi, to compare its prices.',
        ),
      );
    }

    final now = DateTime.now();
    final me = ref.watch(nearMeProvider);
    final all = searchDishes(restaurants, filter.query);
    // The filters are about the restaurant, and the search is about the dish.
    // "With deals" has no chip in this tab, so it does not count here.
    final placeFilter = filter.copyWith(query: '', onlyWithDeals: false);
    final allowed = {
      for (final restaurant in placeFilter.apply(restaurants, now))
        restaurant.id,
    };
    final results = [
      for (final found in all)
        if (allowed.contains(found.restaurant.id)) found,
    ];

    if (results.isEmpty) {
      return SliverToBoxAdapter(
        child: all.isEmpty
            ? EmptyState(
                icon: Icons.search_off,
                title: 'No dish found',
                message: 'Try another name, or search the restaurants.',
                action: OutlinedButton(
                  onPressed: () =>
                      ref.read(showDishesProvider.notifier).show(false),
                  child: const Text('Search restaurants'),
                ),
              )
            : EmptyState(
                icon: Icons.filter_list_off,
                title: 'Hidden by your filters',
                message:
                    '${_countText(all.length)} found, but not with your '
                    'filters.',
                action: FilledButton(
                  onPressed: ref
                      .read(exploreFilterProvider.notifier)
                      .clearFilters,
                  child: const Text('Remove filters'),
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
            '${_countText(results.length)}, cheapest first',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          );
        }
        final found = results[index - 1];
        return DishCard(
          found: found,
          now: now,
          distanceKm: me == null ? null : found.restaurant.location?.kmTo(me),
        );
      },
    );
  }
}

String _countText(int dishes) => dishes == 1 ? '1 dish' : '$dishes dishes';
