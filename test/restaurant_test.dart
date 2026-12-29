import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/core/theme/app_theme.dart';
import 'package:smartbite/core/utils/formats.dart';
import 'package:smartbite/data/models/deal.dart';
import 'package:smartbite/data/models/menu.dart';
import 'package:smartbite/data/models/opening_hours.dart';
import 'package:smartbite/data/models/restaurant.dart';
import 'package:smartbite/features/restaurant/widgets/dish_preview.dart';
import 'package:smartbite/features/restaurant/widgets/price_status_badge.dart';
import 'package:smartbite/features/restaurant/widgets/restaurant_info.dart';

import 'fakes.dart';

final today = DateTime.now();

const dishes = [
  MenuItem(
    id: '1',
    name: 'Chicken Karahi',
    section: 'Karahi',
    portion: Portion.half,
    price: 1250,
  ),
  MenuItem(
    id: '2',
    name: 'Mutton Karahi',
    section: 'Karahi',
    portion: Portion.full,
    price: 4400,
  ),
  MenuItem(
    id: '3',
    name: 'Old Kheer',
    section: 'Dessert',
    portion: Portion.full,
    price: 280,
    isAvailable: false,
  ),
  MenuItem(
    id: '4',
    name: 'Sweet Lassi',
    section: 'Drinks',
    portion: Portion.full,
    price: 260,
  ),
];

Deal deal(String title, int endsInDays) => Deal(
  id: title,
  title: title,
  type: DealType.sbSpecial,
  promoCode: 'SAMPLE-CODE',
  startsOn: DateTime(today.year, today.month, today.day - 30),
  endsOn: DateTime(today.year, today.month, today.day + endsInDays),
);

/// Closed on every day except Monday, from noon to 1 am.
final mondayHours = OpeningHours.fromJson({
  'mon': {'open': '12:00', 'close': '01:00'},
});

Restaurant dera({Availability availability = Availability.open}) => Restaurant(
  id: 'dera',
  name: 'Lahori Dera',
  category: Category.desi,
  area: 'Fort Road',
  cuisines: const ['Pakistani', 'Mughlai', 'BBQ'],
  address: '12 Fort Road, Lahore',
  phone: '+92 42 0000 0001',
  openingHours: mondayHours,
  availability: availability,
  availabilityUpdatedAt: DateTime(2026, 12, 28, 16, 55),
  menus: const [Menu(id: 'm', name: 'Main menu', items: dishes)],
  deals: [deal('Dinner Deal', 5), deal('Old Deal', -1)],
);

// Only the fields that every restaurant has
const bare = Restaurant(
  id: 'bare',
  name: 'Bare Cafe',
  category: Category.coffeeShop,
  area: 'Gulberg',
);

