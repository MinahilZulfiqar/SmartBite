import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartbite/data/models/chat_search.dart';
import 'package:smartbite/data/models/menu.dart';
import 'package:smartbite/data/models/opening_hours.dart';
import 'package:smartbite/data/models/restaurant.dart';

final now = DateTime(2026, 12, 30, 20);

MenuItem dish(
  String name,
  int price, {
  Course? course = Course.main,
  int serves = 1,
  String? section,
  String? description,
  bool isVerified = true,
}) => MenuItem(
  id: name,
  name: name,
  portion: Portion.full,
  price: price,
  course: course,
  serves: serves,
  section: section,
  description: description,
  priceVerifiedAt: isVerified ? now : null,
);

Restaurant place(
  String name,
  List<MenuItem> items, {
  Category category = Category.desi,
  String area = 'Gulberg',
  List<String> cuisines = const [],
  Availability availability = Availability.open,
  OpeningHours hours = const OpeningHours({}),
}) => Restaurant(
  id: name,
  name: name,
  category: category,
  area: area,
  cuisines: cuisines,
  availability: availability,
  openingHours: hours,
  menus: [Menu(id: 'm', name: 'Main menu', items: items)],
);

/// Closed at 8 PM, the time of these tests.
final morning = OpeningHours({
  for (var day = 1; day <= 7; day++) day: (open: 480, close: 720),
});

final dera = place('Lahori Dera', [
  dish('Chicken Karahi', 2300, serves: 4, isVerified: false),
  dish('Biryani', 480),
  dish('BBQ Platter', 2600, serves: 2, section: 'BBQ'),
  dish('Seekh Kabab', 800, serves: 2, section: 'BBQ'),
  dish('Naan', 90, course: Course.side),
  dish('Lassi', 260, course: Course.drink),
], area: 'Fort Road');
final adda = place(
  'Burger Adda',
  [
    dish('Zinger Burger', 600),
    dish('Broast', 500, description: 'Fried chicken with fries'),
    dish('Masala Fries', 280, course: Course.side),
    dish('Old Karahi', 100, course: null), // nobody chose its course yet
  ],
  category: Category.fastFood,
  area: 'Johar Town',
);
final cafe = place(
  'Chai Cafe',
  [
    dish('Sandwich', 700),
    dish('Latte', 650, course: Course.drink, section: 'Coffee'),
  ],
  category: Category.coffeeShop,
  area: 'DHA Phase 5',
  cuisines: ['Italian'],
);
final all = [dera, adda, cafe];

ChatResult ask(ChatFilters filters, [List<Restaurant>? places]) =>
    searchForChat(places ?? all, filters, now);

/// "Lahori Dera: 1 Chicken Karahi, 4 Naan"
List<String> mealsOf(ChatResult result) => [
  for (final meal in result.meals)
    '${meal.restaurant.name}: '
        '${meal.lines.map((l) => '${l.quantity} ${l.item.name}').join(', ')}',
];

List<String> placesOf(ChatResult result) => [
  for (final place in result.places) place.name,
];

