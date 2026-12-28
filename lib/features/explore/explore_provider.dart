import 'package:flutter/widgets.dart' show FocusNode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/restaurant.dart';
import '../../data/models/restaurant_filter.dart';

/// Remembers the search text and filters while the app is open. Home changes
/// it too, for example when a category is tapped.
class ExploreFilterNotifier extends Notifier<RestaurantFilter> {
  @override
  RestaurantFilter build() => const RestaurantFilter();

  void search(String query) => state = state.withQuery(query);

  /// Null means "All". The search text stays.
  void selectCategory(Category? category) =>
      state = state.withCategories({?category});

  void setDealsOnly(bool dealsOnly) => state = state.withDealsOnly(dealsOnly);

  /// From Home: starts fresh, so an old search does not hide restaurants.
  void showOnly(Category category) =>
      state = RestaurantFilter(categories: {category});

  void clear() => state = const RestaurantFilter();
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
