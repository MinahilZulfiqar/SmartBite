import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/data/models/menu.dart';
import 'package:smartbite/data/models/restaurant.dart';
import 'package:smartbite/features/restaurant/menu_search.dart';
import 'package:smartbite/features/restaurant/widgets/dish_photo.dart';

import 'fakes.dart';

MenuItem dish(
  String name,
  int price, {
  String? section,
  Portion portion = Portion.full,
  String? description,
  bool isAvailable = true,
  String? imageUrl,
}) => MenuItem(
  id: '$name $portion',
  name: name,
  section: section,
  portion: portion,
  price: price,
  description: description,
  isAvailable: isAvailable,
  imageUrl: imageUrl,
);

final dera = Restaurant(
  id: 'dera',
  name: 'Lahori Dera',
  category: Category.desi,
  area: 'Fort Road',
  menus: [
    Menu(
      id: 'm',
      name: 'Main menu',
      items: [
        // Full comes first here, to check that the page puts half first
        dish('Chicken Karahi', 2350, section: 'Karahi'),
        dish(
          'Chicken Karahi',
          1250,
          section: 'Karahi',
          portion: Portion.half,
          description: 'Cooked with tomatoes and green chillies',
        ),
        dish('Malai Boti', 950, section: 'BBQ'),
        dish('Sold Out Tikka', 550, section: 'BBQ', isAvailable: false),
        dish('Sweet Lassi', 260, section: 'Drinks'),
        dish('Plain Rice', 200),
      ],
    ),
  ],
);

const noMenu = Restaurant(
  id: 'dera',
  name: 'Lahori Dera',
  category: Category.desi,
  area: 'Fort Road',
);

/// Opens the menu the way a user does, from Explore and the restaurant page.
Future<void> openMenu(
  WidgetTester tester, {
  Size size = const Size(400, 1800),
}) async {
  await openRestaurant(tester, dera, size);
  await tester.tap(find.text('View full menu'));
  await tester.pumpAndSettle();
}

Future<void> openRestaurant(
  WidgetTester tester,
  Restaurant restaurant,
  Size size,
) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    testApp(restaurants: FakeRestaurantRepository(() async => [restaurant])),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Explore'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text(restaurant.name));
  await tester.pumpAndSettle();
  await tester.tap(find.text(restaurant.name));
  await tester.pumpAndSettle();
}

/// Two dishes with a photo and one without. Only one portion of the karahi has
/// the photo.
Restaurant withPhotos({String base = 'https://example.com'}) => Restaurant(
  id: 'dera',
  name: 'Lahori Dera',
  category: Category.desi,
  area: 'Fort Road',
  menus: [
    Menu(
      id: 'm',
      name: 'Main menu',
      items: [
        dish(
          'Grub Box',
          740,
          section: 'Combos',
          description: 'Burger, fries, onion rings and a drink',
          imageUrl: '$base/wide.png',
        ),
        dish('Karahi', 1250, section: 'Karahi', portion: Portion.half),
        dish('Karahi', 2350, section: 'Karahi', imageUrl: '$base/tall.png'),
        dish('Plain Rice', 200, section: 'Rice'),
      ],
    ),
  ],
);

Finder tab(String name) => find.widgetWithText(ChoiceChip, name);

