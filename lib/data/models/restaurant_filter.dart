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
  List<Restaurant> apply(List<Restaurant> restaurants, DateTime now) {
    var found = restaurants.where((r) => _matchesQuery(r)).toList();
    // Only when nothing is found, look for similar words
    if (found.isEmpty) {
      found = restaurants
          .where((r) => _matchesQuery(r, allowSimilar: true))
          .toList();
    }
    found = found.where((r) => _matchesFilters(r, now)).toList();
    return searchWordsOf(query).isEmpty ? found : _bestFirst(found);
  }

  /// First the places that match by name, area or cuisine, so "desi" starts
  /// with desi restaurants. Then the places with the most matching dishes.
  List<Restaurant> _bestFirst(List<Restaurant> found) {
    final ranked = [
      for (final (index, restaurant) in found.indexed)
        (
          restaurant: restaurant,
          isPlaceMatch: matchesSearch(query, _placeText(restaurant)),
          dishes: matchingDishes(restaurant).length,
          index: index,
        ),
    ];
    ranked.sort((a, b) {
      if (a.isPlaceMatch != b.isPlaceMatch) return a.isPlaceMatch ? -1 : 1;
      if (a.dishes != b.dishes) return b.dishes.compareTo(a.dishes);
      return a.index.compareTo(b.index); // equal: keep the old order
    });
    return [for (final row in ranked) row.restaurant];
  }

  /// The names of the dishes that match the search text, for the cards. Empty
  /// when the search is only about the place, such as "Gulberg".
  List<String> matchingDishes(Restaurant restaurant) => _dishesFor(
    restaurant,
    // The same rule as in apply: similar words only without an exact match
    allowSimilar: !_matchesQuery(restaurant),
  );

  bool _matchesFilters(Restaurant restaurant, DateTime now) {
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
    return !onlyOpen || restaurant.isOpenAt(now) == true;
  }

  /// Words can be about the place or about a dish, so "karahi fort road"
  /// finds a restaurant on Fort Road that sells karahi.
  bool _matchesQuery(Restaurant restaurant, {bool allowSimilar = false}) =>
      matchesSearch(
        query,
        _placeText(restaurant),
        allowSimilar: allowSimilar,
      ) ||
      _dishesFor(restaurant, allowSimilar: allowSimilar).isNotEmpty;

  String _placeText(Restaurant restaurant) => [
    restaurant.name,
    restaurant.category.label,
    restaurant.area,
    restaurant.address ?? '',
    ...restaurant.cuisines,
  ].join(' ');

  List<String> _dishesFor(Restaurant restaurant, {required bool allowSimilar}) {
    final placeWords = wordsOf(_placeText(restaurant));
    final withoutPlace = searchWordsOf(query)
        .where((word) => !hasWord(placeWords, word, allowSimilar: allowSimilar))
        .join(' ');

    // First with every word. If no dish has them all, without the words about
    // the place, so "burger gulberg" looks for "burger".
    for (final dishQuery in [query, withoutPlace]) {
      if (searchWordsOf(dishQuery).isEmpty) continue;
      bool matches(String text) =>
          matchesSearch(dishQuery, text, allowSimilar: allowSimilar);

      final names = {
        for (final menu in restaurant.menus)
          for (final dish in menu.items)
            // All words must be about the same dish. Otherwise "ice cream"
            // would find iced coffee and a creamy pasta. The section and
            // description count too, because a burger can have a name without
            // the word "burger".
            if (dish.isAvailable &&
                matches(
                  '${dish.name} ${dish.section ?? menu.name} '
                  '${dish.description ?? ''}',
                ))
              dish.name,
      };
      if (names.isEmpty) continue;
      // Names with the search word first, because they are the clearest
      return [
        ...names.where(matches),
        ...names.where((name) => !matches(name)),
      ];
    }
    return [];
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
