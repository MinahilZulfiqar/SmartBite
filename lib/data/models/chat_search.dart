import '../../core/utils/search_text.dart';
import 'budget_plan.dart';
import 'menu.dart';
import 'restaurant.dart';
import 'restaurant_filter.dart';

// The middle step of the chatbot. The AI turns a message into filters, this
// file finds real restaurants and meals, and then the AI writes a reply about
// them. No AI is used here, so nothing can be invented.

/// What the AI understood from a message.
class ChatFilters {
  const ChatFilters({
    this.isAboutFood = true,
    this.search = '',
    this.category,
    this.area = '',
    this.people = 0,
    this.budget = 0,
  });

  /// The answer of our Supabase function "chat".
  factory ChatFilters.fromJson(Map<String, dynamic> json) => ChatFilters(
    isAboutFood: json['is_about_food'] as bool,
    search: json['search'] as String,
    category: Category.values
        .where((category) => category.code == json['category'])
        .firstOrNull, // "any" becomes null
    area: json['area'] as String,
    people: json['people'] as int,
    budget: json['budget'] as int,
  );

  /// Sent with the next message, so "and for 5 people?" works.
  Map<String, dynamic> toJson() => {
    'is_about_food': isAboutFood,
    'search': search,
    'category': category?.code ?? 'any',
    'area': area,
    'people': people,
    'budget': budget,
  };

  final bool isAboutFood;
  final String search; // a dish or cuisine, empty = any
  final Category? category; // null = any
  final String area; // empty = any
  final int people; // 0 = not said
  final int budget; // for everyone together, 0 = not said

  /// "I am hungry" says nothing that we can search for.
  bool get isEmpty =>
      search.isEmpty && category == null && area.isEmpty && budget == 0;
}

/// What kind of answer the chat page shows.
enum ChatResultType {
  notAboutFood, // "hello"
  needsDetails, // "I am hungry"
  tooManyPeople, // we cannot plan a meal for them
  unknownArea, // we have no restaurants there
  nothingFound,
  overBudget, // see lowestPlan
  meals,
  places,
}

class ChatResult {
  const ChatResult(
    this.type,
    this.filters, {
    this.meals = const [],
    this.lowestPlan,
    this.places = const [],
    this.totalFound = 0,
    this.noMealNow = false,
    this.isOtherArea = false,
  });

  /// More cards than this are hard to read in a chat.
  static const maxCards = 3;

  final ChatResultType type;
  final ChatFilters filters;
  final List<BudgetPlan> meals; // open places first, then the cheapest
  final BudgetPlan? lowestPlan; // only for overBudget
  final List<Restaurant> places; // open ones first
  final int totalFound; // can be more than the cards

  /// True when there was a budget, but we could only find the places, because
  /// their matching dishes have no course yet.
  final bool noMealNow;

  /// True when the area has nothing, so these results are from other areas.
  final bool isOtherArea;

  /// The facts for the AI. It may use only these in its reply. Null when the
  /// app has its own fixed text, so we save a request to the AI.
  Map<String, dynamic>? factsForAi(DateTime now) {
    final facts = _facts(now);
    if (facts == null || !isOtherArea) return facts;
    return {
      // Only a fact. The AI copied an instruction word for word.
      'important':
          'No match in ${filters.area}. The results are from other areas.',
      ...facts,
    };
  }

  Map<String, dynamic>? _facts(DateTime now) => switch (type) {
    ChatResultType.notAboutFood ||
    ChatResultType.needsDetails ||
    ChatResultType.tooManyPeople => null,
    // The AI once called a dish price the "lowest budget" here
    ChatResultType.places when noMealNow => null,
    ChatResultType.unknownArea => {
      'found': 'nothing',
      'reason': 'SmartBite has no restaurants in this area yet',
      'area': filters.area,
    },
    ChatResultType.nothingFound => {
      'found': 'nothing',
      'reason': 'no restaurant in SmartBite matches this',
    },
    ChatResultType.overBudget => {
      'found': 'nothing within this budget',
      'people': lowestPlan!.request.people,
      'budget': filters.budget,
      'lowest_budget': lowestPlan!.total,
      'lowest_budget_restaurant': lowestPlan!.restaurant.name,
    },
    ChatResultType.meals => {
      'people': meals.first.request.people,
      'budget': filters.budget,
      'total_found': totalFound,
      'meals': [
        for (final meal in meals)
          {
            'restaurant': meal.restaurant.name,
            'area': meal.restaurant.area,
            // Only the first dish. With all of them, the AI repeated
            // everything that the card already shows.
            'main_dish': meal.lines.first.item.name,
            'total': meal.total,
            'per_person': meal.perPerson,
            'money_left': meal.moneyLeft,
            'all_prices_verified': !meal.hasUncheckedPrices(now),
            if (meal.restaurant.isClosedForNowAt(now)) 'open_now': 'no',
          },
      ],
    },
    ChatResultType.places => {
      'total_found': totalFound,
      'restaurants': [
        for (final place in places)
          {
            'name': place.name,
            'category': place.category.label,
            'area': place.area,
            'open_now': switch (place.isOpenAt(now)) {
              true => 'yes',
              false => 'no',
              null => 'not known',
            },
            'typical_dish_price': ?place.typicalPrice,
            if (filters.search.isNotEmpty) 'dishes': _dishFacts(place, now),
          },
      ],
    },
  };

