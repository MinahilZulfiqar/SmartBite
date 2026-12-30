import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/data/models/restaurant.dart';
import 'package:smartbite/data/models/restaurant_link.dart';

import 'fakes.dart';

const website = RestaurantLink(
  type: LinkType.order,
  label: 'Restaurant website',
  url: 'https://example.com/order',
);
const deliveryApp = RestaurantLink(
  type: LinkType.order,
  label: 'Foodpanda',
  url: 'https://example.com/foodpanda',
);
const booking = RestaurantLink(
  type: LinkType.booking,
  label: 'Book a table',
  url: 'https://example.com/book',
);

Restaurant place(List<RestaurantLink> links, {String? phone}) => Restaurant(
  id: 'dera',
  name: 'Lahori Dera',
  category: Category.desi,
  area: 'Fort Road',
  phone: phone,
  links: links,
);

/// Opens the restaurant page. The links that it opens are added to [opened].
Future<void> openPage(
  WidgetTester tester,
  Restaurant restaurant, {
  List<String>? opened,
  bool works = true,
  bool hasInternet = true,
  Size size = const Size(400, 1800),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    testApp(
      restaurants: FakeRestaurantRepository(() async => [restaurant]),
      hasInternet: hasInternet,
      openLink: (link) async {
        opened?.add('$link');
        return works;
      },
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Explore'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text(restaurant.name));
  await tester.pumpAndSettle();
  await tester.tap(find.text(restaurant.name));
  await tester.pumpAndSettle();
}

void main() {
  test('The website is used before a delivery app', () {
    expect(place([deliveryApp, website]).orderLink, website);
    expect(place([website, deliveryApp]).orderLink, website);
    expect(place([deliveryApp]).orderLink, deliveryApp);
    expect(place([booking]).orderLink, isNull);
  });

  const phone = '+92 42 0000 0001';
  for (final (name, restaurant, labels) in [
    (
      'order and booking link',
      place([website, booking], phone: phone),
      ['Order Online', 'Book a Table'],
    ),
    ('only an order link', place([website], phone: phone), ['Order Online']),
    ('only a booking link', place([booking], phone: phone), ['Book a Table']),
    ('only a phone number', place([], phone: phone), ['Call to Book']),
    ('no link and no phone', place([]), <String>[]),
  ]) {
    testWidgets('Buttons with $name', (tester) async {
      await openPage(tester, restaurant);
      for (final label in ['Order Online', 'Book a Table', 'Call to Book']) {
        expect(
          find.text(label),
          labels.contains(label) ? findsOneWidget : findsNothing,
          reason: label,
        );
      }
    });
  }

  testWidgets('Each button opens its own link', (tester) async {
    final opened = <String>[];
    await openPage(
      tester,
      place([deliveryApp, website, booking]),
      opened: opened,
    );
    await tester.tap(find.text('Order Online'));
    await tester.tap(find.text('Book a Table'));
    await tester.pumpAndSettle();
    expect(opened, [website.url, booking.url]);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('Call to Book opens the dialler with the number', (tester) async {
    final opened = <String>[];
    await openPage(tester, place([], phone: phone), opened: opened);
    await tester.tap(find.text('Call to Book'));
    await tester.pumpAndSettle();
    expect(opened, ['tel:+924200000001']);
  });

  testWidgets('A message shows when a link does not open', (tester) async {
    await openPage(tester, place([website, booking]), works: false);
    await tester.tap(find.text('Order Online'));
    await tester.pumpAndSettle();
    expect(
      find.text('Could not open the order page. Please try again.'),
      findsOneWidget,
    );
  });

  testWidgets('Offline: a message instead of an empty browser', (tester) async {
    final opened = <String>[];
    await openPage(
      tester,
      place([website, booking]),
      opened: opened,
      hasInternet: false,
    );
    await tester.tap(find.text('Order Online'));
    await tester.pumpAndSettle();
    expect(find.textContaining('to order online'), findsOneWidget);
    await tester.tap(find.text('Book a Table'));
    await tester.pumpAndSettle();
    expect(find.textContaining('to book a table'), findsOneWidget);
    expect(opened, isEmpty);
  });

  testWidgets('Offline: calling still works', (tester) async {
    final opened = <String>[];
    await openPage(
      tester,
      place([], phone: phone),
      opened: opened,
      hasInternet: false,
    );
    await tester.tap(find.text('Call to Book'));
    await tester.pumpAndSettle();
    expect(opened, hasLength(1));
  });

  for (final scale in [1.0, 2.0]) {
    // The test fails by itself if anything overflows
    testWidgets('Buttons fit on a small phone with text at $scale', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openPage(
        tester,
        place([website, booking]),
        size: const Size(320, 568),
      );
      await tester.ensureVisible(find.text('Book a Table'));
      expect(find.text('Order Online'), findsOneWidget);
    });
  }
}
