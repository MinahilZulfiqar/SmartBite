import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/data/models/budget_plan.dart';
import 'package:smartbite/data/models/menu.dart';
import 'package:smartbite/data/models/opening_hours.dart';
import 'package:smartbite/data/models/restaurant.dart';
import 'package:smartbite/features/restaurant/restaurant_screen.dart';

import 'fakes.dart';

final now = DateTime.now();

MenuItem dish(
  String name,
  int price, {
  Course? course = Course.main,
  int serves = 1,
  bool isAvailable = true,
  bool isVerified = true,
}) => MenuItem(
  id: name,
  name: name,
  portion: Portion.full,
  price: price,
  course: course,
  serves: serves,
  isAvailable: isAvailable,
  priceVerifiedAt: isVerified ? now : null,
);

Restaurant place(
  String name,
  List<MenuItem> items, {
  Category category = Category.desi,
  String area = 'Gulberg',
  Availability availability = Availability.open,
  OpeningHours hours = const OpeningHours({}),
}) => Restaurant(
  id: name,
  name: name,
  category: category,
  area: area,
  availability: availability,
  openingHours: hours,
  menus: [Menu(id: 'm', name: 'Main menu', items: items)],
);

final dera = place('Lahori Dera', [
  dish('Karahi', 1500, serves: 4),
  dish('Biryani', 480),
  dish('Naan', 90, course: Course.side, isVerified: false),
  dish('Lassi', 260, course: Course.drink),
  dish('Kheer', 100, course: Course.dessert),
]);
final cafe = place(
  'Chai Cafe',
  [dish('Sandwich', 700)],
  category: Category.coffeeShop,
  area: 'DHA',
);

BudgetResult suggest(
  List<Restaurant> places,
  int budget,
  int people, {
  Category? category,
  String? area,
  DateTime? at,
}) => suggestMeals(
  places,
  BudgetRequest(budget: budget, people: people, category: category, area: area),
  at ?? now,
);

/// "2 Karahi, 5 Naan"
String linesOf(BudgetPlan plan) =>
    plan.lines.map((l) => '${l.quantity} ${l.item.name}').join(', ');

Future<void> openBudget(
  WidgetTester tester,
  List<Restaurant> places, {
  Size size = const Size(400, 2400),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    testApp(restaurants: FakeRestaurantRepository(() async => places)),
  );
  await tester.pumpAndSettle();
  // On a small phone with large text the card is further down
  await tester.scrollUntilVisible(
    find.text('Eat within your budget'),
    100,
    scrollable: find.byType(Scrollable).first,
  );
  await tap(tester, 'Eat within your budget');
}

Future<void> tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

Future<void> search(WidgetTester tester, String budget) async {
  await tester.enterText(find.byType(TextFormField).first, budget);
  // The field scrolls to its cursor first
  await tester.pumpAndSettle();
  await tap(tester, 'Show meals');
}

