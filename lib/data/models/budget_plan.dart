import '../../core/utils/search_text.dart';
import 'menu.dart';
import 'restaurant.dart';

// Budget suggestions with plain rules, no AI. The Budget page uses this file,
// and the chatbot uses the same function, so both give the same answer.
//
// The rules for each restaurant:
// 1. Skip it when it is temporarily or permanently closed, or in another
//    category or area. Closed for the night is fine, but open places come first.
// 2. Find the cheapest main dishes that are enough for everyone.
//    If they cost more than the budget, the restaurant does not fit.
// 3. Money left? Add the cheapest sides, but only if there is enough for
//    everyone. Then do the same with drinks.
//
// The chatbot can also ask for a dish, such as "karahi". Then only dishes that
// match it can be the main dish. If it is no main dish, such as "coffee", the
// suggestion has only that.

/// What the user asks for. Null means "any".
class BudgetRequest {
  const BudgetRequest({
    required this.budget,
    required this.people,
    this.category,
    this.area,
    this.dish = '',
  });

  final int budget; // for everyone together, in rupees
  final int people;
  final Category? category;
  final String? area;
  final String dish; // empty = any dish
}

/// One dish in a suggestion, for example 2 x Chicken Karahi.
class BudgetLine {
  const BudgetLine(this.item, this.quantity);

  final MenuItem item;
  final int quantity;

  int get total => item.price * quantity;
}

/// A meal for everyone at one restaurant.
class BudgetPlan {
  const BudgetPlan({
    required this.restaurant,
    required this.request,
    required this.lines,
  });

  final Restaurant restaurant;
  final BudgetRequest request;
  final List<BudgetLine> lines; // mains first, then sides, then drinks

  int get total => _totalOf(lines);
  int get moneyLeft => request.budget - total;

  /// Rounded up, so everyone together always pays enough.
  int get perPerson => (total / request.people).ceil();

  /// True when at least one price was not checked in the last 3 months.
  bool hasUncheckedPrices(DateTime now) =>
      lines.any((line) => line.item.priceStatusAt(now) != PriceStatus.verified);
}

class BudgetResult {
  const BudgetResult({required this.plans, this.lowestPlan});

  /// One meal for each restaurant that fits. Open places come first, and then
  /// the cheapest one.
  final List<BudgetPlan> plans;

  /// The cheapest meal of all, also when it is over the budget. Its total is
  /// the lowest budget that works. Null when no restaurant matches at all.
  final BudgetPlan? lowestPlan;
}

/// A bigger group should call the restaurant. The database has the same limit for
/// how many people a dish serves.
const maxPeople = 50;

/// Finds a meal at each restaurant. [now] decides which places are open. Places
/// that are only closed for the night are included, to plan for later.
BudgetResult suggestMeals(
  List<Restaurant> restaurants,
  BudgetRequest request,
  DateTime now,
) {
  final plans = <BudgetPlan>[];
  BudgetPlan? lowest;
  // Like the search in Explore: similar words, such as "kebab" for "kabab",
  // count only when no restaurant has the exact word
  final allowSimilar = !restaurants.any(
    (restaurant) => _wantedDishes(restaurant, request.dish).isNotEmpty,
  );

  final wantsKitchen = isKitchen(request.dish, restaurants);

  for (final restaurant in restaurants) {
    if (!_matches(restaurant, request)) continue;
    if (wantsKitchen && !_hasKitchen(restaurant, request.dish)) continue;
    final wanted = _wantedDishes(
      restaurant,
      wantsKitchen ? '' : request.dish, // every dish there is fine
      allowSimilar: allowSimilar,
    );
    final mainDishes = _ofCourse(wanted, Course.main);
    final isMeal = mainDishes.isNotEmpty;
    // Without a wished dish we need a main dish. A place with only drinks is
    // no place for dinner.
    if (!isMeal && request.dish.isEmpty) continue;
    final mains = _cheapestFor(request.people, isMeal ? mainDishes : wanted);
    if (mains == null) continue; // it does not have the dish

    BudgetPlan plan(List<BudgetLine> lines) =>
        BudgetPlan(restaurant: restaurant, request: request, lines: lines);

    final onlyMains = plan(mains);
    if (lowest == null || onlyMains.total < lowest.total) lowest = onlyMains;
    if (onlyMains.moneyLeft >= 0) {
      plans.add(plan(isMeal ? _addExtras(mains, restaurant, request) : mains));
    }
  }
  int closedLast(BudgetPlan plan) =>
      plan.restaurant.isClosedForNowAt(now) ? 1 : 0;
  plans.sort((a, b) {
    final byOpen = closedLast(a).compareTo(closedLast(b));
    return byOpen != 0 ? byOpen : a.total.compareTo(b.total);
  });
  return BudgetResult(plans: plans, lowestPlan: lowest);
}

bool _matches(Restaurant restaurant, BudgetRequest request) {
  if (request.category != null && restaurant.category != request.category) {
    return false;
  }
  if (request.area != null && restaurant.area != request.area) return false;
  // Skips only places that are temporarily or permanently closed
  return restaurant.availability == Availability.open;
}

