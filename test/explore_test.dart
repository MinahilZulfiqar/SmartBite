import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/data/models/menu.dart';
import 'package:smartbite/data/models/opening_hours.dart';
import 'package:smartbite/data/models/restaurant.dart';

import 'fakes.dart';

// The same opening and closing time means open day and night
final alwaysOpen = OpeningHours.fromJson({
  for (final day in ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'])
    day: {'open': '00:00', 'close': '00:00'},
});

Restaurant place(
  String name, {
  required int price,
  required String area,
  required String cuisine,
  Category category = Category.desi,
  bool closed = false,
}) => Restaurant(
  id: name,
  name: name,
  category: category,
  area: area,
  cuisines: [cuisine],
  openingHours: alwaysOpen,
  availability: closed ? Availability.temporarilyClosed : Availability.open,
  menus: [
    Menu(
      id: 'm',
      name: 'Main menu',
      items: [
        MenuItem(id: '1', name: 'Dish', portion: Portion.full, price: price),
      ],
    ),
  ],
);

final places = [
  place('Dera', price: 950, area: 'Fort Road', cuisine: 'BBQ'),
  place('Olive', price: 1490, area: 'Gulberg', cuisine: 'Italian'),
  place(
    'Bean',
    price: 450,
    area: 'Gulberg',
    cuisine: 'Coffee',
    category: Category.coffeeShop,
    closed: true,
  ),
];

Future<void> openExplore(WidgetTester tester, {Size? size}) async {
  tester.view.physicalSize = size ?? const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    testApp(restaurants: FakeRestaurantRepository(() async => places)),
  );
  await tester.pumpAndSettle();
  await tapOn(tester, find.text('Explore'));
}

Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void expectPlaces(Set<String> shown) {
  for (final place in places) {
    expect(
      find.text(place.name),
      shown.contains(place.name) ? findsOneWidget : findsNothing,
      reason: place.name,
    );
  }
}

void main() {
  testWidgets('Cards show the details, and the count is right', (tester) async {
    await openExplore(tester);
    expect(find.text('3 restaurants in Lahore'), findsOneWidget);
    expect(find.text('Typical dish Rs. 1,490'), findsOneWidget);
    expect(find.text('Closed now'), findsOneWidget);

    await tapOn(tester, find.widgetWithText(FilterChip, 'Coffee Shops'));
    expect(find.text('1 restaurant in Lahore'), findsOneWidget);
    // Tapping it again turns it off
    await tapOn(tester, find.widgetWithText(FilterChip, 'Coffee Shops'));
    expectPlaces({'Dera', 'Olive', 'Bean'});
  });

  testWidgets('Open now hides closed places', (tester) async {
    await openExplore(tester);
    await tapOn(tester, find.widgetWithText(FilterChip, 'Open now'));
    expectPlaces({'Dera', 'Olive'});
  });

  testWidgets('The filter sheet filters by price, cuisine and area', (
    tester,
  ) async {
    await openExplore(tester);
    await tapOn(tester, find.byTooltip('Filters'));
    await tapOn(tester, find.widgetWithText(FilterChip, 'Gulberg'));
    expect(find.text('Show results (2)'), findsOneWidget);
    await tapOn(tester, find.text('Rs. 1,000+'));
    await tapOn(tester, find.text('Show results (1)'));
    expectPlaces({'Olive'});
    expect(find.widgetWithText(Badge, '2'), findsOneWidget);

    // "All" turns the sheet filters off too
    await tapOn(tester, find.widgetWithText(FilterChip, 'All'));
    expectPlaces({'Dera', 'Olive', 'Bean'});

    await tapOn(tester, find.byTooltip('Filters'));
    await tapOn(tester, find.widgetWithText(FilterChip, 'BBQ'));
    await tapOn(tester, find.widgetWithText(FilterChip, 'Coffee'));
    await tapOn(tester, find.text('Show results (2)'));
    expectPlaces({'Dera', 'Bean'});
  });

  testWidgets('Closing the sheet changes nothing, and Clear all works', (
    tester,
  ) async {
    await openExplore(tester);
    await tapOn(tester, find.byTooltip('Filters'));
    await tapOn(tester, find.text('Under Rs. 500'));
    await tapOn(tester, find.byTooltip('Close filters'));
    expectPlaces({'Dera', 'Olive', 'Bean'});

    await tapOn(tester, find.byTooltip('Filters'));
    await tapOn(tester, find.text('Under Rs. 500'));
    await tapOn(tester, find.text('Clear all'));
    expect(find.text('Show results (3)'), findsOneWidget);
  });

  testWidgets('Nothing found can be cleared, also the search text', (
    tester,
  ) async {
    await openExplore(tester);
    await tester.enterText(find.byType(TextField), 'sushi');
    await tester.pumpAndSettle();
    expect(find.text('Nothing found'), findsOneWidget);
    await tapOn(tester, find.text('Clear search and filters'));
    expectPlaces({'Dera', 'Olive', 'Bean'});
    expect(find.text('sushi'), findsNothing);

    await tester.enterText(find.byType(TextField), 'dera');
    await tester.pumpAndSettle();
    expectPlaces({'Dera'});
    await tapOn(tester, find.byTooltip('Clear search'));
    expectPlaces({'Dera', 'Olive', 'Bean'});
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('Fits on a small phone with text at $scale', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      // The test fails by itself if anything overflows
      await openExplore(tester, size: const Size(320, 568));
      await tapOn(tester, find.byTooltip('Filters'));
      await tapOn(tester, find.widgetWithText(FilterChip, 'Gulberg'));
      await tapOn(tester, find.textContaining('Show results'));
      expect(find.text('2 restaurants in Lahore'), findsOneWidget);
    });
  }
}