void main() {
  group('Rules', () {
    test('Mains for everyone, then sides, then drinks', () {
      // 5 people: a karahi for 4, and a biryani for the last one
      final plan = suggest([dera], 4700, 5).plans.single;
      expect(linesOf(plan), '1 Karahi, 1 Biryani, 5 Naan, 5 Lassi');
      expect(plan.total, 1500 + 480 + 450 + 1300);
      expect(plan.moneyLeft, 4700 - 3730);
      expect(plan.perPerson, 746);
    });

    group('Close to the budget', () {
      final grill = place('Grill', [
        dish('Wings', 400),
        dish('Burger', 800),
        dish('Steak', 1800),
        dish('Large pizza', 1500, serves: 4),
        dish('Fries', 200, course: Course.side),
        dish('Cola', 100, course: Course.drink),
      ]);
      String at(int budget, int people) =>
          linesOf(suggest([grill], budget, people).plans.single);

      test('A better dish when the budget is higher', () {
        expect(at(900, 1), '1 Wings, 1 Fries, 1 Cola');
        expect(at(1400, 1), '1 Burger, 1 Fries, 1 Cola');
        // Not the pizza, because it is for 4 people
        expect(at(2400, 1), '1 Burger, 1 Fries, 1 Cola');
        expect(at(2700, 1), '1 Steak, 1 Fries, 1 Cola');
      });

      test('Aims for 80%, to leave money for tax and delivery', () {
        // Steak, fries and cola are 2,100, and that is 80% of 2,625
        expect(at(2624, 1), '1 Burger, 1 Fries, 1 Cola');
        expect(at(2625, 1), '1 Steak, 1 Fries, 1 Cola');
      });

      test('One full karahi, not two halves that cost more', () {
        final java = place('Java', [
          dish('Karahi (Half)', 1195, serves: 2),
          dish('Karahi (Full)', 2290, serves: 4),
          dish('Naan', 30, course: Course.side),
        ]);
        // 2,410 is over the 80%, but within 85%, so the naan stays
        expect(
          linesOf(suggest([java], 3000, 4).plans.single),
          '1 Karahi (Full), 4 Naan',
        );
      });

      test('Meals without money for tax come last', () {
        final places = [
          place('Tight', [dish('Burger', 900)]),
          place('Low', [dish('Burger', 300)]),
          place('Near', [dish('Burger', 800)]),
        ];
        expect(
          [for (final p in suggest(places, 1000, 1).plans) p.restaurant.name],
          ['Near', 'Low', 'Tight'],
        );
      });

      test('A better dish must leave money for sides and drinks', () {
        // Four burgers are 3,200, so there is no money for four fries
        expect(at(3600, 4), '4 Wings, 4 Fries, 4 Cola');
      });

      test('For 3 people: a dish for 4 when it is the cheapest', () {
        final pizzeria = place('Pizzeria', [dish('Pizza', 900, serves: 4)]);
        expect(linesOf(suggest([pizzeria], 1000, 3).plans.single), '1 Pizza');
      });
    });

    test('Extras only when there is enough for everyone', () {
      String at(int budget) => linesOf(suggest([dera], budget, 2).plans.single);
      expect(at(960), '2 Biryani'); // exactly the budget
      // With two naans it is 1,140, and that is 85% of 1,342
      expect(at(1341), '2 Biryani');
      expect(at(1342), '2 Biryani, 2 Naan');
      // With two lassis it is 1,660, and that is 85% of 1,953
      expect(at(1952), '2 Biryani, 2 Naan');
      expect(at(1953), '2 Biryani, 2 Naan, 2 Lassi');
    });

    test('Drinks are added when only the sides cost too much', () {
      final grill = place('Grill', [
        dish('Steak', 1000),
        dish('Prawns', 900, course: Course.side),
        dish('Tea', 100, course: Course.drink),
      ]);
      expect(linesOf(suggest([grill], 1300, 1).plans.single), '1 Steak, 1 Tea');
    });

    test('Skips dishes that are sold out or have no course', () {
      final shop = place('Shop', [
        dish('Sold out', 10, isAvailable: false),
        dish('No course', 20, course: null),
        dish('Burger', 500),
      ]);
      expect(linesOf(suggest([shop], 600, 1).plans.single), '1 Burger');
      // Without any main dish there is no meal
      final drinks = place('Bar', [dish('Tea', 50, course: Course.drink)]);
      expect(suggest([drinks], 600, 1).plans, isEmpty);
      expect(suggest([drinks], 600, 1).lowestPlan, isNull);
    });

    test('Open first, then closed for the night, never closed for longer', () {
      final evening = OpeningHours({
        for (var day = 1; day <= 7; day++) day: (open: 1080, close: 1380),
      });
      final places = [
        place(
          'Temporarily',
          [dish('Burger', 100)],
          hours: evening,
          availability: Availability.temporarilyClosed,
        ),
        place('Permanently', [
          dish('Burger', 100),
        ], availability: Availability.permanentlyClosed),
        place('Evening', [dish('Burger', 300)], hours: evening),
        place('Unknown', [dish('Burger', 500)]),
      ];
      List<String> namesAt(int hour, {int budget = 500}) => [
        for (final plan in suggest(
          places,
          budget,
          1,
          at: DateTime(2026, 12, 30, hour),
        ).plans)
          plan.restaurant.name,
      ];
      expect(namesAt(12), ['Unknown', 'Evening']); // open first
      // Both open: the one closest to the budget first
      expect(namesAt(20, budget: 1000), ['Unknown', 'Evening']);
      // The budget also counts for closed places
      expect(namesAt(12, budget: 299), isEmpty);
      expect(suggest(places, 1, 1).lowestPlan!.restaurant.name, 'Evening');
    });

    test('Category and area, closest to the budget first', () {
      List<String> names(BudgetResult result) => [
        for (final plan in result.plans) plan.restaurant.name,
      ];
      final places = [cafe, dera];
      expect(names(suggest(places, 900, 1)), ['Chai Cafe', 'Lahori Dera']);
      expect(names(suggest(places, 700, 1, area: 'DHA')), ['Chai Cafe']);
      expect(names(suggest(places, 700, 1, category: Category.desi)), [
        'Lahori Dera',
      ]);
      expect(
        names(suggest(places, 700, 1, category: Category.desi, area: 'DHA')),
        isEmpty,
      );
    });

    test('Only drinks: suggested for Coffee Shops, never for dinner', () {
      final bar = place('Coffee Bar', [
        dish('Espresso', 400, course: Course.drink),
        dish('Latte', 750, course: Course.drink),
        dish('Mocha', 1100, course: Course.drink),
        dish('Brownie', 300, course: Course.dessert),
      ], category: Category.coffeeShop);

      expect(suggest([bar], 2000, 2).plans, isEmpty);
      // 2 x Latte is the closest to 80% of 2,000
      final result = suggest([bar], 2000, 2, category: Category.coffeeShop);
      expect(result.plans.single.total, 1500);
      expect(result.plans.single.lines.single.item.name, 'Latte');

      // The same when the chatbot asks for the dish
      final latte = suggestMeals(
        [bar],
        const BudgetRequest(budget: 2500, people: 2, dish: 'latte'),
        now,
      );
      expect(latte.plans.single.total, 1500);

      // Too little money for 2 people
      final low = suggest([bar], 500, 2, category: Category.coffeeShop);
      expect(low.plans, isEmpty);
      expect(low.lowestPlan!.total, 800);
    });

    test('Nothing fits: gives the lowest budget, and that budget works', () {
      final result = suggest([cafe, dera], 900, 2);
      expect(result.plans, isEmpty);
      expect(result.lowestPlan!.total, 960);
      expect(suggest([cafe, dera], 960, 2).plans, hasLength(1));
      expect(suggest([cafe, dera], 959, 2).plans, isEmpty);
    });

    test('One person, a big group and very small budgets', () {
      // A karahi for 4 costs more than one biryani
      expect(linesOf(suggest([dera], 480, 1).plans.single), '1 Biryani');
      final group = suggest([dera], 45600, 50).plans.single;
      expect(linesOf(group), '12 Karahi, 2 Biryani, 50 Naan, 50 Lassi');
      expect(group.total, 36460);
      for (final tooSmall in [1, 479]) {
        final result = suggest([dera], tooSmall, 1);
        expect(result.plans, isEmpty);
        expect(result.lowestPlan!.total, 480);
      }
    });

    test('Cost per person is rounded up', () {
      final shop = place('Shop', [dish('Platter', 1000, serves: 3)]);
      expect(suggest([shop], 1000, 3).plans.single.perPerson, 334);
    });

    test('Random menus: never over budget, enough food, really cheapest', () {
      final random = Random(1); // the same numbers every time
      for (var round = 0; round < 500; round++) {
        final mains = [
          for (var i = 0; i < 3; i++)
            dish(
              'Main $i',
              100 + random.nextInt(2000),
              serves: 1 + random.nextInt(4),
            ),
        ];
        final shop = place('Shop', [
          ...mains,
          dish('Side', 50 + random.nextInt(300), course: Course.side),
          dish('Drink', 50 + random.nextInt(300), course: Course.drink),
        ]);
        final people = 1 + random.nextInt(8);
        final budget = 100 + random.nextInt(8000);

        // The slow and simple way: try every number of each main dish
        var cheapest = 1 << 30;
        for (var a = 0; a <= people; a++) {
          for (var b = 0; b <= people; b++) {
            for (var c = 0; c <= people; c++) {
              final counts = [a, b, c];
              var fed = 0, cost = 0;
              for (final (i, main) in mains.indexed) {
                fed += main.serves * counts[i];
                cost += main.price * counts[i];
              }
              if (fed >= people) cheapest = min(cheapest, cost);
            }
          }
        }

        final result = suggest([shop], budget, people);
        expect(result.lowestPlan!.total, cheapest);
        expect(result.plans.isEmpty, budget < cheapest);
        for (final plan in result.plans) {
          expect(plan.total, lessThanOrEqualTo(budget));
          expect(plan.moneyLeft, greaterThanOrEqualTo(0));
          final fed = plan.lines
              .where((line) => line.item.course == Course.main)
              .fold(0, (sum, line) => sum + line.item.serves * line.quantity);
          expect(fed, greaterThanOrEqualTo(people));
        }
      }
    });
  });

  group('Page', () {
    testWidgets('Shows the meal, the amounts and unverified prices', (
      tester,
    ) async {
      await openBudget(tester, [dera, cafe]);
      await search(tester, '1,350');
      expect(find.text('Meals for 2 people within Rs. 1,350'), findsOneWidget);
      expect(find.text('2 × Biryani'), findsOneWidget);
      expect(find.text('Full • Rs. 480 each'), findsOneWidget);
      expect(find.text('Rs. 1,140'), findsOneWidget); // total
      expect(find.text('Rs. 570'), findsOneWidget); // per person
      expect(find.text('Rs. 210'), findsOneWidget); // money left
      expect(find.text('Unverified'), findsOneWidget); // only the naan
      expect(find.textContaining('real total can be'), findsOneWidget);
      expect(find.text('Chai Cafe'), findsNothing); // 1,400 is too much

      await tap(tester, 'Lahori Dera');
      expect(find.byType(RestaurantScreen), findsOneWidget);
    });

    testWidgets('Asks for a budget first', (tester) async {
      await openBudget(tester, [dera]);
      final error = find.textContaining('Please enter a whole number');
      for (final wrong in ['', '0', '12.5', 'abc', '3k', '-500', 'Rs. 300']) {
        await search(tester, wrong);
        expect(error, findsOneWidget, reason: wrong);
        expect(find.textContaining('Meals for'), findsNothing);
      }
      // The error goes away while typing a right number
      await tester.enterText(find.byType(TextFormField).first, '3,000');
      await tester.pumpAndSettle();
      expect(error, findsNothing);
      await search(tester, '3,000');
      expect(
        find.textContaining('Meals for 2 people within Rs. 3,000'),
        findsOneWidget,
      );
    });

    testWidgets('From 1 to 50 people, not more', (tester) async {
      await openBudget(tester, [dera]);
      IconButton button(String name) => tester.widget(
        find.widgetWithIcon(IconButton, switch (name) {
          'fewer' => Icons.remove_circle_outline,
          _ => Icons.add_circle_outline,
        }),
      );
      await tester.tap(find.byTooltip('Fewer people'));
      await tester.pump();
      expect(button('fewer').onPressed, isNull);
      await search(tester, '600');
      expect(find.textContaining('Meals for 1 person within'), findsOneWidget);

      for (var people = 1; people < maxPeople; people++) {
        await tester.tap(find.byTooltip('More people'));
        await tester.pump();
      }
      expect(button('more').onPressed, isNull);
      expect(find.textContaining('Nothing fits'), findsOneWidget);
      expect(find.textContaining('for 50 people is Rs. 18,960'), findsOne);
    });

    testWidgets('Choices change the results, typing hides them', (
      tester,
    ) async {
      await openBudget(tester, [dera, cafe]);
      await search(tester, '3000');
      expect(find.text('Chai Cafe'), findsOneWidget);
      await tester.tap(find.byTooltip('More people'));
      await tester.pumpAndSettle();
      expect(find.text('3 × Sandwich'), findsOneWidget);
      await tap(tester, 'Desi');
      expect(find.text('Chai Cafe'), findsNothing);
      await tap(tester, 'All');
      await tap(tester, 'Any area');
      await tap(tester, 'DHA');
      expect(find.text('Chai Cafe'), findsOneWidget);
      expect(find.text('Lahori Dera'), findsNothing);

      await tester.enterText(find.byType(TextFormField).first, '4');
      await tester.pumpAndSettle();
      expect(find.textContaining('Meals for'), findsNothing);
    });

    testWidgets('Nothing fits: one tap uses the lowest budget', (tester) async {
      await openBudget(tester, [dera, cafe]);
      await search(tester, '500');
      expect(find.text('Nothing fits this budget'), findsOneWidget);
      expect(
        find.textContaining('for 2 people is Rs. 960, at Lahori Dera'),
        findsOneWidget,
      );
      await tap(tester, 'Use Rs. 960');
      expect(find.text('2 × Biryani'), findsOneWidget);
      expect(find.text('Rs. 0'), findsOneWidget); // money left
    });

    testWidgets('Says when the budget is more than enough', (tester) async {
      await openBudget(tester, [cafe]); // two sandwiches are 1,400
      final note = find.text(
        'Your budget is more than enough for 2 people here.',
      );
      await search(tester, '2800'); // exactly half
      expect(note, findsNothing);
      await search(tester, '15000');
      expect(note, findsOneWidget);
      expect(find.text('2 × Sandwich'), findsOneWidget); // no extra food
    });

    testWidgets('Closed for the night: shows when it opens', (tester) async {
      // Opens in two hours, also when the test runs late in the evening
      final opening = now.add(const Duration(hours: 2));
      final hours = OpeningHours({
        opening.weekday: (
          open: opening.hour * 60 + opening.minute,
          close: (opening.hour * 60 + opening.minute + 30) % 1440,
        ),
      });
      await openBudget(tester, [
        place('Night Dera', [dish('Karahi', 900)], hours: hours),
        cafe,
      ]);
      await search(tester, '5000');
      expect(find.textContaining('Closed now • opens'), findsOneWidget);
      // The cafe is not cheaper, but it is open
      expect(
        tester.getTopLeft(find.text('Chai Cafe')).dy,
        lessThan(tester.getTopLeft(find.text('Night Dera')).dy),
      );
    });

    testWidgets('Nothing matches: says so, and can search everywhere', (
      tester,
    ) async {
      await openBudget(tester, [dera, cafe]);
      await tap(tester, 'Continental');
      await search(tester, '3000');
      expect(find.text('No restaurant found'), findsOneWidget);
      await tap(tester, 'Search everywhere');
      expect(find.text('Lahori Dera'), findsOneWidget);
    });

    testWidgets('Without internet it shows a message', (tester) async {
      tester.view.physicalSize = const Size(400, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        testApp(
          restaurants: FakeRestaurantRepository(
            () async => throw Exception('offline'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tap(tester, 'Eat within your budget');
      expect(find.text('Could not load restaurants'), findsOneWidget);
      expect(find.text('Show meals'), findsNothing);
    });

    for (final scale in [1.0, 2.0]) {
      testWidgets('Fits on a small phone with text at $scale', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        // Overflowing text would fail the test by itself
        await openBudget(tester, [dera, cafe], size: const Size(320, 640));
        await search(tester, '100');
        expect(find.text('Nothing fits this budget'), findsOneWidget);
        // The form is scrolled away here, and the button must still work
        await tap(tester, 'Use Rs. 960');
        expect(find.textContaining('Meals for 2 people'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Money left'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Money left'), findsOneWidget);
      });
    }
  });
}