/// Opens the page the way a user does: from its card on Explore.
Future<void> openPage(
  WidgetTester tester,
  Restaurant restaurant, {
  Size size = const Size(400, 1800),
}) async {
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

void main() {
  // 4 January 2027 is a Monday
  DateTime at(int day, int hour, [int minute = 0]) =>
      DateTime(2027, 1, day, hour, minute);

  test("Today's hours and open status", () {
    final place = dera();
    expect(todaysHours(place, at(4, 9)), '12:00 PM – 1:00 AM');
    expect(openStatus(place, at(4, 9)), 'Closed now • opens 12:00 PM');
    expect(openStatus(place, at(4, 20)), 'Open now • closes 1:00 AM');
    // After midnight it is Tuesday, but still open from Monday
    expect(todaysHours(place, at(5, 0, 30)), 'Closed today');
    expect(openStatus(place, at(5, 0, 30)), 'Open now • closes 1:00 AM');
    expect(openStatus(place, at(5, 2)), 'Closed now');
  });

  test('Times are written with AM and PM', () {
    expect(formatMinutes(0), '12:00 AM');
    expect(formatMinutes(12 * 60), '12:00 PM');
    expect(formatMinutes(23 * 60 + 5), '11:05 PM');
    expect(
      formatDateTime(DateTime(2026, 12, 28, 16, 55)),
      '28 Dec 2026, 4:55 PM',
    );
  });

  test('Days ago counts calendar days', () {
    final now = DateTime(2027, 1, 31, 1);
    expect(daysAgo(DateTime(2027, 1, 31), now), 'today');
    expect(daysAgo(DateTime(2027, 1, 30, 23), now), 'yesterday');
    expect(daysAgo(DateTime(2027, 1, 29, 12), now), '2 days ago');
  });

  test('Price status changes after 3 and 4 months', () {
    final now = DateTime(2027, 1, 31, 12);
    PriceStatus status(DateTime? verifiedAt) => MenuItem(
      id: '1',
      name: 'Dish',
      portion: Portion.full,
      price: 100,
      priceVerifiedAt: verifiedAt,
    ).priceStatusAt(now);

    expect(status(DateTime(2026, 10, 31, 12)), PriceStatus.verified);
    expect(status(DateTime(2026, 10, 31, 11)), PriceStatus.due);
    expect(status(DateTime(2026, 10, 1, 12)), PriceStatus.due);
    expect(status(DateTime(2026, 9, 30)), PriceStatus.unverified);
    expect(status(null), PriceStatus.unverified);
  });

  group('Price status label', () {
    final fresh = today.subtract(const Duration(days: 2));
    final old = today.subtract(const Duration(days: 105)); // over 3 months
    final veryOld = today.subtract(const Duration(days: 130)); // over 4

    // A restaurant with one dish for each date. Null = never checked.
    Restaurant place(List<DateTime?> dates) => Restaurant(
      id: '1',
      name: 'Place',
      category: Category.desi,
      area: 'Gulberg',
      menus: [
        Menu(
          id: 'm',
          name: 'Menu',
          items: [
            for (final date in dates)
              MenuItem(
                id: '1',
                name: 'Dish',
                portion: Portion.full,
                price: 100,
                priceVerifiedAt: date,
              ),
            // Not available, so it does not count
            const MenuItem(
              id: '2',
              name: 'Sold out',
              portion: Portion.full,
              price: 100,
              isAvailable: false,
            ),
          ],
        ),
      ],
    );

    for (final (dates, label, color) in [
      (
        [fresh, today.subtract(const Duration(days: 9))],
        'Prices verified • Updated 2 days ago',
        AppColors.primaryLight,
      ),
      ([fresh, old], 'Verification due', AppColors.orangeLight),
      ([fresh, null], 'Verification due', AppColors.orangeLight),
      ([old, old], 'Verification due', AppColors.orangeLight),
      ([null, veryOld], 'Prices unverified', AppColors.dangerLight),
    ]) {
      testWidgets('$label for $dates', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.user,
            home: Center(
              child: PriceStatusBadge(items: place(dates).availableItems),
            ),
          ),
        );
        expect(find.text(label), findsOneWidget);
        final box = tester.widget<Container>(find.byType(Container));
        expect((box.decoration! as BoxDecoration).color, color);
      });
    }
  });

  test('Dish preview takes one available dish per section', () {
    expect(previewDishes(dera()).map((dish) => dish.name), [
      'Chicken Karahi',
      'Sweet Lassi',
    ]);
  });

  testWidgets('Shows all details, and only active deals', (tester) async {
    await openPage(tester, dera());
    for (final value in [
      'Lahori Dera',
      'Pakistani • Mughlai • BBQ',
      'Fort Road',
      '12 Fort Road, Lahore',
      "Today's hours",
      '+92 42 0000 0001',
      'Open as usual',
      'Last updated 28 Dec 2026, 4:55 PM',
      'Dinner Deal',
      'SAMPLE-CODE',
      'Chicken Karahi',
      'Half',
      'Rs. 1,250',
    ]) {
      expect(find.text(value), findsOneWidget, reason: value);
    }
    expect(find.text('Old Deal'), findsNothing);
    // One label for the whole menu, not one for each dish
    expect(find.text('Prices unverified'), findsOneWidget);
  });

  testWidgets('Hides everything that is missing', (tester) async {
    await openPage(tester, bare);
    expect(find.text('Bare Cafe'), findsOneWidget);
    for (final label in [
      "Today's hours",
      'Address',
      'Phone',
      'Deals and discounts',
      'From the menu',
    ]) {
      expect(find.text(label), findsNothing, reason: label);
    }
    expect(find.textContaining('Last updated'), findsNothing);
    expect(find.text('Prices unverified'), findsNothing);
  });

  testWidgets('A temporarily closed place does not show its hours', (
    tester,
  ) async {
    await openPage(tester, dera(availability: Availability.temporarilyClosed));
    expect(find.text('Temporarily closed'), findsOneWidget);
    expect(find.text("Today's hours"), findsNothing);
  });

  testWidgets('A deal here does not open the same page again', (tester) async {
    await openPage(tester, dera());
    await tester.tap(find.text('Dinner Deal'));
    await tester.pumpAndSettle();
    // One tap on back is enough to leave
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Explore restaurants'), findsOneWidget);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('Fits on a small phone with text at $scale', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openPage(tester, dera(), size: const Size(320, 568));
      // Scroll to the end. The test fails by itself if anything overflows.
      await tester.scrollUntilVisible(
        find.text('Sweet Lassi'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.byType(BackButton), findsOneWidget);
    });
  }
}