  /// At most three dishes that match the search, the cheapest first.
  List<Map<String, dynamic>> _dishFacts(Restaurant place, DateTime now) {
    final names = RestaurantFilter(query: filters.search)
        .matchingDishes(place)
        .toSet();
    final dishes = [
      for (final dish in place.availableItems)
        if (names.contains(dish.name)) dish,
    ]..sort((a, b) => a.price.compareTo(b.price));
    return [
      for (final dish in dishes.take(3))
        {
          'name': dish.name,
          'portion': dish.portion.label,
          'price': dish.price,
          'price_verified': dish.priceStatusAt(now) == PriceStatus.verified,
        },
    ];
  }
}

/// Finds restaurants or meals for the filters. When the area has nothing, it
/// looks in all areas, because a karahi somewhere else is better than nothing.
ChatResult searchForChat(
  List<Restaurant> restaurants,
  ChatFilters filters,
  DateTime now,
) {
  final result = _search(restaurants, filters, now);
  final hasNothing =
      result.type == ChatResultType.unknownArea ||
      result.type == ChatResultType.nothingFound;
  if (!hasNothing || filters.area.isEmpty) return result;

  final elsewhere = _search(
    restaurants,
    ChatFilters(
      search: filters.search,
      category: filters.category,
      people: filters.people,
      budget: filters.budget,
    ),
    now,
  );
  return switch (elsewhere.type) {
    ChatResultType.meals ||
    ChatResultType.places ||
    ChatResultType.overBudget => ChatResult(
      elsewhere.type,
      filters,
      meals: elsewhere.meals,
      lowestPlan: elsewhere.lowestPlan,
      places: elsewhere.places,
      totalFound: elsewhere.totalFound,
      noMealNow: elsewhere.noMealNow,
      isOtherArea: true,
    ),
    _ => result,
  };
}

ChatResult _search(
  List<Restaurant> restaurants,
  ChatFilters filters,
  DateTime now,
) {
  if (!filters.isAboutFood) {
    return ChatResult(ChatResultType.notAboutFood, filters);
  }
  if (filters.isEmpty) return ChatResult(ChatResultType.needsDetails, filters);
  if (filters.budget > 0 && filters.people > maxPeople) {
    return ChatResult(ChatResultType.tooManyPeople, filters);
  }

  // "DHA" also finds "DHA Phase 5"
  final nearby = [
    for (final restaurant in restaurants)
      if (matchesSearch(filters.area, restaurant.area)) restaurant,
  ];
  if (nearby.isEmpty) return ChatResult(ChatResultType.unknownArea, filters);
  // Only places that are closed for longer. Closed for the night is fine.
  nearby.removeWhere((place) => place.availability != Availability.open);

  if (filters.budget > 0) {
    final result = suggestMeals(
      nearby,
      BudgetRequest(
        budget: filters.budget,
        people: filters.people == 0 ? 1 : filters.people,
        category: filters.category,
        dish: filters.search,
      ),
      now,
    );
    if (result.plans.isNotEmpty) {
      return ChatResult(
        ChatResultType.meals,
        filters,
        meals: result.plans.take(ChatResult.maxCards).toList(),
        totalFound: result.plans.length,
      );
    }
    if (result.lowestPlan case final lowest?) {
      return ChatResult(ChatResultType.overBudget, filters, lowestPlan: lowest);
    }
    // No meal at all, because no matching dish has a course. Then we still
    // show the places below.
  }

  final found = RestaurantFilter(
    query: filters.search,
    categories: {?filters.category},
  ).apply(nearby, now);
  if (found.isEmpty) return ChatResult(ChatResultType.nothingFound, filters);

  bool isClosed(Restaurant place) => place.isClosedForNowAt(now);
  final openFirst = [
    ...found.where((place) => !isClosed(place)),
    ...found.where(isClosed),
  ];
  return ChatResult(
    ChatResultType.places,
    filters,
    places: openFirst.take(ChatResult.maxCards).toList(),
    totalFound: found.length,
    noMealNow: filters.budget > 0,
  );
}
