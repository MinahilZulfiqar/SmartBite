import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/core/widgets/restaurant_card.dart';
import 'package:smartbite/data/models/map_point.dart';
import 'package:smartbite/data/models/restaurant.dart';
import 'package:smartbite/core/widgets/saved_photo.dart';
import 'package:smartbite/features/map/widgets/restaurant_pin.dart';

import 'fakes.dart';

Restaurant place(
  String name, {
  MapPoint? location,
  Category category = Category.desi,
  String? photo,
}) => Restaurant(
  id: name,
  name: name,
  category: category,
  area: 'Gulberg',
  location: location,
  coverImageUrl: photo,
);

final places = [
  place('Dera', location: const MapPoint(31.589, 74.31)),
  place(
    'Bean',
    location: const MapPoint(31.462, 74.409),
    category: Category.coffeeShop,
  ),
  place('Hidden Cafe', category: Category.coffeeShop), // no location
];

/// Opens Explore. The links that the app opens are added to [opened].
Future<void> openExplore(
  WidgetTester tester, {
  List<Restaurant>? restaurants,
  bool Function()? hasInternet,
  List<String>? opened,
  bool linkWorks = true,
  Size size = const Size(400, 900),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    testApp(
      restaurants: FakeRestaurantRepository(() async => restaurants ?? places),
      checkInternet: hasInternet,
      openLink: (link) async {
        opened?.add('$link');
        return linkWorks;
      },
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Explore'));
  await tester.pumpAndSettle();
}

Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder pin(String name) => find.bySemanticsLabel(name);

void main() {
  testWidgets('A pin shows the card, and the card opens the restaurant', (
    tester,
  ) async {
    final opened = <String>[];
    await openExplore(tester, opened: opened);
    await tapOn(tester, find.text('Map'));
    expect(
      find.text('2 restaurants on the map. 1 has no location yet.'),
      findsOneWidget,
    );
    expect(find.byType(RestaurantCard), findsNothing);

    await tapOn(tester, pin('Dera'));
    expect(find.widgetWithText(RestaurantCard, 'Dera'), findsOneWidget);
    await tapOn(tester, pin('Bean')); // still on the screen
    expect(find.widgetWithText(RestaurantCard, 'Bean'), findsOneWidget);

    // A tap next to the pins closes the card
    await tester.tapAt(
      tester.getTopLeft(find.byType(FlutterMap)).translate(20, 20),
    );
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.byType(RestaurantCard), findsNothing);

    await tapOn(tester, find.text('© OpenStreetMap contributors'));
    expect(opened, ['https://www.openstreetmap.org/copyright']);

    await tapOn(tester, pin('Bean'));
    await tapOn(tester, find.byType(RestaurantCard));
    expect(find.text('Directions'), findsOneWidget);
  });

  testWidgets('A pin that the card would hide moves into view', (tester) async {
    // North and south of each other, so the pins are at the top and bottom
    await openExplore(
      tester,
      restaurants: [
        place('North', location: const MapPoint(31.60, 74.34)),
        place('South', location: const MapPoint(31.45, 74.34)),
      ],
      size: const Size(400, 600),
    );
    await tapOn(tester, find.text('Map'));
    await tapOn(tester, pin('South'));
    final map = tester.getRect(find.byType(FlutterMap));
    expect(map.contains(tester.getRect(pin('South')).bottomCenter), isTrue);
  });

  testWidgets('A pin shows the name, and the photo or the category icon', (
    tester,
  ) async {
    await openExplore(
      tester,
      restaurants: [
        place(
          'Dera',
          location: const MapPoint(31.589, 74.31),
          photo: 'https://example.com/dera.jpg',
        ),
        places[1], // Bean, without a photo
      ],
    );
    await tapOn(tester, find.text('Map'));
    Finder inPin(String name, Finder finder) => find.descendant(
      of: find.widgetWithText(RestaurantPin, name),
      matching: finder,
    );
    final photo = tester.widget<SavedPhoto>(
      inPin('Dera', find.byType(SavedPhoto)),
    );
    expect(photo.url, 'https://example.com/dera.jpg');
    expect(inPin('Bean', find.byType(SavedPhoto)), findsNothing);
    expect(inPin('Bean', find.byIcon(Icons.coffee_outlined)), findsOneWidget);

    // Both pins are completely on the map when it opens
    final map = tester.getRect(find.byType(FlutterMap));
    for (final name in ['Dera', 'Bean']) {
      final rect = tester.getRect(find.widgetWithText(RestaurantPin, name));
      expect(map.expandToInclude(rect), map, reason: name);
    }
  });

  testWidgets('The map uses the filters of Explore', (tester) async {
    await openExplore(tester);
    final chip = find.widgetWithText(FilterChip, 'Desi');
    await tester.ensureVisible(chip);
    await tapOn(tester, chip);
    await tapOn(tester, find.text('Map'));
    expect(find.text('1 restaurant on the map.'), findsOneWidget);
    expect(pin('Dera'), findsOneWidget);
    expect(pin('Bean'), findsNothing);
  });

  testWidgets('Without results, the map says what to do', (tester) async {
    await openExplore(tester);
    await tester.enterText(find.byType(TextField), 'zzzzzz');
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tapOn(tester, find.text('Map'));
    expect(find.textContaining('Nothing found.'), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);
  });

  testWidgets('Without internet there is a message and a new try', (
    tester,
  ) async {
    var online = false;
    await openExplore(tester, hasInternet: () => online);
    await tapOn(tester, find.text('Map'));
    expect(find.text('The map needs internet'), findsOneWidget);
    expect(find.byType(FlutterMap), findsNothing);
    online = true;
    await tapOn(tester, find.text('Try again'));
    expect(find.byType(FlutterMap), findsOneWidget);
  });

  testWidgets('Fits on a small phone with large text', (tester) async {
    await openExplore(tester, size: const Size(320, 568), textScale: 2);
    await tapOn(tester, find.byIcon(Icons.map_outlined).first);
    await tapOn(tester, pin('Dera'));
    expect(find.byType(RestaurantCard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('With "Near me", the card shows the distance', (tester) async {
    await openExplore(tester); // the test phone is at 31.51, 74.35
    await tapOn(tester, find.text('Near me'));
    await tapOn(tester, find.text('Map'));
    await tapOn(tester, pin('Dera'));
    expect(find.text('About 9.6 km away'), findsOneWidget);
  });
}
