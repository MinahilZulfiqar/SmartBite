import 'menu.dart';
import 'restaurant.dart';

// Budget suggestions with plain rules, no AI. The Budget page uses this file,
// and the chatbot will use the same function, so both give the same answer.
//
// The rules for each restaurant:
// 1. Skip it when it is closed, or in another category or area.
// 2. Find the cheapest main dishes that are enough for everyone.
//    If they cost more than the budget, the restaurant does not fit.
// 3. Money left? Add the cheapest sides, but only if there is enough for
//    everyone. Then do the same with drinks.

/// What the user asks for. Null means "any".
class BudgetRequest {
  const BudgetRequest({
    required this.budget,
    required this.people,
    this.category,
    this.area,
  });

  final int budget; // for everyone together, in rupees
  final int people;
  final Category? category;
  final String? area;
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

  /// One meal for each restaurant that fits, the cheapest one first.
  final List<BudgetPlan> plans;

  /// The cheapest meal of all, also when it is over the budget. Its total is
  /// the lowest budget that works. Null when no restaurant matches at all.
  final BudgetPlan? lowestPlan;
}

/// Finds a meal at each restaurant. [now] decides which places are open.
BudgetResult suggestMeals(
  List<Restaurant> restaurants,
  BudgetRequest request,
  DateTime now,
) {
  final plans = <BudgetPlan>[];
  BudgetPlan? lowest;

  for (final restaurant in restaurants) {
    if (!_matches(restaurant, request, now)) continue;
    final mains = _cheapestFor(request.people, restaurant, Course.main);
    if (mains == null) continue; // no main dishes

    BudgetPlan plan(List<BudgetLine> lines) =>
        BudgetPlan(restaurant: restaurant, request: request, lines: lines);

    final onlyMains = plan(mains);
    if (lowest == null || onlyMains.total < lowest.total) lowest = onlyMains;
    if (onlyMains.moneyLeft >= 0) {
      plans.add(plan(_addExtras(mains, restaurant, request)));
    }
  }
  plans.sort((a, b) => a.total.compareTo(b.total));
  return BudgetResult(plans: plans, lowestPlan: lowest);
}

bool _matches(Restaurant restaurant, BudgetRequest request, DateTime now) {
  if (request.category != null && restaurant.category != request.category) {
    return false;
  }
  if (request.area != null && restaurant.area != request.area) return false;
  // Null means that we do not know the hours. Those places stay in, and the
  // page says so.
  return restaurant.isOpenAt(now) != false;
}

/// The mains, plus sides and drinks as long as the money is enough.
List<BudgetLine> _addExtras(
  List<BudgetLine> mains,
  Restaurant restaurant,
  BudgetRequest request,
) {
  final lines = [...mains];
  for (final course in [Course.side, Course.drink]) {
    final extras = _cheapestFor(request.people, restaurant, course);
    if (extras != null &&
        _totalOf(lines) + _totalOf(extras) <= request.budget) {
      lines.addAll(extras);
    }
  }
  return lines;
}

/// The cheapest dishes of one [course] that are enough for [people], or null
/// when the restaurant has none.
///
/// It first solves the problem for 1 person, then 2, then 3, and so on. For 5
/// people it tries every dish as the last one: a karahi for 4 leaves 1 person,
/// and the best answer for 1 person is already known.
List<BudgetLine>? _cheapestFor(
  int people,
  Restaurant restaurant,
  Course course,
) {
  final dishes = restaurant.availableItems
      .where((dish) => dish.course == course)
      .toList();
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
