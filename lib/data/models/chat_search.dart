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
    this.isFollowUp = false,
    this.wantsDeals = false,
    this.placeIds = const {},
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
    isFollowUp: json['is_follow_up'] as bool? ?? false,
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
  final bool isFollowUp; // "and for 6 people?"
  final bool wantsDeals; // our own code finds this, see [completeFilters]

  /// The restaurants that the user named, empty = any. Our own code finds them,
  /// see [addNamedPlaces].
  final Set<String> placeIds;

  ChatFilters _withPlaces(Set<String> ids) => _copy(placeIds: ids);

  /// The same question, for this number of people.
  ChatFilters withPeople(int number) => _copy(people: number);

  ChatFilters _copy({int? people, Set<String>? placeIds}) => ChatFilters(
    isAboutFood: isAboutFood,
    search: search,
    category: category,
    area: area,
    people: people ?? this.people,
    budget: budget,
    isFollowUp: isFollowUp,
    wantsDeals: wantsDeals,
    placeIds: placeIds ?? this.placeIds,
  );

  /// "I am hungry" says nothing that we can search for.
  bool get isEmpty =>
      search.isEmpty &&
      category == null &&
      area.isEmpty &&
      budget == 0 &&
      !wantsDeals &&
      placeIds.isEmpty;
}

const _numberWords = {
  'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5, 'six': 6, 'seven': 7, //
  'eight': 8, 'nine': 9, 'ten': 10,
};

/// The answer to "For how many people?", such as "4", "for four people" or
/// "hum 4 log hain". Null when the message says anything else. Our own code
/// reads this, so a short answer is always understood and needs no AI.
int? peopleIn(String message) {
  const others = {
    'about', 'and', 'are', 'for', 'friends', 'hain', 'hum', 'just', 'ke', //
    'liye', 'log', 'of', 'only', 'people', 'person', 'persons', 'us', 'we',
  };
  int? people;
  for (final word in wordsOf(message)) {
    if (others.contains(word)) continue;
    final number = int.tryParse(word) ?? _numberWords[word];
    if (number == null || people != null) return null;
    people = number;
  }
  // "2000" is a budget
  return people != null && people >= 1 && people <= maxPeople ? people : null;
}

const _dealWords = {
  'deal',
  'deals',
  'discount',
  'discounts',
  'offer',
  'offers',
};

/// Repairs what the AI sometimes gets wrong. Used before [addNamedPlaces].
///
/// - "Breakfast in Gulberg": the backup AI forgot the breakfast. So we look for
///   words that are a cuisine or a menu section in our own data.
/// - "Desi" and "fast food" are categories and not dishes.
/// - "Any deals on karahi?": the AI has no field for deals.
/// - The backup AI sometimes adds an area that nobody typed.
ChatFilters completeFilters(
  ChatFilters filters,
  String message,
  List<Restaurant> restaurants, {
  ChatFilters? earlier,
}) {
  final words = wordsOf(message);
  final wantsDeals = words.any(_dealWords.contains);
  var search = searchWordsOf(filters.search)
      .where((word) => !_dealWords.contains(word))
      .join(' ');
  var category = filters.category;

  if (search.isEmpty) {
    final foodWords = {
      for (final restaurant in restaurants) ...[
        for (final cuisine in restaurant.cuisines) cuisine.toLowerCase(),
        for (final dish in restaurant.availableItems)
          (dish.section ?? '').toLowerCase().trim(),
      ],
    };
    search = words
        .where((word) => foodWords.any((food) => _isSameFood(word, food)))
        .join(' ');
    // The dish is enough, like in our Supabase function
    if (search.isNotEmpty) category = null;
  }
  for (final value in Category.values) {
    if (search == searchWordsOf(value.label).join(' ')) {
      search = '';
      category = value;
    }
  }
  return ChatFilters(
    isAboutFood: filters.isAboutFood || wantsDeals,
    search: search,
    category: category,
    area: _isRealArea(filters.area, message, earlier) ? filters.area : '',
    people: filters.people,
    budget: filters.budget,
    isFollowUp: filters.isFollowUp,
    wantsDeals: wantsDeals,
  );
}

