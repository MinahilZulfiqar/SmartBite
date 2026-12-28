import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/pull_to_refresh.dart';
import '../../core/widgets/restaurant_card.dart';
import '../../core/widgets/restaurants_loader.dart';
import '../../data/models/restaurant.dart';
import 'explore_provider.dart';

/// Search restaurants. The filter sheet and final design come next.
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  // Starts with the saved text, in case Home changed it before this opened
  late final _searchText = TextEditingController(
    text: ref.read(exploreFilterProvider).query,
  );

  @override
  void dispose() {
    _searchText.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(exploreFilterProvider);
    final searchFocus = ref.watch(exploreSearchFocusProvider);

    // When Home clears the search, clear the text in the field too
    ref.listen(exploreFilterProvider, (previous, next) {
      if (next.query != _searchText.text) _searchText.text = next.query;
    });

    return Scaffold(
      appBar: AppBar(title: const Text('Explore restaurants')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: TextField(
              controller: _searchText,
              focusNode: searchFocus,
              // Runs on every letter. This is fast, because the data is
              // already on the phone.
              onChanged: ref.read(exploreFilterProvider.notifier).search,
              // Closes the keyboard, also when another tab is tapped
              onTapOutside: (_) => searchFocus.unfocus(),
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Search restaurant, dish or area',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          const _FilterChips(),
          Expanded(
            child: PullToRefresh(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  RestaurantsLoader(
                    builder: (restaurants) {
                      final results = filter.apply(restaurants, DateTime.now());
                      if (results.isEmpty) {
                        return const EmptyState(
                          icon: Icons.search_off,
                          title: 'Nothing found',
                          message:
                              'Try another search, or change the filters '
                              'above.',
                        );
                      }
                      return Column(
                        children: [
                          for (final restaurant in results)
                            RestaurantCard(restaurant: restaurant),
                        ],
                      );
                    },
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

/// "All", the four categories and "With deals". Shows what is selected.
class _FilterChips extends ConsumerWidget {
  const _FilterChips();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(exploreFilterProvider);
    final selected = filter.categories;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          // null stands for "All"
          for (final Category? category in [null, ...Category.values])
            ChoiceChip(
              label: Text(category?.label ?? 'All'),
              selected: category == null
                  ? selected.isEmpty
                  : selected.contains(category),
              onSelected: (_) => ref
                  .read(exploreFilterProvider.notifier)
                  .selectCategory(category),
            ),
          // Separate from the categories, so "Desi" with deals also works
          FilterChip(
            label: const Text('With deals'),
            selected: filter.onlyWithDeals,
            onSelected: ref.read(exploreFilterProvider.notifier).setDealsOnly,
          ),
        ],
      ),
    );
  }
}
