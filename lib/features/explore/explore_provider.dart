import 'package:flutter/widgets.dart' show FocusNode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/map_point.dart';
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
  void clear() {
    ref.read(showDishesProvider.notifier).show(false); // DISH SEARCH
    state = const RestaurantFilter();
  }

  /// From Home: starts fresh, so an old search does not hide restaurants.
  void showOnly(Category category) {
    ref.read(showDishesProvider.notifier).show(false); // DISH SEARCH
    state = RestaurantFilter(categories: {category});
  }
}

final exploreFilterProvider =
    NotifierProvider<ExploreFilterNotifier, RestaurantFilter>(
      ExploreFilterNotifier.new,
    );

// DISH SEARCH start
/// True while the "Dishes" tab of Explore is open. Home and the chatbot turn it
/// off, because they send people to restaurants.
class ShowDishesNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void show(bool dishes) => state = dishes;
}

final showDishesProvider = NotifierProvider<ShowDishesNotifier, bool>(
  ShowDishesNotifier.new,
);
// DISH SEARCH end

/// Where the user is, while "Near me" is on. Null when it is off. It is
/// forgotten when the app closes.
class NearMeNotifier extends Notifier<MapPoint?> {
  @override
  MapPoint? build() => null;

  void turnOn(MapPoint me) => state = me;
  void turnOff() => state = null;
}

final nearMeProvider = NotifierProvider<NearMeNotifier, MapPoint?>(
  NearMeNotifier.new,
);

/// Places without a location come last, because we do not know how far they are.
List<Restaurant> nearestFirst(List<Restaurant> restaurants, MapPoint me) {
  double distanceOf(Restaurant restaurant) =>
      restaurant.location?.kmTo(me) ?? double.infinity;
  return [...restaurants]
    ..sort((a, b) => distanceOf(a).compareTo(distanceOf(b)));
}

/// Lets the search bar on Home open the keyboard of the Explore search field.
final exploreSearchFocusProvider = Provider<FocusNode>((ref) {
  final node = FocusNode();
  ref.onDispose(node.dispose);
  return node;
});
