import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartbite/data/models/chat_search.dart';
import 'package:smartbite/data/models/deal.dart';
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
        'Burger Adda: 4 Zinger Burger', // 2,400, no money left for fries
        'Lahori Dera: 4 Biryani, 4 Naan', // 2,280
        'Chai Cafe: 4 Sandwich', // 2,800 leaves no money for the tax
      ]);
      expect(result.meals.every((meal) => meal.total <= 3000), isTrue);
    });

    test('A dish: the meal is built around it', () {
      final result = ask(
        const ChatFilters(search: 'karahi', people: 4, budget: 3200),
      );
      // Not the cheaper kabab, and not the dish without a course
      expect(mealsOf(result), ['Lahori Dera: 1 Chicken Karahi, 4 Naan']);
    });

    test('A section counts too', () {
      final result = ask(
        const ChatFilters(search: 'bbq', people: 2, budget: 1200),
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
        const ChatFilters(search: 'kebab', people: 2, budget: 1200),
      );
      expect(mealsOf(result), ['Lahori Dera: 1 Seekh Kabab, 2 Naan']);
    });

    test('Too little for a typical dish: a meal for one person', () {
      final result = ask(
        const ChatFilters(category: Category.desi, budget: 500),
      );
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
        const ChatFilters(search: 'beef burger', people: 1, budget: 800),
        places,
      );
      // Not Adda, because 850 is more than the budget
      expect(mealsOf(result), ['Grub: 1 Beef Burger']);
      final meal = (result.factsForAi(now)!['meals'] as List).single as Map;
      expect(meal['open_now'], 'no');
    });

    test('A dish without a course: no meal, but the place is shown', () {
      final result = ask(
        const ChatFilters(search: 'old karahi', people: 1, budget: 500),
      );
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
      const ChatFilters(search: 'karahi', people: 4, budget: 3200),
    ).factsForAi(now)!;
    expect((meal['meals'] as List).single, {
      'restaurant': 'Lahori Dera',
      'area': 'Fort Road',
      'main_dish': 'Chicken Karahi',
      'main_dish_price': 2300,
      'total_with_other_dishes_and_drinks': 2660,
      'per_person': 665,
      'money_left': 540,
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

  group('A dish and a budget, but no number of people: a list', () {
    List<String> listOf(ChatResult result) => [
      for (final match in result.dishes)
        '${match.restaurant.name}: '
            '${match.dishes.map((d) => '${d.name} ${d.price}').join(', ')}',
    ];
    const burger = ChatFilters(search: 'burger', budget: 1500);
    final grub = place('GRUB SHACK', [
      dish('Smokey', 1350, section: 'Beef Smash burger'),
      dish('LIL SMOKEY', 799, section: 'Beef Smash burger'),
      dish('Big one', 1600, section: 'Beef Smash burger'),
      dish('Grub box', 740, description: 'Burger, fries and a drink'),
      dish('Vanilla shake', 700, course: Course.drink),
    ]);

    test('Every matching dish within the budget, the cheapest first', () {
      final result = ask(burger, [grub, dera]);
      expect(result.type, ChatResultType.dishes);
      expect(listOf(result), ['GRUB SHACK: LIL SMOKEY 799, Smokey 1350']);
      expect(result.factsForAi(now), isNull); // the app's own text
    });

    test('With a number of people it is a meal', () {
      const filters = ChatFilters(search: 'burger', people: 1, budget: 1500);
      expect(ask(filters, [grub]).type, ChatResultType.meals);
    });

    test('Without a dish: places, and a question for how many people', () {
      // Typical dishes: Dera 800, Adda 500, Cafe 700
      final result = ask(const ChatFilters(budget: 750));
      expect(placesOf(result), ['Chai Cafe', 'Burger Adda']);
      expect(result.asksForPeople, isTrue);
      expect(result.factsForAi(now), isNull); // the app's own text

      final desi = ask(
        const ChatFilters(category: Category.desi, budget: 3000),
      );
      expect(placesOf(desi), ['Lahori Dera']);
      // "Italian" is no dish
      final italian = ask(const ChatFilters(search: 'italian', budget: 1500));
      expect(placesOf(italian), ['Chai Cafe']);
      expect(italian.asksForPeople, isTrue);

      final answer = ask(desi.filters.withPeople(4));
      expect(answer.asksForPeople, isFalse);
      expect(answer.type, ChatResultType.meals);
      expect(answer.meals.single.request.people, 4);
      expect(answer.meals.single.request.budget, 3000);
    });

    test('Closed places come last there too', () {
      final result = ask(const ChatFilters(budget: 1000), [
        place('Closed', [dish('Burger', 900)], hours: morning),
        place('Low', [dish('Burger', 300)]),
        place('High', [dish('Burger', 800)]),
      ]);
      expect(placesOf(result), ['High', 'Low', 'Closed']);
    });

    test('Reads the answer to "For how many people?"', () {
      for (final message in [
        '4',
        'four',
        '4 people',
        'for 4 people',
        'and for 4 people?',
        'We are four.',
        'hum 4 log hain',
      ]) {
        expect(peopleIn(message), 4, reason: message);
      }
      for (final message in [
        '',
        'people',
        '0',
        '2000',
        'under 40',
        'me and 3 friends',
        'karahi for 4',
        '4 or 5 people',
      ]) {
        expect(peopleIn(message), isNull, reason: message);
      }
    });

    test('A cuisine without such a dish gives no meal', () {
      final wings = place('FOUR', [dish('Wings', 500)], cuisines: ['Pizza']);
      final result = ask(
        const ChatFilters(search: 'pizza', people: 2, budget: 3000),
        [wings],
      );
      expect(result.meals, isEmpty);
    });

    test('Open first, then the cheapest, and at most three places', () {
      Restaurant shop(String name, int price, {bool isClosed = false}) => place(
        name,
        [dish('Burger', price)],
        hours: isClosed ? morning : const OpeningHours({}),
      );
      final result = ask(burger, [
        shop('Closed', 100, isClosed: true),
        shop('B', 400),
        shop('C', 500),
        shop('A', 300),
        shop('Expensive', 1501),
      ]);
      expect(listOf(result), [
        'A: Burger 300',
        'B: Burger 400',
        'C: Burger 500',
      ]);
      expect(result.totalFound, 4);
    });

    test('A dish with two portions is there once', () {
      final result = ask(burger, [
        place('A', [dish('Burger', 900), dish('Burger', 500)]),
      ]);
      expect(listOf(result), ['A: Burger 500']);
    });

    test('Nothing within the budget, or in another area', () {
      const cheap = ChatFilters(search: 'burger', budget: 700);
      final result = ask(cheap, [grub]);
      expect(result.type, ChatResultType.overBudget);
      expect(result.lowestPlan!.total, 799);

      const gulberg = ChatFilters(
        search: 'biryani',
        area: 'Johar Town',
        budget: 500,
      );
      final elsewhere = ask(gulberg);
      expect(listOf(elsewhere), ['Lahori Dera: Biryani 480']);
      expect(elsewhere.isOtherArea, isTrue);
    });
  });

  group('A restaurant that the user names', () {
    final grub = place('GRUB SHACK', [
      dish('LIL SMOKEY', 799, section: 'Beef Smash burger'),
      dish('Vanilla shake', 700, course: Course.drink),
    ], category: Category.fastFood);
    final sample = place('Burger Adda (Sample)', [
      dish('Zinger Burger', 600),
      dish('Broast', 500),
    ], area: 'Johar Town');
    final places = [sample, grub, dera];
    ChatFilters named(
      String message, [
      ChatFilters filters = const ChatFilters(),
      ChatFilters? earlier,
    ]) => addNamedPlaces(filters, message, places, earlier: earlier);

    test('Only that restaurant, and the price of the dish itself', () {
      final result = ask(
        named(
          'Burger for 1 from grub shack under 1800',
          const ChatFilters(search: 'burger', people: 1, budget: 1800),
        ),
        places,
      );
      expect(mealsOf(result), ['GRUB SHACK: 1 LIL SMOKEY, 1 Vanilla shake']);
      final meal = (result.factsForAi(now)!['meals'] as List).single as Map;
      expect(meal['main_dish_price'], 799);
      expect(meal['total_with_other_dishes_and_drinks'], 1499);
      expect(meal.containsKey('total'), isFalse);
    });

    test('Finds the name in different spellings', () {
      for (final message in [
        'GRUB SHACK',
        "what is in Grub Shack's menu",
        'grubshack burgers',
        'grub shak', // one letter is missing
        'what about grub shack?',
      ]) {
        expect(named(message).placeIds, {'GRUB SHACK'}, reason: message);
      }
      expect(named('burger adda or grub shack').placeIds, hasLength(2));
      for (final message in ['burger', 'smash burgers', 'food in gulberg']) {
        expect(named(message).placeIds, isEmpty, reason: message);
      }
    });

    test('It does not matter where the AI puts the name', () {
      for (final filters in const [
        ChatFilters(search: 'grub shack'),
        ChatFilters(area: 'Grub Shack'),
        ChatFilters(category: Category.desi),
        ChatFilters(isAboutFood: false),
      ]) {
        final result = ask(named('what about grub shack?', filters), places);
        expect(result.type, ChatResultType.places);
        expect(placesOf(result), ['GRUB SHACK']);
      }
    });

    test('The AI left out the dish: taken from the message', () {
      const fastFood = ChatFilters(category: Category.fastFood, budget: 1500);
      String dishIn(String message) => named(message, fastFood).search;
      expect(dishIn('Burger from grub shack under 1500'), 'burger');
      expect(dishIn('dinner at grub shack under 1500'), '');
      expect(dishIn('vanilla burger at grub shack'), ''); // no such dish
    });

    test('A dish word that is also in the name', () {
      const burger = ChatFilters(search: 'burger');
      expect(named('burgers from burger adda', burger).search, 'burger');
      expect(named('burger adda', burger).search, '');
    });

    test('A follow-up stays at the restaurant, a new question does not', () {
      final earlier = named('grub shack', const ChatFilters(budget: 1500));
      Set<String> after(ChatFilters filters) =>
          named('hi', filters, earlier).placeIds;
      expect(after(const ChatFilters(budget: 900, isFollowUp: true)), {
        'GRUB SHACK',
      });
      expect(after(const ChatFilters(search: 'karahi')), isEmpty);
      expect(
        after(const ChatFilters(area: 'Johar Town', isFollowUp: true)),
        isEmpty,
      );
      expect(
        after(const ChatFilters(isAboutFood: false, isFollowUp: true)),
        isEmpty,
      );
    });

    test('Named in a follow-up: that place, not the area from before', () {
      final result = ask(
        named(
          'what about grub shack?',
          const ChatFilters(
            area: 'Fort Road',
            people: 2,
            budget: 3600,
            isFollowUp: true,
          ),
          const ChatFilters(area: 'Fort Road', people: 2, budget: 3600),
        ),
        places,
      );
      expect(mealsOf(result), ['GRUB SHACK: 2 LIL SMOKEY, 2 Vanilla shake']);
      expect(result.isOtherArea, isFalse);
    });

    test('It does not have the dish: shows only that place, and says so', () {
      const filters = ChatFilters(search: 'karahi', budget: 3000);
      final result = ask(named('karahi at grub shack', filters), places);
      expect(placesOf(result), ['GRUB SHACK']);
      expect(result.isDishMissing, isTrue);
      expect(result.factsForAi(now), isNull); // the app's own text
    });

    test('Over the budget: the lowest budget at that place', () {
      final result = ask(
        named('grub shack under 500', const ChatFilters(budget: 500)),
        places,
      );
      expect(result.type, ChatResultType.overBudget);
      expect(result.lowestPlan!.total, 799);
    });
  });

  group('Repairs what the AI got wrong', () {
    final four = place(
      'FOUR',
      [
        dish('Classic New York', 549, section: 'Burgers'),
        dish('Plain Fries', 349, course: Course.side, section: 'Fries'),
      ],
      category: Category.fastFood,
      cuisines: ['Burger'],
    );
    final habibi = place(
      'Hungry Habibi',
      [
        dish('Chicken Mandi', 2150),
        dish('Arabic bread', 90, course: Course.side),
      ],
      category: Category.continental,
      cuisines: ['Arabian', 'Breakfast'],
    );
    final places = [four, habibi, dera];
    ChatFilters fix(String message, [ChatFilters ai = const ChatFilters()]) =>
        addNamedPlaces(completeFilters(ai, message, places), message, places);

    test('"Four" is a number, but FOUR is also a restaurant', () {
      const ai = ChatFilters(people: 4, budget: 3000);
      expect(fix('food for four friends under 3000', ai).placeIds, isEmpty);
      expect(fix('four friends, 3000', ai).placeIds, isEmpty);
      expect(fix('burger for four').placeIds, isEmpty);
      expect(fix('burger from four').placeIds, {'FOUR'});
      expect(fix('burger from FOUR for 4 people', ai).placeIds, {'FOUR'});
      expect(fix('does four have wings?').placeIds, {'FOUR'});
      expect(fix('FOUR').placeIds, {'FOUR'});
    });

    test('Finds a dish or cuisine that the AI forgot', () {
      expect(fix('breakfast in gulberg').search, 'breakfast');
      final fries = fix(
        'fries under 400',
        const ChatFilters(category: Category.fastFood, budget: 400),
      );
      expect(fries.search, 'fries');
      expect(fries.category, isNull);
      expect(ask(fries, places).dishes.single.restaurant.name, 'FOUR');
      expect(fix('I am hungry').isEmpty, isTrue);
      // What the AI found stays
      const karahi = ChatFilters(search: 'karahi');
      expect(fix('karahi or burgers', karahi).search, 'karahi');
    });

    test('Removes an area that nobody typed', () {
      const ai = ChatFilters(search: 'karahi', area: 'Allama Iqbal Town');
      String areaOf(String message, [ChatFilters? earlier]) =>
          completeFilters(ai, message, places, earlier: earlier).area;
      expect(areaOf('karahi for 2 under 3000'), isEmpty);
      expect(areaOf('karahi in iqbal town'), ai.area);
      expect(areaOf('karahi in iqbaal twn'), ai.area); // typing mistakes
      expect(areaOf('and for 6 people?', ai), ai.area); // a follow-up
    });

    test('"Breakfast" is not "Fast Food"', () {
      final result = ask(const ChatFilters(search: 'breakfast'), [four]);
      expect(result.type, ChatResultType.nothingFound);
    });

    test('"Desi" is a category', () {
      final filters = fix('desi food', const ChatFilters(search: 'desi'));
      expect(filters.search, isEmpty);
      expect(filters.category, Category.desi);
    });

    test('A kitchen: a real meal, not only the bread', () {
      final filters = fix(
        'arabic food for 2 under 5500',
        const ChatFilters(search: 'arabic food', people: 2, budget: 5500),
      );
      expect(mealsOf(ask(filters, places)), [
        'Hungry Habibi: 2 Chicken Mandi, 2 Arabic bread',
      ]);
    });

    test('Deals: only places with an active one', () {
      final filters = fix(
        'any deals on karahi?',
        const ChatFilters(search: 'karahi'),
      );
      expect(ask(filters, places).type, ChatResultType.noDeals);

      final withDeal = Restaurant(
        id: 'java',
        name: 'Java',
        category: Category.desi,
        area: 'Gulberg',
        menus: [
          Menu(id: 'm', name: 'Main menu', items: [dish('Karahi', 1500)]),
        ],
        deals: [
          Deal(
            id: 'd',
            title: 'Free Karahi',
            startsOn: DateTime(2026, 12, 1),
            endsOn: DateTime(2027, 1, 31),
          ),
        ],
      );
      final result = ask(filters, [...places, withDeal]);
      expect(placesOf(result), ['Java']);
      final facts = result.factsForAi(now)!['restaurants'] as List;
      expect((facts.single as Map)['active_deals'], ['Free Karahi']);
      // The AI said that this is not about food
      final any = fix('any deals?', const ChatFilters(isAboutFood: false));
      expect(placesOf(ask(any, [withDeal])), ['Java']);
    });
  });
}