const _kitchens = {
  'arabic', 'arabian', 'chinese', 'french', 'indian', 'italian', 'japanese', //
  'korean', 'lebanese', 'mexican', 'pakistani', 'thai', 'turkish',
};

/// True when the [wish] is a kitchen that one of the [restaurants] has. For
/// "arabic food" we want a real meal there, and not only an "Arabic bread".
bool isKitchen(String wish, List<Restaurant> restaurants) =>
    _kitchens.contains(searchWordsOf(wish).join(' ')) &&
    restaurants.any((restaurant) => _hasKitchen(restaurant, wish));

/// The first five letters are enough, so "arabic" finds "Arabian".
bool _hasKitchen(Restaurant restaurant, String wish) {
  final word = searchWordsOf(wish).join(' ');
  final start = word.length > 5 ? word.substring(0, 5) : word;
  return hasWord(wordsOf(restaurant.cuisines.join(' ')), start);
}

/// The dishes that the user asked for, or all dishes. A dish without a course is
/// skipped, because we do not know yet what it is.
List<MenuItem> _wantedDishes(
  Restaurant restaurant,
  String wish, {
  bool allowSimilar = false,
}) {
  final dishes = [
    for (final dish in restaurant.availableItems)
      if (dish.course != null) dish,
  ];
  if (wish.isEmpty) return dishes;
  final named = dishesNamed(dishes, wish, allowSimilar: allowSimilar);
  if (named.isNotEmpty) return named;
  // "Italian" is no dish, but every dish of an Italian restaurant is fine
  return matchesSearch(wish, restaurant.cuisines.join(' ')) ? dishes : [];
}

/// The [dishes] that match a wish, such as "burger". The chatbot also uses it.
List<MenuItem> dishesNamed(
  List<MenuItem> dishes,
  String wish, {
  bool allowSimilar = false,
}) {
  // The name and section first, and the description only when they find
  // nothing. Otherwise "fries" would suggest a broast "with fries".
  for (final textOf in <String Function(MenuItem)>[
    (dish) => '${dish.name} ${dish.section ?? ''}',
    (dish) => '${dish.name} ${dish.section ?? ''} ${dish.description ?? ''}',
  ]) {
    final found = [
      for (final dish in dishes)
        if (matchesSearch(wish, textOf(dish), allowSimilar: allowSimilar)) dish,
    ];
    if (found.isNotEmpty) return found;
  }
  return [];
}

List<MenuItem> _ofCourse(Iterable<MenuItem> dishes, Course course) => [
  for (final dish in dishes)
    if (dish.course == course) dish,
];

/// The mains, plus sides and drinks as long as the money is enough.
List<BudgetLine> _addExtras(
  List<BudgetLine> mains,
  Restaurant restaurant,
  BudgetRequest request,
) {
  final lines = [...mains];
  for (final course in [Course.side, Course.drink]) {
    final extras = _cheapestFor(
      request.people,
      _ofCourse(restaurant.availableItems, course),
    );
    if (extras != null &&
        _totalOf(lines) + _totalOf(extras) <= request.budget) {
      lines.addAll(extras);
    }
  }
  return lines;
}

/// The cheapest of these [dishes] that are enough for [people], or null when
/// there are none.
///
/// It first solves the problem for 1 person, then 2, then 3, and so on. For 5
/// people it tries every dish as the last one: a karahi for 4 leaves 1 person,
/// and the best answer for 1 person is already known.
List<BudgetLine>? _cheapestFor(int people, List<MenuItem> dishes) {
  if (dishes.isEmpty) return null;

  // Position 3 is the best answer for 3 people. For 0 people it is nothing.
  final best = <({int cost, List<MenuItem> dishes})>[(cost: 0, dishes: [])];
  for (var count = 1; count <= people; count++) {
    ({int cost, List<MenuItem> dishes})? cheapest;
    for (final dish in dishes) {
      final others = dish.serves >= count ? 0 : count - dish.serves;
      final cost = best[others].cost + dish.price;
      if (cheapest == null || cost < cheapest.cost) {
        cheapest = (cost: cost, dishes: [...best[others].dishes, dish]);
      }
    }
    best.add(cheapest!);
  }
  return _countDishes(best.last.dishes);
}

/// Biryani, Karahi, Karahi becomes 2 x Karahi and 1 x Biryani, with the most
/// expensive dish first.
List<BudgetLine> _countDishes(List<MenuItem> dishes) {
  final counts = <MenuItem, int>{};
  for (final dish in dishes) {
    counts[dish] = (counts[dish] ?? 0) + 1;
  }
  return [
    for (final MapEntry(key: dish, value: quantity) in counts.entries)
      BudgetLine(dish, quantity),
  ]..sort((a, b) => b.item.price.compareTo(a.item.price));
}

int _totalOf(List<BudgetLine> lines) =>
    lines.fold(0, (sum, line) => sum + line.total);
