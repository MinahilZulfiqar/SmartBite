import '../../core/utils/search_text.dart';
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
    this.priceRange,
    this.onlyWithDeals = false,
    this.onlyOpen = false,
  });

  final String query;
  final Set<Category> categories;
  final Set<String> cuisines;
  final Set<String> areas;
  final PriceRange? priceRange;
  final bool onlyWithDeals;
  final bool onlyOpen;

  /// How many choices are made in the filter sheet, for the number on its
  /// button.
  int get sheetCount =>
      cuisines.length + areas.length + (priceRange == null ? 0 : 1);

  /// True when anything except the search text is active.
  bool get hasFilters =>
      sheetCount > 0 || categories.isNotEmpty || onlyWithDeals || onlyOpen;

  /// A copy where only the given values change.
  RestaurantFilter copyWith({
    String? query,
    Set<Category>? categories,
    Set<String>? cuisines,
    Set<String>? areas,
    bool? onlyWithDeals,
    bool? onlyOpen,
  }) => RestaurantFilter(
    query: query ?? this.query,
    categories: categories ?? this.categories,
    cuisines: cuisines ?? this.cuisines,
    areas: areas ?? this.areas,
    priceRange: priceRange,
    onlyWithDeals: onlyWithDeals ?? this.onlyWithDeals,
    onlyOpen: onlyOpen ?? this.onlyOpen,
  );

  /// Separate from copyWith, because here null has a meaning: "Any price".
  RestaurantFilter withPriceRange(PriceRange? newRange) => RestaurantFilter(
    query: query,
    categories: categories,
    cuisines: cuisines,
    areas: areas,
    priceRange: newRange,
    onlyWithDeals: onlyWithDeals,
    onlyOpen: onlyOpen,
  );

  /// The restaurants that match everything. [now] decides which deals are
  /// active and which places are open.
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
    if (priceRange != null) {
      final price = restaurant.typicalPrice;
      if (price == null || !priceRange!.contains(price)) return false;
    }
    if (onlyWithDeals && restaurant.activeDeals(now).isEmpty) return false;
    // Unknown hours do not count as open
    if (onlyOpen && restaurant.isOpenAt(now) != true) return false;
    return _matchesQuery(restaurant);
  }

  /// Every word must be found somewhere, so "karahi fort road" finds a
  /// restaurant on Fort Road that sells karahi.
  bool _matchesQuery(Restaurant restaurant) {
    final searchable = [
      restaurant.name,
      restaurant.category.label,
      restaurant.area,
      ...restaurant.cuisines,
      // The section and description too, because a burger can have a name
      // without the word "burger". Only dishes that people can order.
      for (final menu in restaurant.menus)
        for (final item in menu.items)
          if (item.isAvailable) ...[
            item.name,
            item.section ?? menu.name,
            item.description ?? '',
          ],
    ].join(' ');
    return matchesSearch(query, searchable);
  }
}

/// The price choices in the filter sheet. They are compared with the typical
/// (middle) dish price of a restaurant.
enum PriceRange {
  under500('Under Rs. 500'),
  from500To1000('Rs. 500–1,000'),
  over1000('Rs. 1,000+');

  const PriceRange(this.label);

  final String label;

  bool contains(int price) => switch (this) {
    PriceRange.under500 => price < 500,
    PriceRange.from500To1000 => price >= 500 && price <= 1000,
    PriceRange.over1000 => price > 1000,
  };
}
