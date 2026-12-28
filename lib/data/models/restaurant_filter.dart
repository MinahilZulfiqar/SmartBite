import 'restaurant.dart';

/// What the user is searching for. It works on a list that is already on the
/// phone, so it is instant and will also work offline.
///
/// An empty set or null means "do not filter by this".
class RestaurantFilter {
  const RestaurantFilter({
    this.query = '',
    this.categories = const {},
    this.cuisines = const {},
    this.areas = const {},
    this.maxPrice,
    this.onlyWithDeals = false,
  });

  final String query;
  final Set<Category> categories;
  final Set<String> cuisines;
  final Set<String> areas;
  final int? maxPrice; // compared with the restaurant's typical dish price
  final bool onlyWithDeals;

  /// Same filters, new search text.
  RestaurantFilter withQuery(String newQuery) => _copy(query: newQuery);

  /// Same search text and filters, new categories.
  RestaurantFilter withCategories(Set<Category> newCategories) =>
      _copy(categories: newCategories);

  /// Same search text and filters, deals only on or off.
  RestaurantFilter withDealsOnly(bool dealsOnly) =>
      _copy(onlyWithDeals: dealsOnly);

  /// Changes only the values that are given.
  RestaurantFilter _copy({
    String? query,
    Set<Category>? categories,
    bool? onlyWithDeals,
  }) => RestaurantFilter(
    query: query ?? this.query,
    categories: categories ?? this.categories,
    cuisines: cuisines,
    areas: areas,
    maxPrice: maxPrice,
    onlyWithDeals: onlyWithDeals ?? this.onlyWithDeals,
  );

  /// The restaurants that match everything. [now] decides which deals are
  /// active.
  List<Restaurant> apply(List<Restaurant> restaurants, DateTime now) =>
      restaurants.where((restaurant) => _matches(restaurant, now)).toList();

  bool _matches(Restaurant restaurant, DateTime now) {
    if (categories.isNotEmpty && !categories.contains(restaurant.category)) {
      return false;
    }
    if (areas.isNotEmpty && !areas.contains(restaurant.area)) return false;
    // One shared cuisine is enough
    if (cuisines.isNotEmpty && !restaurant.cuisines.any(cuisines.contains)) {
      return false;
    }
    if (maxPrice != null) {
      final price = restaurant.typicalPrice;
      if (price == null || price > maxPrice!) return false;
    }
    if (onlyWithDeals && restaurant.activeDeals(now).isEmpty) return false;
    return _matchesQuery(restaurant);
  }

  /// Every word must be found somewhere, so "karahi fort road" finds a
  /// restaurant on Fort Road that sells karahi.
  bool _matchesQuery(Restaurant restaurant) {
    final words = query.toLowerCase().split(' ').where((w) => w.isNotEmpty);
    if (words.isEmpty) return true;

    final searchable = [
      restaurant.name,
      restaurant.category.label,
      restaurant.area,
      ...restaurant.cuisines,
      for (final item in restaurant.allItems) item.name,
    ].join(' ').toLowerCase();
    return words.every(searchable.contains);
  }
}
