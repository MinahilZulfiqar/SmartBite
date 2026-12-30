import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/restaurant.dart';
import '../explore_provider.dart';
import 'near_me_chip.dart';

/// The quick filters under the search field. The rest is in the filter sheet.
class FilterChips extends ConsumerWidget {
  const FilterChips({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    var filter = ref.watch(exploreFilterProvider);
    // DISH SEARCH start: a deal is about a restaurant and not about one dish,
    // so "With deals" is only for the Restaurants tab
    final showsDishes = ref.watch(showDishesProvider);
    if (showsDishes) filter = filter.copyWith(onlyWithDeals: false);
    // DISH SEARCH end
    final notifier = ref.read(exploreFilterProvider.notifier);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          FilterChip(
            label: const Text('All'),
            selected: !filter.hasFilters,
            onSelected: (_) => notifier.clearFilters(),
          ),
          const NearMeChip(),
          FilterChip(
            label: const Text('Open now'),
            selected: filter.onlyOpen,
            onSelected: notifier.setOpenOnly,
          ),
          if (!showsDishes) // DISH SEARCH
            FilterChip(
              label: const Text('With deals'),
              selected: filter.onlyWithDeals,
              onSelected: notifier.setDealsOnly,
            ),
          for (final category in Category.values)
            FilterChip(
              label: Text(category.label),
              selected: filter.categories.contains(category),
              onSelected: (_) => notifier.toggleCategory(category),
            ),
        ],
      ),
    );
  }
}