void main() {
  test('Filters: from the AI and back', () {
    final json = {
      'is_about_food': true,
      'search': 'karahi',
      'category': 'fast_food',
      'area': 'Gulberg',
      'people': 4,
      'budget': 3000,
    };
    final filters = ChatFilters.fromJson(json);
    expect(filters.category, Category.fastFood);
    expect(filters.toJson(), json);
    final any = ChatFilters.fromJson({...json, 'category': 'any'});
    expect(any.category, isNull);
    expect(any.toJson()['category'], 'any');
  });

  group('Budget', () {
    test('Without a dish: the same meals as the budget page', () {
      final result = ask(const ChatFilters(people: 4, budget: 3000));
      expect(result.type, ChatResultType.meals);
      expect(mealsOf(result), [
        'Burger Adda: 4 Broast', // no money left for 4 fries
        'Chai Cafe: 4 Sandwich',
        'Lahori Dera: 2 Seekh Kabab, 4 Naan, 4 Lassi',
      ]);
      expect(result.meals.every((meal) => meal.total <= 3000), isTrue);
    });

    test('A dish: the meal is built around it', () {
      final result = ask(
        const ChatFilters(search: 'karahi', people: 4, budget: 3000),
      );
      // Not the cheaper kabab, and not the dish without a course
      expect(mealsOf(result), ['Lahori Dera: 1 Chicken Karahi, 4 Naan']);
    });

    test('A section counts too', () {
      final result = ask(
        const ChatFilters(search: 'bbq', people: 2, budget: 1000),
      );
      expect(mealsOf(result), ['Lahori Dera: 1 Seekh Kabab, 2 Naan']);
    });

    test('A name wins over a description', () {
      final result = ask(
        const ChatFilters(search: 'fries', people: 2, budget: 5000),
      );
      // Not the broast "with fries". Fries are a side, so nothing is added.
      expect(mealsOf(result), ['Burger Adda: 2 Masala Fries']);
    });

    test('A drink: only the drink', () {
      final result = ask(
        const ChatFilters(search: 'coffee', people: 2, budget: 1500),
      );
      expect(mealsOf(result), ['Chai Cafe: 2 Latte']);
    });

    test('A cuisine: any meal of that place', () {
      final result = ask(
        const ChatFilters(search: 'italian', people: 1, budget: 700),
      );
      expect(mealsOf(result), ['Chai Cafe: 1 Sandwich']);
    });

    test('Similar words, only when nothing has the exact word', () {
      final result = ask(
        const ChatFilters(search: 'kebab', people: 2, budget: 1000),
      );
      expect(mealsOf(result), ['Lahori Dera: 1 Seekh Kabab, 2 Naan']);
    });

    test('No number of people means one person', () {
      final result = ask(const ChatFilters(search: 'biryani', budget: 500));
      expect(mealsOf(result), ['Lahori Dera: 1 Biryani']);
    });

    test('Too low: the lowest budget for that dish', () {
      final result = ask(
        const ChatFilters(search: 'karahi', people: 5, budget: 3000),
      );
      expect(result.type, ChatResultType.overBudget);
      expect(result.lowestPlan!.total, 4600);
      final facts = result.factsForAi(now)!;
      expect(facts['lowest_budget'], 4600);
      expect(facts['lowest_budget_restaurant'], 'Lahori Dera');
    });

    test('Closed for the night: still a meal within the budget', () {
      final places = [
        place('Grub', [dish('Beef Burger', 799)], hours: morning),
        place('Adda', [dish('Beef Burger', 850)], hours: morning),
      ];
      final result = ask(
        const ChatFilters(search: 'beef burger', budget: 800),
        places,
      );
      // Not Adda, because 850 is more than the budget
      expect(mealsOf(result), ['Grub: 1 Beef Burger']);
      final meal = (result.factsForAi(now)!['meals'] as List).single as Map;
      expect(meal['open_now'], 'no');
    });

    test('A dish without a course: no meal, but the place is shown', () {
      final result = ask(const ChatFilters(search: 'old karahi', budget: 500));
      expect(result.type, ChatResultType.places);
      expect(placesOf(result), ['Burger Adda']);
      expect(result.noMealNow, isTrue);
      expect(result.factsForAi(now), isNull); // the app's own text
    });
  });

  group('No budget', () {
    test('A dish, a category or an area', () {
      List<String> find(ChatFilters filters) => placesOf(ask(filters));
      expect(find(const ChatFilters(search: 'karahi', people: 4)), [
        'Lahori Dera',
        'Burger Adda',
      ]);
      expect(find(const ChatFilters(category: Category.coffeeShop)), [
        'Chai Cafe',
      ]);
      expect(find(const ChatFilters(area: 'DHA')), ['Chai Cafe']);
      expect(find(const ChatFilters(area: 'johar town')), ['Burger Adda']);
    });

    test('Open places first, at most three cards', () {
      final items = [dish('Burger', 500)];
      final result = ask(const ChatFilters(search: 'burger'), [
        place('A', items, hours: morning),
        place('Gone', items, availability: Availability.permanentlyClosed),
        place('Pause', items, availability: Availability.temporarilyClosed),
        for (final name in ['B', 'C', 'D', 'E']) place(name, items),
      ]);
      expect(placesOf(result), ['B', 'C', 'D']);
      expect(result.totalFound, 5);
    });

    test('Nothing found, unknown area, and messages without a search', () {
      ChatResultType type(ChatFilters filters) => ask(filters).type;
      expect(
        type(const ChatFilters(search: 'sushi')),
        ChatResultType.nothingFound,
      );
      expect(
        type(const ChatFilters(search: 'sushi', people: 2, budget: 5000)),
        ChatResultType.nothingFound,
      );
      expect(
        type(const ChatFilters(area: 'Model Town')),
        ChatResultType.unknownArea,
      );
      expect(type(const ChatFilters(people: 4)), ChatResultType.needsDetails);
      expect(
        type(const ChatFilters(isAboutFood: false)),
        ChatResultType.notAboutFood,
      );
    });
  });

  test('Nothing in the area: shows other areas and says so', () {
    // Gulberg has none of these places, and DHA has no karahi
    for (final area in ['Gulberg', 'DHA']) {
      final result = ask(
        ChatFilters(search: 'karahi', area: area, people: 4, budget: 3000),
      );
      expect(result.type, ChatResultType.meals);
      expect(result.isOtherArea, isTrue);
      expect(result.meals.single.restaurant.name, 'Lahori Dera');
      expect(result.filters.area, area); // for the next message
      expect(result.factsForAi(now)!['important'], contains(area));
    }
    final here = ask(const ChatFilters(search: 'karahi', area: 'Fort Road'));
    expect(here.isOtherArea, isFalse);
    // Too expensive in this area is a real answer, so it does not look further
    final tooLow = ask(
      const ChatFilters(search: 'karahi', area: 'Fort Road', budget: 100),
    );
    expect(tooLow.type, ChatResultType.overBudget);
    expect(tooLow.isOtherArea, isFalse);
  });

  test('The facts for the AI are small, real and marked', () {
    final meal = ask(
      const ChatFilters(search: 'karahi', people: 4, budget: 3000),
    ).factsForAi(now)!;
    expect((meal['meals'] as List).single, {
      'restaurant': 'Lahori Dera',
      'area': 'Fort Road',
      'main_dish': 'Chicken Karahi',
      'total': 2660,
      'per_person': 665,
      'money_left': 340,
      'all_prices_verified': false,
    });

    final found = ask(const ChatFilters(search: 'latte')).factsForAi(now)!;
    final cafeFacts = (found['restaurants'] as List).single as Map;
    expect(cafeFacts['open_now'], 'not known');
    expect((cafeFacts['dishes'] as List).single['price'], 650);

    // Our function on Supabase refuses more than 6,000 letters
    final long = place('N' * 120, [
      for (var i = 0; i < 20; i++) dish('$i Karahi ${'x' * 130}', 500 + i),
    ], area: 'A' * 60);
    final facts = ask(const ChatFilters(search: 'karahi'), [
      long,
      long,
      long,
    ]).factsForAi(now);
    expect(jsonEncode(facts).length, lessThan(6000));

    // The app has its own text for these
    expect(ask(const ChatFilters(people: 2)).factsForAi(now), isNull);
  });
}
