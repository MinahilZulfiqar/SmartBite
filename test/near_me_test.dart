import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/core/utils/find_me.dart';
import 'package:smartbite/core/utils/formats.dart';
import 'package:smartbite/core/widgets/restaurant_card.dart';
import 'package:smartbite/data/models/map_point.dart';
import 'package:smartbite/data/models/restaurant.dart';
import 'package:smartbite/features/explore/explore_provider.dart';

import 'fakes.dart';

const me = MapPoint(31.51, 74.35);

Restaurant place(String name, MapPoint? location) => Restaurant(
  id: name,
  name: name,
  category: Category.desi,
  area: 'Gulberg',
  location: location,
);

final places = [
  place('A far', const MapPoint(31.589, 74.31)),
  place('B unknown', null),
  place('C near', const MapPoint(31.511, 74.351)),
];

/// Opens Explore and returns how often the app asked for the location.
Future<List<int>> openExplore(
  WidgetTester tester,
  Future<MapPoint> Function() findMe,
) async {
  final asked = <int>[];
  tester.view.physicalSize = const Size(400, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    testApp(
      restaurants: FakeRestaurantRepository(() async => places),
      findMe: () {
        asked.add(1);
        return findMe();
      },
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Explore'));
  await tester.pumpAndSettle();
  return asked;
}

Future<void> tapOn(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

List<String> shownOrder(WidgetTester tester) => [
  for (final card in tester.widgetList<RestaurantCard>(
    find.byType(RestaurantCard),
  ))
    card.restaurant.name,
];

void main() {
  test('Distances are right and easy to read', () {
    // One degree north is about 111 km everywhere
    const north = MapPoint(32.51, 74.35);
    expect(me.kmTo(north), closeTo(111, 0.5));
    expect(me.kmTo(me), 0);

    expect(formatDistance(0), 'About 100 m away');
    expect(formatDistance(0.64), 'About 600 m away');
    expect(formatDistance(0.96), 'About 1.0 km away');
    expect(formatDistance(2.34), 'About 2.3 km away');
    expect(formatDistance(9.97), 'About 10 km away');
    expect(formatDistance(12.4), 'About 12 km away');
  });

  test('Nearest first, and places without a location at the end', () {
    expect(nearestFirst(places, me).map((place) => place.name), [
      'C near',
      'A far',
      'B unknown',
    ]);
  });

  testWidgets('Asks only after a tap, sorts, and can be turned off', (
    tester,
  ) async {
    final answer = Completer<MapPoint>();
    final asked = await openExplore(tester, () => answer.future);
    expect(asked, isEmpty);
    expect(shownOrder(tester), ['A far', 'B unknown', 'C near']);

    await tester.tap(find.text('Near me'));
    await tester.pump();
    expect(find.text('Finding you…'), findsOneWidget);
    await tester.tap(find.text('Finding you…')); // a second tap does nothing
    answer.complete(me);
    await tester.pumpAndSettle();
    expect(asked, hasLength(1));
    expect(shownOrder(tester), ['C near', 'A far', 'B unknown']);
    expect(find.text('About 100 m away'), findsOneWidget);
    expect(find.textContaining(' away'), findsNWidgets(2));
    expect(find.text('3 restaurants in Lahore, nearest first'), findsOneWidget);

    await tapOn(tester, 'Near me');
    expect(shownOrder(tester), ['A far', 'B unknown', 'C near']);
    expect(find.textContaining(' away'), findsNothing);
  });

  testWidgets('When people say no, Explore works as before', (tester) async {
    await openExplore(
      tester,
      () async => throw const LocationProblem('Not allowed.'),
    );
    await tapOn(tester, 'Near me');
    expect(find.text('Not allowed.'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);
    expect(shownOrder(tester), ['A far', 'B unknown', 'C near']);
    expect(find.text('Near me'), findsOneWidget); // can be tapped again
  });

  testWidgets('When it is blocked, there is a button to the settings', (
    tester,
  ) async {
    await openExplore(
      tester,
      () async => throw const LocationProblem('Blocked.', isBlocked: true),
    );
    await tapOn(tester, 'Near me');
    expect(find.widgetWithText(SnackBarAction, 'Settings'), findsOneWidget);
  });

  testWidgets('When it takes too long, people can try again', (tester) async {
    await openExplore(tester, () async => throw TimeoutException('slow'));
    await tapOn(tester, 'Near me');
    expect(find.textContaining('Could not find your location'), findsOneWidget);
  });
}
