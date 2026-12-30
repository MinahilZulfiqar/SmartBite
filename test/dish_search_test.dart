import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/data/models/dish_search.dart';
import 'package:smartbite/data/models/menu.dart';
import 'package:smartbite/data/models/restaurant.dart';
import 'package:smartbite/features/explore/widgets/dish_card.dart';

import 'fakes.dart';

MenuItem dish(
  String name,
  int price, {
  Portion portion = Portion.full,
  int serves = 1,
  String? description,
  bool isAvailable = true,
  bool isChecked = true,
}) => MenuItem(
  id: '$name $portion',
  name: name,
  price: price,
  portion: portion,
  serves: serves,
  description: description,
  isAvailable: isAvailable,
  priceVerifiedAt: isChecked
      ? DateTime.now().subtract(const Duration(days: 2))
      : null,
);

Restaurant place(
  String name,
  String area,
  List<MenuItem> dishes, {
  Category category = Category.desi,
}) => Restaurant(
  id: name,
  name: name,
  category: category,
  area: area,
  menus: [Menu(id: name, name: 'Main menu', items: dishes)],
);

final places = [
  place('Dera', 'Fort Road', [
    dish('Chicken Karahi', 2600, serves: 4),
    dish('Chicken Karahi', 1450, portion: Portion.half, serves: 2),
    dish('Mutton Karahi', 100, isAvailable: false),
    dish('Broast', 700, description: 'With fries'),
  ]),
  place('Adda', 'Gulberg', [
    dish('Beef Karahi', 1900, isChecked: false),
    dish('Fries', 300),
  ], category: Category.fastFood),
];

List<String> search(String query) => [
  for (final (:dish, :restaurant) in searchDishes(places, query))
    '${dish.name} ${dish.price} ${restaurant.name}',
];

Future<void> openDishes(
  WidgetTester tester, {
  String query = '',
  Size size = const Size(400, 1100),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    testApp(restaurants: FakeRestaurantRepository(() async => places)),
  );
  await tester.pumpAndSettle();
  await tapOn(tester, find.text('Explore'));
  await tapOn(tester, find.text('Dishes'));
  if (query.isEmpty) return;
  await tester.enterText(find.byType(TextField), query);
  await tester.pumpAndSettle();
}

Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  test('Finds a dish in every restaurant, the cheapest first', () {
    expect(search('karahi'), [
      'Chicken Karahi 1450 Dera',
      'Beef Karahi 1900 Adda',
      'Chicken Karahi 2600 Dera',
    ]);
  });

  test('A name wins from a description of another restaurant', () {
    expect(search('fries'), ['Fries 300 Adda']);
  });

  test('Understands a place, a typing mistake, and nothing', () {
    expect(search('karahi gulberg'), ['Beef Karahi 1900 Adda']);
    expect(search('karahi dera'), hasLength(2));
    expect(search('karahii'), hasLength(3));
    expect(search('sushi'), isEmpty);
    expect(search('gulberg'), isEmpty); // a place is no dish
    expect(search(' '), isEmpty);
  });

  testWidgets('A card shows the portion, the place and the price check', (
    tester,
  ) async {
    await openDishes(tester, query: 'karahi');
    expect(find.text('3 dishes, cheapest first'), findsOneWidget);
    expect(find.text('Half • serves 2'), findsOneWidget);
    expect(find.text('Full • serves 4'), findsOneWidget);
    expect(find.text('Dera • Fort Road'), findsNWidgets(2));
    expect(find.text('Price checked 2 days ago'), findsNWidgets(2));
    expect(find.text('Unverified'), findsOneWidget);

    await tapOn(tester, find.text('Beef Karahi'));
    expect(find.text('View full menu'), findsOneWidget); // the restaurant page
  });

  testWidgets('The filters work, and can be removed', (tester) async {
    await openDishes(tester, query: 'karahi');
    await tapOn(tester, find.widgetWithText(FilterChip, 'Fast Food'));
    expect(find.byType(DishCard), findsOneWidget);
    expect(find.text('Beef Karahi'), findsOneWidget);
    await tapOn(tester, find.widgetWithText(FilterChip, 'Coffee Shops'));
    expect(find.text('Hidden by your filters'), findsOneWidget);
    await tapOn(tester, find.text('Remove filters'));
    expect(find.byType(DishCard), findsNWidgets(3));
  });

  testWidgets('With deals is only for restaurants', (tester) async {
    final deals = find.widgetWithText(FilterChip, 'With deals');
    await openDishes(tester, query: 'karahi');
    expect(deals, findsNothing);

    // Nobody has a deal, so the Restaurants tab is empty with this filter
    await tapOn(tester, find.text('Restaurants'));
    await tapOn(tester, deals);
    expect(find.text('Hidden by your filters'), findsOneWidget);

    // The dishes ignore it, and "All" shows that no filter is active
    await tapOn(tester, find.text('Dishes'));
    expect(find.byType(DishCard), findsNWidgets(3));
    final all = find.widgetWithText(FilterChip, 'All');
    expect(tester.widget<FilterChip>(all).selected, isTrue);

    await tapOn(tester, find.text('Restaurants')); // still on over there
    expect(tester.widget<FilterChip>(deals).selected, isTrue);
  });

  testWidgets('Asks for a dish, and helps when there is none', (tester) async {
    await openDishes(tester);
    expect(find.text('Which dish do you want?'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'gulberg');
    await tester.pumpAndSettle();
    expect(find.text('No dish found'), findsOneWidget);
    await tapOn(tester, find.text('Search restaurants'));
    expect(find.text('1 restaurant in Lahore'), findsOneWidget);
  });

  testWidgets('A category on Home opens the restaurants again', (tester) async {
    await openDishes(tester);
    await tapOn(tester, find.text('Home'));
    await tapOn(tester, find.text('Desi').first);
    expect(find.text('1 restaurant in Lahore'), findsOneWidget);
  });

  testWidgets('Fits on a small phone with large text', (tester) async {
    await openDishes(
      tester,
      query: 'karahi',
      size: const Size(320, 700),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
  });
}