void main() {
  test('Dishes are grouped by section, with half before full', () {
    final sections = menuSections(dera);
    // A dish without a section goes under the name of its menu
    expect(sections.keys, ['Karahi', 'BBQ', 'Drinks', 'Main menu']);
    expect(sections['BBQ']!.keys, ['Malai Boti']); // not the sold out one
    expect(sections['Karahi']!['Chicken Karahi']!.map((d) => d.price), [
      1250,
      2350,
    ]);
  });

  test('Drink sizes are read from the database and shown small to large', () {
    final cafe = Restaurant(
      id: 'cafe',
      name: 'Cafe',
      category: Category.coffeeShop,
      area: 'Gulberg',
      menus: [
        Menu(
          id: 'm',
          name: 'Coffee',
          items: [
            for (final code in ['large', 'small', 'medium'])
              dish('Latte', 500, portion: Portion.fromCode(code)),
          ],
        ),
      ],
    );
    expect(
      menuSections(cafe)['Coffee']!['Latte']!.map((d) => d.portion.label),
      ['Small', 'Medium', 'Large'],
    );
  });

  test('Search looks in name, description and section', () {
    Iterable<String> find(String query) =>
        menuSections(dera, query: query).values.expand((d) => d.keys);

    expect(find('KARAHI  chicken'), ['Chicken Karahi']);
    expect(find('chillies'), ['Chicken Karahi']);
    expect(find('bbq'), ['Malai Boti']);
    expect(find('pizza'), isEmpty);
  });

  testWidgets('Shows every dish with description, portions and prices', (
    tester,
  ) async {
    await openMenu(tester);
    for (final value in [
      'Lahori Dera',
      'Prices unverified',
      'Chicken Karahi', // once, although it has two portions
      'Cooked with tomatoes and green chillies',
      'Half',
      'Rs. 1,250',
      'Rs. 2,350',
      'Sweet Lassi',
    ]) {
      expect(find.text(value), findsOneWidget, reason: value);
    }
    expect(find.text('Sold Out Tikka'), findsNothing);
  });

  testWidgets('A tab shows only its own section', (tester) async {
    await openMenu(tester);
    await tester.tap(tab('BBQ'));
    await tester.pumpAndSettle();
    expect(find.text('Malai Boti'), findsOneWidget);
    expect(find.text('Chicken Karahi'), findsNothing);

    await tester.tap(tab('All'));
    await tester.pumpAndSettle();
    expect(find.text('Chicken Karahi'), findsOneWidget);
  });

  testWidgets('Search looks in the whole menu, also from another tab', (
    tester,
  ) async {
    await openMenu(tester);
    await tester.tap(tab('BBQ'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'lassi');
    await tester.pumpAndSettle();
    expect(find.text('Sweet Lassi'), findsOneWidget);
    expect(find.text('Malai Boti'), findsNothing);

    await tester.enterText(find.byType(TextField), 'pizza');
    await tester.pumpAndSettle();
    expect(find.text('No dish found'), findsOneWidget);

    await tester.tap(find.text('Show whole menu'));
    await tester.pumpAndSettle();
    expect(find.text('Malai Boti'), findsOneWidget);
  });

  testWidgets('No menu button for a restaurant without dishes', (tester) async {
    await openRestaurant(tester, noMenu, const Size(400, 1800));
    expect(find.text('View full menu'), findsNothing);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('Menu fits on a small phone with text at $scale', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openMenu(tester, size: const Size(320, 568));
      // Scroll to the end. The test fails by itself if anything overflows.
      await tester.scrollUntilVisible(
        find.text('Plain Rice'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      // The tabs stay on screen
      expect(tab('All').hitTestable(), findsOneWidget);
    });
  }

  testWidgets('Only dishes with a photo show one, and a tap opens it', (
    tester,
  ) async {
    await openRestaurant(tester, withPhotos(), const Size(400, 1800));
    expect(find.byType(DishPhoto), findsOneWidget); // the first of each section
    await tester.tap(find.byType(DishPhoto));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    // Tests have no internet, so this is also the offline message
    expect(find.textContaining('Could not load the photo'), findsOneWidget);
    await tester.tap(find.byTooltip('Close photo'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);

    await tester.tap(find.text('View full menu'));
    await tester.pumpAndSettle();
    expect(find.byType(DishPhoto), findsNWidgets(2));
    expect(find.bySemanticsLabel('Photo of Karahi'), findsOneWidget);
    expect(find.bySemanticsLabel('Photo of Plain Rice'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Photo of Karahi'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute(); // the phone's back button
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(find.text('Plain Rice'), findsOneWidget); // still on the menu
  });

  testWidgets('Photos fit on a small phone with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    // Overflowing text would fail the test by itself
    await openRestaurant(tester, withPhotos(), const Size(320, 4000));
    await tester.tap(find.byType(DishPhoto));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View full menu'));
    await tester.pumpAndSettle();
    expect(find.byType(DishPhoto), findsNWidgets(2));
  });
}