/// True when a word of the [area] is in the message, or when the area comes
/// from the question before. In Urdu letters we cannot check it.
bool _isRealArea(String area, String message, ChatFilters? earlier) {
  if (area == earlier?.area) return true;
  if (RegExp('[\u0600-\u06FF]').hasMatch(message)) return true;
  final words = wordsOf(message);
  return wordsOf(area).any((word) => hasWord(words, word, allowSimilar: true));
}

/// "Burger" and "burgers" are the same.
bool _isSameFood(String a, String b) => a == b || '${a}s' == b || a == '${b}s';

/// Looks for restaurant names in the [message], so "burger from grub shack"
/// shows only Grub Shack. The AI does not do this, because it sometimes took a
/// name for a dish or an area.
ChatFilters addNamedPlaces(
  ChatFilters filters,
  String message,
  List<Restaurant> restaurants, {
  ChatFilters? earlier,
}) {
  final words = searchWordsOf(message);
  final named = <Restaurant>[];
  final nameWords = <String>{};
  final namePositions = <int>{}; // which words of the message are a name

  for (final restaurant in restaurants) {
    // Nobody types the "(Sample)" of a name
    final name = searchWordsOf(
      restaurant.name.replaceAll(RegExp(r'\(.*?\)'), ''),
    );
    if (name.isEmpty) continue;
    for (var start = 0; start < words.length; start++) {
      if (name.length == 1 &&
          name.single == words[start] &&
          _isNumber(words, start, filters.people)) {
        continue;
      }
      for (
        var end = start + 1;
        end <= words.length && end <= start + name.length;
        end++
      ) {
        // Without spaces, so "grubshack" is also found
        final part = words.sublist(start, end);
        if (!_isSameName(part.join(), name.join())) continue;
        if (!named.contains(restaurant)) named.add(restaurant);
        nameWords.addAll([...name, ...part]);
        namePositions.addAll([for (var i = start; i < end; i++) i]);
      }
    }
  }

  if (named.isEmpty) {
    // "And under 1000?" is still about the restaurant of the question before,
    // but "in DHA instead" is not
    final isSamePlace =
        filters.isFollowUp &&
        filters.isAboutFood &&
        filters.category == null &&
        filters.area == earlier?.area;
    return isSamePlace ? filters._withPlaces(earlier!.placeIds) : filters;
  }

  // The AI may have put the name in the dish. "Burger from Burger Adda" keeps
  // "burger", because that word is also there without the name.
  final otherWords = [
    for (final (index, word) in words.indexed)
      if (!namePositions.contains(index)) word,
  ];
  final dish = [
    for (final word in searchWordsOf(filters.search))
      if (!nameWords.contains(word) || hasWord(otherWords, word)) word,
  ].join(' ');
  return ChatFilters(
    search: dish.isEmpty ? _dishIn(otherWords, named) : dish,
    // An area helps only when it is the area of a named restaurant
    area: named.any((place) => matchesSearch(filters.area, place.area))
        ? filters.area
        : '',
    people: filters.people,
    budget: filters.budget,
    isFollowUp: filters.isFollowUp,
    wantsDeals: filters.wantsDeals,
    placeIds: {for (final place in named) place.id},
  );
}

/// A restaurant can have the name "FOUR". In "karahi for four" the word is a
/// number, and in "burger from four" it is the restaurant.
bool _isNumber(List<String> words, int index, int people) {
  if (!_numberWords.containsKey(words[index])) return false;
  final before = index == 0 ? '' : words[index - 1];
  if (const {'from', 'at', 'does', 'is'}.contains(before)) return false;
  return before == 'for' || people > 0;
}

/// The words that are in a dish name or section of these [places]. For "burger
/// from grub shack" the AI once said only "fast food", without the burger.
String _dishIn(List<String> words, List<Restaurant> places) {
  final menuWords = wordsOf(
    [
      for (final place in places)
        for (final dish in place.availableItems)
          '${dish.name} ${dish.section ?? ''}',
    ].join(' '),
  );
  final dish = [
    for (final word in words)
      // Short words, such as "for", could be the start of another word
      if (word.length > 3 && hasWord(menuWords, word)) word,
  ].join(' ');
  // All words together must be one dish, or we show the whole restaurant
  final isDish = places.any(
    (place) => RestaurantFilter(query: dish).matchingDishes(place).isNotEmpty,
  );
  return isDish ? dish : '';
}

