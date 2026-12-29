import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/data/models/deal.dart';
import 'package:smartbite/data/models/menu.dart';
import 'package:smartbite/data/models/opening_hours.dart';
import 'package:smartbite/data/models/restaurant.dart';
import 'package:smartbite/features/compare/widgets/compare_table.dart';

import 'fakes.dart';

final today = DateTime.now();

// The same opening and closing time means open day and night
final alwaysOpen = OpeningHours.fromJson({
  for (final day in ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'])
    day: {'open': '00:00', 'close': '00:00'},
});

Deal deal(String title, {int? percent, String? bank}) => Deal(
  id: title,
  title: title,
  discountPercent: percent,
  type: bank == null ? DealType.restaurant : DealType.bankCard,
  bankName: bank,
  startsOn: DateTime(today.year, today.month, today.day - 3),
  endsOn: DateTime(today.year, today.month, today.day + 3),
);

Restaurant place(
  String name, {
  List<int> prices = const [],
  Category category = Category.fastFood,
  bool checked = false,
  OpeningHours hours = const OpeningHours({}),
  Availability availability = Availability.open,
  List<Deal> deals = const [],
}) => Restaurant(
  id: name,
  name: name,
  category: category,
  area: 'Area of $name',
  openingHours: hours,
  availability: availability,
  deals: deals,
  menus: [
    Menu(
      id: 'm',
      name: 'Main menu',
      items: [
        for (final price in prices)
          MenuItem(
            id: '$price',
            name: 'Dish $price',
            portion: Portion.full,
            price: price,
            priceVerifiedAt: checked ? today : null,
          ),
      ],
    ),
  ],
);

final adda = place(
  'Burger Adda',
  prices: [130, 650, 2500],
  checked: true,
  hours: alwaysOpen,
  deals: [
    deal('Zinger Deal', percent: 20),
    deal('Card Deal', bank: 'HBL'),
  ],
);
final shack = place(
  'Grub Shack',
  prices: [799],
  availability: Availability.temporarilyClosed,
);
final dera = place('Lahori Dera', prices: [950], category: Category.desi);
final bare = place('Bare Cafe');

Future<void> openCompare(
  WidgetTester tester, {
  FakeRestaurantRepository? restaurants,
  Size size = const Size(400, 1400),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    testApp(
      restaurants:
          restaurants ??
          FakeRestaurantRepository(() async => [adda, shack, dera, bare]),
    ),
  );
  await tester.pumpAndSettle();
  await tapOn(tester, find.text('Compare'));
}

Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> choose(WidgetTester tester, String name) async {
  await tapOn(tester, find.text('Add restaurant'));
  await tapOn(tester, find.text(name));
}

/// From Explore, the way a user opens it.
Future<void> openRestaurant(WidgetTester tester, String name) async {
  await tapOn(tester, find.text('Explore'));
  await tapOn(tester, find.text(name));
}

void main() {
  test('The price range is short and clear', () {
    expect(priceRangeText(adda), 'Rs. 130 to 2,500');
    expect(priceRangeText(shack), 'Rs. 799');
    expect(priceRangeText(bare), 'No prices yet');
  });

  test('Only a really cheaper restaurant gets the lowest price', () {
    expect(cheapestOf([shack, adda])?.name, 'Burger Adda');
    expect(cheapestOf([shack, bare]), null);
    expect(
      cheapestOf([
        shack,
        place('Same', prices: [799]),
      ]),
      null,
    );
    expect(cheapestOf([shack]), null);
  });

  testWidgets('Choose two restaurants and see the facts', (tester) async {
    await openCompare(tester);
    expect(find.text('Nothing to compare yet'), findsOneWidget);

    await choose(tester, 'Burger Adda');
    expect(find.text('Add one more restaurant to compare.'), findsOneWidget);
    expect(find.byType(CompareTable), findsNothing);

    // A chosen restaurant is not in the list any more
    await tapOn(tester, find.text('Add restaurant'));
    expect(find.text('Burger Adda'), findsOneWidget); // only its card
    await tapOn(tester, find.text('Grub Shack'));

    expect(find.text('Rs. 650'), findsOneWidget);
    expect(find.text('Rs. 799'), findsNWidgets(2)); // typical and range
    expect(find.text('Lowest price'), findsOneWidget);
    expect(find.text('Verified'), findsOneWidget);
    expect(find.text('Unverified'), findsOneWidget);
    expect(find.text('20% off'), findsOneWidget);
    expect(find.text('HBL card'), findsOneWidget);
    expect(find.text('No deals'), findsOneWidget);
    expect(find.text('Open now'), findsOneWidget);
    expect(find.text('Temporarily closed'), findsOneWidget);
    expect(find.text('Area of Grub Shack'), findsOneWidget);
    expect(find.textContaining('different kinds of food'), findsNothing);
    expect(find.text('Add restaurant'), findsNothing); // no third one
  });

  testWidgets('Remove, clear and view', (tester) async {
    await openCompare(tester);
    await choose(tester, 'Burger Adda');
    await choose(tester, 'Lahori Dera');
    expect(find.textContaining('different kinds of food'), findsOneWidget);

    await tapOn(tester, find.byTooltip('Remove Burger Adda'));
    expect(find.text('Burger Adda'), findsNothing);
    await choose(tester, 'Bare Cafe');
    expect(find.text('No prices yet'), findsNWidgets(3));
    expect(find.text('Hours not known'), findsNWidgets(2));
    expect(find.text('Lowest price'), findsNothing);

    await tapOn(tester, find.text('View').first);
    expect(find.text('View full menu'), findsOneWidget); // Lahori Dera
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tapOn(tester, find.text('Clear comparison'));
    expect(find.text('Nothing to compare yet'), findsOneWidget);
  });

  testWidgets('Compare button on the restaurant page', (tester) async {
    await openCompare(tester);
    await openRestaurant(tester, 'Burger Adda');
    await tapOn(tester, find.text('Compare'));
    expect(find.text('Added'), findsOneWidget);
    expect(find.textContaining('Choose one more'), findsOneWidget);

    // A second tap removes it
    await tapOn(tester, find.text('Added'));
    expect(find.text('Compare'), findsOneWidget);
    await tapOn(tester, find.text('Compare'));

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Grub Shack'));
    await tapOn(tester, find.text('Compare'));
    expect(find.text('Ready to compare.'), findsOneWidget);

    // The message goes away by itself, also with its button
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Ready to compare.'), findsNothing);

    // There is no place for a third one. This one has no menu button.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Bare Cafe'));
    expect(find.text('View full menu'), findsNothing);
    await tapOn(tester, find.text('Compare'));
    expect(find.textContaining('Remove one first'), findsOneWidget);
    expect(find.text('Added'), findsNothing);

    await tapOn(tester, find.text('Open Compare'));
    expect(find.byType(CompareTable), findsOneWidget);
    expect(find.text('Bare Cafe'), findsNothing);
  });

  testWidgets('An unpublished restaurant gives its place back', (tester) async {
    var list = [adda, shack, dera];
    await openCompare(
      tester,
      restaurants: FakeRestaurantRepository(() async => list),
    );
    await choose(tester, 'Burger Adda');
    await choose(tester, 'Grub Shack');

    list = [adda, dera];
    await tester.drag(find.byType(ListView).last, const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(find.text('Grub Shack'), findsNothing);
    await choose(tester, 'Lahori Dera');
    expect(find.byType(CompareTable), findsOneWidget);
  });

  testWidgets('Shows an error without internet', (tester) async {
    await openCompare(
      tester,
      restaurants: FakeRestaurantRepository(() => throw Exception('offline')),
    );
    expect(find.text('Could not load restaurants'), findsOneWidget);
  });

  testWidgets('Fits on a small phone with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openCompare(tester, size: const Size(320, 640));
    await choose(tester, 'Burger Adda');
    await choose(tester, 'Lahori Dera');
    expect(find.byType(CompareTable), findsOneWidget);
    await openRestaurant(tester, 'Burger Adda');
    expect(find.text('Added'), findsOneWidget);
    // Text that does not fit would make the test fail by itself
  });
}
