import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/pull_to_refresh.dart';
import '../../core/widgets/restaurant_card.dart';
import '../../core/widgets/restaurants_loader.dart';
import '../../data/models/restaurant.dart';
import '../../data/models/restaurant_filter.dart';
import '../../data/repositories/restaurant_repository.dart';
import 'explore_provider.dart';
import 'widgets/explore_search_field.dart';
import 'widgets/filter_chips.dart';
import 'widgets/filter_sheet.dart';

/// Search and filter all restaurants.
class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Explore restaurants')),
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
          const SizedBox(height: AppSpacing.sm),
          const FilterChips(),
          Expanded(
            child: PullToRefresh(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  RestaurantsLoader(
                    builder: (restaurants) =>
                        _Results(restaurants: restaurants),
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
  const _Results({required this.restaurants});

  final List<Restaurant> restaurants;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(exploreFilterProvider);
    final now = DateTime.now();
    final results = filter.apply(restaurants, now);

    if (results.isEmpty) {
      // The search may be fine, and only the filters hide the results
      final hidden = RestaurantFilter(query: filter.query)
          .apply(restaurants, now)
          .length;
      if (filter.query.trim().isNotEmpty && hidden > 0) {
        return EmptyState(
          icon: Icons.filter_list_off,
          title: 'Hidden by your filters',
          message: hidden == 1
              ? '1 restaurant matches your search, but not your filters.'
              : '$hidden restaurants match your search, but not your filters.',
          action: FilledButton(
            onPressed: ref.read(exploreFilterProvider.notifier).clearFilters,
            child: const Text('Remove filters'),
          ),
        );
      }
      return EmptyState(
        icon: Icons.search_off,
        title: 'Nothing found',
        message: 'Try another search, or remove some filters.',
        action: OutlinedButton(
          onPressed: ref.read(exploreFilterProvider.notifier).clear,
          child: const Text('Clear search and filters'),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        Text(
          results.length == 1
              ? '1 restaurant in Lahore'
              : '${results.length} restaurants in Lahore',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        for (final restaurant in results)
          RestaurantCard(restaurant: restaurant),
      ],
    );
  }
}
