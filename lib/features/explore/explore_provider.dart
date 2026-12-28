import 'package:flutter/widgets.dart' show FocusNode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/restaurant.dart';
import '../../data/models/restaurant_filter.dart';

/// Remembers the search text and filters while the app is open. Home changes
/// it too, for example when a category is tapped.
class ExploreFilterNotifier extends Notifier<RestaurantFilter> {
  @override
  RestaurantFilter build() => const RestaurantFilter();

  void search(String query) => state = state.copyWith(query: query);

  /// One category at a time. Tapping the selected one turns it off.
  void toggleCategory(Category category) => state = state.copyWith(
    categories: state.categories.contains(category) ? {} : {category},
  );

  void setOpenOnly(bool openOnly) => state = state.copyWith(onlyOpen: openOnly);

  void setDealsOnly(bool dealsOnly) =>
      state = state.copyWith(onlyWithDeals: dealsOnly);

  /// The choices from the filter sheet.
  void use(RestaurantFilter filter) => state = filter;

  /// Turns every filter off, but keeps the search text.
  void clearFilters() => state = RestaurantFilter(query: state.query);

  /// Turns everything off, also the search text.
  void clear() => state = const RestaurantFilter();

  /// From Home: starts fresh, so an old search does not hide restaurants.
  void showOnly(Category category) =>
      state = RestaurantFilter(categories: {category});
}

final exploreFilterProvider =
    NotifierProvider<ExploreFilterNotifier, RestaurantFilter>(
      ExploreFilterNotifier.new,
    );

/// Lets the search bar on Home open the keyboard of the Explore search field.
final exploreSearchFocusProvider = Provider<FocusNode>((ref) {
  final node = FocusNode();
  ref.onDispose(node.dispose);
  return node;
});