/// One wrong letter is fine in a long name: "grub shak". In a short one it
/// could be another word, such as "cake" for "Cafe".
bool _isSameName(String text, String name) =>
    text == name || name.length >= 6 && isTypo(text, name);

/// A restaurant with the dishes that match, the cheapest first.
typedef DishMatch = ({Restaurant restaurant, List<MenuItem> dishes});

/// What kind of answer the chat page shows.
enum ChatResultType {
  notAboutFood, // "hello"
  needsDetails, // "I am hungry"
  tooManyPeople, // we cannot plan a meal for them
  unknownArea, // we have no restaurants there
  nothingFound,
  noDeals, // they asked for a deal, and there is none
  overBudget, // see lowestPlan
  meals,
  dishes, // a dish and a budget, but not for how many people
  places,
}

class ChatResult {
  const ChatResult(
    this.type,
    this.filters, {
    this.meals = const [],
    this.dishes = const [],
    this.lowestPlan,
    this.places = const [],
    this.totalFound = 0,
    this.noMealNow = false,
    this.isOtherArea = false,
    this.isDishMissing = false,
  });

  /// More cards than this are hard to read in a chat.
  static const maxCards = 3;

  final ChatResultType type;
  final ChatFilters filters;
  final List<BudgetPlan> meals; // open ones first, then closest to the budget
  final List<DishMatch> dishes; // open places first, then the cheapest
  final BudgetPlan? lowestPlan; // only for overBudget
  final List<Restaurant> places; // open ones first
  final int totalFound; // can be more than the cards

  /// True when there was a budget, but we could only find the places, because
  /// their matching dishes have no course yet.
  final bool noMealNow;

  /// True when the area has nothing, so these results are from other areas.
  final bool isOtherArea;

  /// True when the restaurant that the user named does not have the dish. We
  /// show the restaurant, and the text says that the dish is not there.
  final bool isDishMissing;

  /// True for "fast food under 3000". We cannot plan a meal without the number
  /// of people, so we show places and ask for it.
  bool get asksForPeople =>
      type == ChatResultType.places &&
      filters.budget > 0 &&
      filters.people == 0 &&
      !noMealNow &&
      !isDishMissing;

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
    ChatResultType.noDeals ||
    ChatResultType.tooManyPeople => null,
    // The AI once called a dish price the "lowest budget" here
    // The app counts the dishes itself. The AI named only one of them.
    ChatResultType.dishes => null,
    ChatResultType.places when noMealNow || isDishMissing || asksForPeople =>
      null,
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
            // With only the total, the AI said that the main dish costs that
            'main_dish_price': meal.lines.first.item.price,
            if (meal.lines.length > 1)
              'total_with_other_dishes_and_drinks': meal.total
            else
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
            if (filters.wantsDeals)
              'active_deals': [
                for (final deal in place.activeDeals(now).take(3)) deal.title,
              ],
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
  if (filters.placeIds.isNotEmpty) {
    return _searchNamedPlaces(restaurants, filters, now);
  }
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
      wantsDeals: filters.wantsDeals,
    ),
    now,
  );
  return switch (elsewhere.type) {
    ChatResultType.meals ||
    ChatResultType.dishes ||
    ChatResultType.places ||
    ChatResultType.overBudget => ChatResult(
      elsewhere.type,
      filters,
      meals: elsewhere.meals,
      dishes: elsewhere.dishes,
      lowestPlan: elsewhere.lowestPlan,
      places: elsewhere.places,
      totalFound: elsewhere.totalFound,
      noMealNow: elsewhere.noMealNow,
      isOtherArea: true,
    ),
    _ => result,
  };
}

