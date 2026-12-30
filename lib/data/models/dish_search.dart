import '../../core/utils/search_text.dart';
import 'budget_plan.dart' show dishesNamed;
import 'menu.dart';
import 'restaurant.dart';

// The search of the "Dishes" tab in Explore. To remove the tab:
// 1. Delete this file, lib/features/explore/widgets/dish_card.dart,
//    lib/features/explore/widgets/dish_results.dart and
//    test/dish_search_test.dart.
// 2. Search the project for DISH SEARCH and delete those lines. Between
//    "DISH SEARCH start" and "DISH SEARCH end", delete everything.

/// A dish and the restaurant that sells it.
typedef FoundDish = ({MenuItem dish, Restaurant restaurant});

/// Every dish that matches [query], from all [restaurants], the cheapest first.
/// Each portion is its own result, because each one has its own price.
List<FoundDish> searchDishes(List<Restaurant> restaurants, String query) {
  if (searchWordsOf(query).isEmpty) return [];

  var found = _dishesIn(restaurants, query);
  if (found.isEmpty) found = _withoutPlaceWords(restaurants, query);
  // Similar words only when nothing has the exact word, as in the other tab
  if (found.isEmpty) found = _dishesIn(restaurants, query, allowSimilar: true);

  return found..sort((a, b) {
    final byPrice = a.dish.price.compareTo(b.dish.price);
    // Same price: by name, so the order is always the same
    return byPrice != 0 ? byPrice : a.dish.name.compareTo(b.dish.name);
  });
}

List<FoundDish> _dishesIn(
  List<Restaurant> restaurants,
  String query, {
  bool allowSimilar = false,
}) {
  // Remembers which restaurant each dish belongs to
  final restaurantOf = Map<MenuItem, Restaurant>.identity();
  for (final restaurant in restaurants) {
    for (final dish in restaurant.availableItems) {
      restaurantOf[dish] = restaurant;
    }
  }
  // All dishes together, so a dish with the word in its name wins from a dish
  // of another restaurant that only has it in the description
  final dishes = dishesNamed(
    restaurantOf.keys.toList(),
    query,
    allowSimilar: allowSimilar,
  );
  return [
    for (final dish in dishes) (dish: dish, restaurant: restaurantOf[dish]!),
  ];
}

/// For "karahi gulberg": looks for "karahi" in the restaurants of Gulberg.
List<FoundDish> _withoutPlaceWords(List<Restaurant> restaurants, String query) {
  final words = searchWordsOf(query);
  final found = <FoundDish>[];
  for (final restaurant in restaurants) {
    final placeWords = wordsOf('${restaurant.name} ${restaurant.area}');
    final dishWords = [
      for (final word in words)
        if (!hasWord(placeWords, word)) word,
    ];
    // Only for places that are in the query, and only with a dish in it
    if (dishWords.isEmpty || dishWords.length == words.length) continue;
    found.addAll(_dishesIn([restaurant], dishWords.join(' ')));
  }
  return found;
}
