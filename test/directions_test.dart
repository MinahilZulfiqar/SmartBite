import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/data/models/map_point.dart';
import 'package:smartbite/data/models/restaurant.dart';

import 'fakes.dart';

/// Opens the page of one restaurant. Opened links are added to [opened].
Future<void> openPage(
  WidgetTester tester, {
  MapPoint? location,
  List<String>? opened,
  bool linkWorks = true,
}) async {
  tester.view.physicalSize = const Size(400, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final restaurant = Restaurant(
    id: '1',
    name: 'Dera',
    category: Category.desi,
    area: 'Gulberg',
    location: location,
  );
  await tester.pumpWidget(
    testApp(
      restaurants: FakeRestaurantRepository(() async => [restaurant]),
      openLink: (link) async {
        opened?.add('$link');
        return linkWorks;
      },
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Explore'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Dera'));
  await tester.pumpAndSettle();
}

void main() {
  test('A restaurant reads its location, and works without one', () {
    Map<String, dynamic> row(String? location) => {
      'id': '1',
      'name': 'Dera',
      'category': 'desi',
      'area': 'Gulberg',
      'cuisines': <String>[],
      'opening_hours': <String, dynamic>{},
      'availability_status': 'open',
      'availability_updated_at': '2026-12-31T00:00:00Z',
      'is_sample': false,
      'menus': <Object>[],
      'deals': <Object>[],
      'restaurant_links': <Object>[],
      'location': ?location,
    };
    final saved = Restaurant.fromJson(
      row('0101000020E6100000A4703D0AD7935240105839B4C8963F40'),
    );
    expect('${saved.location}', '31.589, 74.31');
    // Data that was saved on the phone before this feature
    expect(Restaurant.fromJson(row(null)).location, isNull);
  });

  testWidgets('Directions opens the map app', (tester) async {
    final opened = <String>[];
    await openPage(
      tester,
      location: const MapPoint(31.589, 74.31),
      opened: opened,
    );
    await tester.tap(find.text('Directions'));
    await tester.pumpAndSettle();
    expect(opened, ['geo:31.589,74.31?q=31.589,74.31(Dera)']);
    expect(find.text('Could not open a map app.'), findsNothing);
  });

  testWidgets('Without a map app there is a message', (tester) async {
    await openPage(
      tester,
      location: const MapPoint(31.589, 74.31),
      linkWorks: false,
    );
    await tester.tap(find.text('Directions'));
    await tester.pumpAndSettle();
    expect(find.text('Could not open a map app.'), findsOneWidget);
  });

  testWidgets('No Directions button without a location', (tester) async {
    await openPage(tester);
    expect(find.text('Reported availability'), findsOneWidget);
    expect(find.text('Directions'), findsNothing);
  });
}
