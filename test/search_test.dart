import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/core/utils/search_text.dart';
import 'package:smartbite/data/models/menu.dart';
import 'package:smartbite/data/models/restaurant.dart';
import 'package:smartbite/data/models/restaurant_filter.dart';
import 'package:smartbite/features/restaurant/menu_search.dart';

import 'fakes.dart';

/// Each dish is "section | name | description".
Restaurant place(String name, Category category, List<String> dishes) =>
    Restaurant(
      id: name,
      name: name,
      category: category,
      area: 'Gulberg',
      menus: [
        Menu(
          id: 'm',
          name: 'Main menu',
          items: [
            for (final dish in dishes)
              if (dish.split(' | ') case [
                final section,
                final name,
                final about,
              ])
                MenuItem(
                  id: dish,
                  name: name,
                  section: section,
                  description: about,
                  portion: Portion.full,
                  price: 700,
                ),
          ],
        ),
      ],
    );

final shack = place('Grub Shack', Category.fastFood, [
  'Smash burger | Smokey | Beef patty with bacon',
  'Combos | Grub box 1 | Cheese burger+fries+drink',
]);
final dera = place('Lahori Dera', Category.desi, [
  'BBQ | Family Platter | Seekh kabab and tikka',
  'Rice | Chicken Biryani | Spicy rice',
]);
final bean = place('Chai and Bean', Category.coffeeShop, [
  'Coffee | Cafe Latte | Espresso with steamed milk',
  'Coffee | Iced Americano | Espresso with ice',
  'Bakery | Lotus Cheesecake | Creamy, with biscuit',
  'Tea | Karak Chai | Strong',
]);

Future<void> tapDesi(WidgetTester tester) async {
  final chip = find.widgetWithText(FilterChip, 'Desi');
  await tester.ensureVisible(chip); // the chips scroll sideways
  await tester.pumpAndSettle();
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

void main() {
  test('Explore finds the right restaurants', () {
    final expected = {
      'burger': ['Grub Shack'],
      'burg': ['Grub Shack'], // still typing
      'Burgers ': ['Grub Shack'],
      'burger gulberg': ['Grub Shack'], // a dish and a place
      'burger dera': <String>[],
      // Without a space, or with a different sign
      'grubshack': ['Grub Shack'],
      'grub-shack': ['Grub Shack'],
      'cheeseburger': ['Grub Shack'],
      'fastfood': ['Grub Shack'],
      'cheese cake': ['Chai and Bean'],
      // Words inside other words do not count
      'latte': ['Chai and Bean'], // not "platter"
      'tea': ['Chai and Bean'], // not "steamed" or "steak"
      'ice cream': <String>[], // not iced coffee with a creamy cake
      // One wrong letter, or a longer word for the same thing
      'hamburger': ['Grub Shack'],
      'burgr': ['Grub Shack'],
      'kebab': ['Lahori Dera'],
      'biriyani': ['Lahori Dera'],
      'café latte': ['Chai and Bean'],
      // Words that say nothing about the food
      'desi food': ['Lahori Dera'],
      'the burger restaurant in Gulberg': ['Grub Shack'],
      'sushi': <String>[],
      '  ': ['Grub Shack', 'Lahori Dera', 'Chai and Bean'],
    };
    expected.forEach((query, names) {
      final found = RestaurantFilter(query: query)
          .apply([shack, dera, bean], DateTime.now());
      expect([for (final r in found) r.name], names, reason: '"$query"');
    });
  });

  test('The best matches come first, with their dishes', () {
    final adda = place('Burger Adda', Category.fastFood, [
      'Burgers | Zinger | Crispy chicken',
    ]);
    final all = [bean, dera, shack, adda];
    List<String> order(String query) => [
      for (final r in RestaurantFilter(query: query).apply(all, DateTime.now()))
        r.name,
    ];
    List<String> dishes(String query, Restaurant restaurant) =>
        RestaurantFilter(query: query).matchingDishes(restaurant);

    // Adda has burger in its name. Shack has more burger dishes.
    expect(order('burger'), ['Burger Adda', 'Grub Shack']);
    expect(order('gulberg'), [for (final r in all) r.name]); // the old order
    // Dera has one chicken dish and Adda too, so the old order stays
    expect(order('chicken'), ['Lahori Dera', 'Burger Adda']);
    final twoChicken = place('Two', Category.desi, [
      'Main | Tikka | Grilled chicken',
      'Main | Chicken Handi | Creamy',
    ]);
    all.add(twoChicken);
    expect(order('chicken').first, 'Two');

    // A name with the search word is first
    expect(dishes('chicken', twoChicken), ['Chicken Handi', 'Tikka']);
    expect(dishes('burger gulberg', shack), ['Smokey', 'Grub box 1']);
    expect(dishes('kebab', dera), ['Family Platter']); // one wrong letter
    expect(dishes('gulberg', shack), isEmpty);
    expect(dishes('', shack), isEmpty);
  });

  testWidgets('The card shows at most two matching dishes', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.physicalSize = const Size(320, 1600); // small, large text
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final grill = place('Grill', Category.desi, [
      for (final name in ['Tikka', 'Handi', 'Karahi', 'Boti'])
        'Chicken | $name | Fresh',
    ]);
    await tester.pumpWidget(
      testApp(restaurants: FakeRestaurantRepository(() async => [grill])),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Tikka'), findsNothing); // no search yet
    await tester.enterText(find.byType(TextField), 'chicken');
    await tester.pumpAndSettle();
    expect(find.text('Tikka, Handi +2 more'), findsOneWidget);
  });

  test('Exact words come before words with a wrong letter', () {
    expect(matchesSearch('fries', 'fried fish'), false);
    expect(matchesSearch('fries', 'fried fish', allowSimilar: true), false);
    expect(matchesSearch('kebab', 'seekh kabab'), false);
    expect(matchesSearch('kebab', 'seekh kabab', allowSimilar: true), true);
  });

  test('The menu search uses the same rules', () {
    List<String> dishes(String query) => [
      for (final section in menuSections(bean, query: query).values)
        ...section.keys,
    ];
    expect(dishes('latte'), ['Cafe Latte']);
    expect(dishes('expresso'), ['Cafe Latte', 'Iced Americano']);
    expect(dishes('sushi'), isEmpty);
  });

  testWidgets('Filters never hide a search without a message', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      testApp(
        restaurants: FakeRestaurantRepository(() async => [shack, dera, bean]),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    await tapDesi(tester);
    await tester.enterText(find.byType(TextField), 'burger');
    await tester.pumpAndSettle();
    expect(find.text('Hidden by your filters'), findsOneWidget);
    await tester.tap(find.text('Remove filters'));
    await tester.pumpAndSettle();
    expect(find.text('Grub Shack'), findsOneWidget);
    expect(find.text('burger'), findsOneWidget); // the search text stays

    // From Home, a search starts without the old filters
    await tapDesi(tester);
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search restaurants, cuisines, dishes...'));
    await tester.pumpAndSettle();
    expect(find.text('3 restaurants in Lahore'), findsOneWidget);
  });
}
