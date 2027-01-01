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
// 3. Look for a meal closer to the budget: the main dish with the highest
//    price that still leaves money for sides and drinks. We aim for 80% of the
//    budget, because tax (about 16%) and delivery come on top.
// 4. Add the cheapest sides, but only if there is enough for everyone. Then do
//    the same with drinks. The meal may cost 85% of the budget at most.
// The meal that is closest to the budget comes first. When even the cheapest
// mains cost more than 85%, the restaurant is still shown, after the others.
//
// The chatbot can also ask for a dish, such as "karahi". Then only dishes that
// match it can be the main dish. If it is no main dish, such as "coffee", the
// suggestion has only that.
//
// For the category Coffee Shops, a place with only drinks suggests drinks, also
// close to 80% of the budget. Without that category it is skipped, because
// coffee is no dinner.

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

  /// We choose main dishes for 80% of the budget, because tax (about 16%) and
  /// delivery come on top.
  int get goal => budget * 80 ~/ 100;

  /// Sides and drinks may go a little over the goal, or a karahi would lose its
  /// naan for a few rupees. With 16% tax, 85% is still within the budget.
  int get limit => budget * 85 ~/ 100;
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

  /// True when there is enough money left for the tax.
  bool get hasMoneyForTax => total <= request.limit;

  /// True when the meal needs less than half of the budget. Then the card says
  /// so, because a lot of money left can look like a mistake.
  bool get isFarBelowBudget => total * 2 < request.budget;

  /// Rounded up, so everyone together always pays enough.
  int get perPerson => (total / request.people).ceil();

  /// True when at least one price was not checked in the last 3 months.
  bool hasUncheckedPrices(DateTime now) =>
      lines.any((line) => line.item.priceStatusAt(now) != PriceStatus.verified);
}

class BudgetResult {
  const BudgetResult({required this.plans, this.lowestPlan});

  /// One meal for each restaurant that fits. Open places come first, and then
  /// the meals that leave money for the tax, with the highest total first.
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
    if (wantsKitchen && !hasKitchen(restaurant, request.dish)) continue;
    final wanted = _wantedDishes(
      restaurant,
      wantsKitchen ? '' : request.dish, // every dish there is fine
      allowSimilar: allowSimilar,
    );
    final mainDishes = _ofCourse(wanted, Course.main);
    final isMeal = mainDishes.isNotEmpty;
    final List<MenuItem> choices;
    if (isMeal) {
      choices = mainDishes;
    } else if (request.dish.isNotEmpty) {
      choices = wanted; // for example "coffee"
    } else if (request.category == Category.coffeeShop) {
      choices = _ofCourse(wanted, Course.drink);
    } else {
      continue; // a place with only drinks is no place for dinner
    }
    final mains = _cheapestFor(request.people, choices);
    if (mains == null) continue; // it does not have the dish

    BudgetPlan plan(List<BudgetLine> lines) =>
        BudgetPlan(restaurant: restaurant, request: request, lines: lines);

    final onlyMains = plan(mains);
    if (lowest == null || onlyMains.total < lowest.total) lowest = onlyMains;
    if (onlyMains.moneyLeft >= 0) {
      final isCafe = restaurant.category == Category.coffeeShop;
      final meal = isMeal
          ? _addExtras(
              _mainsNearBudget(mains, choices, restaurant, request),
              restaurant,
              request,
            )
          : isCafe
          ? _closestToGoal(_choicesFor(mains, choices, request), request)
          : mains;
      plans.add(plan(meal ?? mains));
    }
  }
  int closedLast(BudgetPlan plan) =>
      plan.restaurant.isClosedForNowAt(now) ? 1 : 0;
  plans.sort((a, b) {
    final byOpen = closedLast(a).compareTo(closedLast(b));
    if (byOpen != 0) return byOpen;
    if (a.hasMoneyForTax != b.hasMoneyForTax) return a.hasMoneyForTax ? -1 : 1;
    // Closest to the goal first
    return a.hasMoneyForTax
        ? b.total.compareTo(a.total)
        : a.total.compareTo(b.total);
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
    restaurants.any((restaurant) => hasKitchen(restaurant, wish));

/// The first five letters are enough, so "arabic" finds "Arabian".
bool hasKitchen(Restaurant restaurant, String wish) {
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
  // Only real dishes. A place with the cuisine "Pizza" but no pizza on its menu
  // would suggest wings to someone who wants pizza.
  return dishesNamed(dishes, wish, allowSimilar: allowSimilar);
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

/// The main dishes that bring the meal close to the budget, or the [cheapest]
/// ones when nothing else fits.
List<BudgetLine> _mainsNearBudget(
  List<BudgetLine> cheapest,
  List<MenuItem> mainDishes,
  Restaurant restaurant,
  BudgetRequest request,
) {
  final people = request.people;
  final choices = _choicesFor(cheapest, mainDishes, request);

  int costOf(Course course) => _totalOf(
    _cheapestFor(people, _ofCourse(restaurant.availableItems, course)) ?? [],
  );
  final sides = costOf(Course.side);
  final drinks = costOf(Course.drink);

  // First keep money for sides and drinks, then for one of them
  for (final extras in [sides + drinks, sides, drinks, 0]) {
    final closest = _closestToGoal(choices, request, extras: extras);
    if (closest != null) return closest;
  }
  return cheapest;
}

/// The [cheapest] choice, and one choice for each of these [dishes].
List<List<BudgetLine>> _choicesFor(
  List<BudgetLine> cheapest,
  List<MenuItem> dishes,
  BudgetRequest request,
) {
  // All portions of one dish together, so 4 people get one large pizza and not
  // four small ones that cost more
  final portions = <String, List<MenuItem>>{};
  for (final dish in dishes) {
    portions.putIfAbsent(_nameWithoutSize(dish), () => []).add(dish);
  }
  return [
    cheapest,
    for (final sizes in portions.values)
      // No large pizza for one person
      if (sizes.any((dish) => dish.serves <= request.people))
        ?_cheapestFor(request.people, sizes),
  ];
}

/// The choice with the highest price that is within 80% of the budget and still
/// leaves money for the [extras]. Null when there is none.
List<BudgetLine>? _closestToGoal(
  List<List<BudgetLine>> choices,
  BudgetRequest request, {
  int extras = 0,
}) {
  final fitting = [
    for (final choice in choices)
      if (_totalOf(choice) + extras <= request.goal) choice,
  ];
  if (fitting.isEmpty) return null;
  return fitting.reduce((a, b) => _totalOf(b) > _totalOf(a) ? b : a);
}

/// "Tikka Pizza (Large)" and "Tikka Pizza (Small)" are the same dish. The
/// section counts too, because a menu can have two kinds of Chicken Karahi.
String _nameWithoutSize(MenuItem dish) {
  const sizes = {'half', 'full', 'small', 'medium', 'large'};
  final name = wordsOf(dish.name).where((word) => !sizes.contains(word));
  return '${dish.section}: ${name.join(' ')}';
}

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
    if (extras != null && _totalOf(lines) + _totalOf(extras) <= request.limit) {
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