/// Looks only in the restaurants that the user named.
ChatResult _searchNamedPlaces(
  List<Restaurant> restaurants,
  ChatFilters filters,
  DateTime now,
) {
  final named = [
    for (final restaurant in restaurants)
      if (filters.placeIds.contains(restaurant.id)) restaurant,
  ];
  final result = _search(named, filters, now);
  if (result.type != ChatResultType.nothingFound) return result;
  return ChatResult(
    ChatResultType.places,
    filters,
    places: named.take(ChatResult.maxCards).toList(),
    totalFound: named.length,
    isDishMissing: true,
  );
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
  // A place that the user named stays, and its card says that it is closed.
  if (filters.placeIds.isEmpty) {
    nearby.removeWhere((place) => place.availability != Availability.open);
  }

  // "Burger under 1500" is no meal for a group, so show what they can buy
  if (filters.budget > 0 && filters.people == 0) {
    final matches = _dishesWithin(nearby, filters, now);
    if (matches.isNotEmpty) {
      return ChatResult(
        ChatResultType.dishes,
        filters,
        dishes: matches.take(ChatResult.maxCards).toList(),
        totalFound: matches.length,
      );
    }
    final places = _placesWithin(nearby, filters, now);
    if (places.isNotEmpty) {
      return ChatResult(
        ChatResultType.places,
        filters,
        places: places.take(ChatResult.maxCards).toList(),
        totalFound: places.length,
      );
    }
  }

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
    onlyWithDeals: filters.wantsDeals,
  ).apply(nearby, now);
  if (found.isEmpty && filters.wantsDeals) {
    return ChatResult(ChatResultType.noDeals, filters);
  }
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

/// For a budget without a dish and without a number of people: the restaurants
/// where a typical dish is within the budget. Open places come first, and then
/// the one that is closest to the budget.
List<Restaurant> _placesWithin(
  List<Restaurant> restaurants,
  ChatFilters filters,
  DateTime now,
) {
  final wantsKitchen = isKitchen(filters.search, restaurants);
  if (filters.search.isNotEmpty && !wantsKitchen) return [];
  final found = [
    for (final place in RestaurantFilter(
      categories: {?filters.category},
      onlyWithDeals: filters.wantsDeals,
    ).apply(restaurants, now))
      if (!wantsKitchen || hasKitchen(place, filters.search))
        if (place.typicalPrice case final price? when price <= filters.budget)
          (place: place, price: price),
  ]..sort((a, b) => b.price.compareTo(a.price));
  return [
    for (final isClosed in [false, true])
      for (final (:place, price: _) in found)
        if (place.isClosedForNowAt(now) == isClosed) place,
  ];
}

/// The restaurants that have the dish within the budget. Open places come
/// first, and then the one with the cheapest dish.
List<DishMatch> _dishesWithin(
  List<Restaurant> restaurants,
  ChatFilters filters,
  DateTime now,
) {
  // "Arabic" is a kitchen and no dish, so suggest a meal there
  if (filters.search.isEmpty || isKitchen(filters.search, restaurants)) {
    return [];
  }
  List<DishMatch> find({required bool allowSimilar}) => [
    for (final restaurant in restaurants)
      if (dishesNamed(
            restaurant.availableItems.toList(),
            filters.search,
            allowSimilar: allowSimilar,
          )
          case final dishes when dishes.isNotEmpty)
        (restaurant: restaurant, dishes: dishes),
  ];
  var found = find(allowSimilar: false);
  // Like in Explore: similar words only when nothing has the exact word
  if (found.isEmpty) found = find(allowSimilar: true);

  final matches = <DishMatch>[];
  for (final (:restaurant, :dishes) in found) {
    dishes.sort((a, b) => a.price.compareTo(b.price));
    final names = <String>{};
    final affordable = [
      for (final dish in dishes)
        // A dish with more portions is shown once, with its cheapest one
        if (dish.price <= filters.budget && names.add(dish.name)) dish,
    ];
    if (affordable.isNotEmpty) {
      matches.add((restaurant: restaurant, dishes: affordable));
    }
  }
  int closedLast(DishMatch match) =>
      match.restaurant.isClosedForNowAt(now) ? 1 : 0;
  matches.sort((a, b) {
    final byOpen = closedLast(a).compareTo(closedLast(b));
    return byOpen != 0
        ? byOpen
        : a.dishes.first.price.compareTo(b.dishes.first.price);
  });
  return matches;
}
