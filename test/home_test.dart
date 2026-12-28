import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/core/utils/formats.dart';
import 'package:smartbite/data/models/deal.dart';
import 'package:smartbite/data/models/menu.dart';
import 'package:smartbite/data/models/restaurant.dart';
import 'package:smartbite/features/home/widgets/home_header.dart';

import 'fakes.dart';

final today = DateTime.now();

Deal deal(
  String title, {
  required int endsInDays,
  int? percent,
  DealType type = DealType.restaurant,
}) => Deal(
  id: title,
  title: title,
  discountPercent: percent,
  type: type,
  promoCode: type == DealType.sbSpecial ? 'SAMPLE-CODE' : null,
  bankName: type == DealType.bankCard ? 'Sample Bank' : null,
  startsOn: DateTime(today.year, today.month, today.day - 30),
  endsOn: DateTime(today.year, today.month, today.day + endsInDays),
);

final dera = Restaurant(
  id: 'dera',
  name: 'Lahori Dera',
  category: Category.desi,
  area: 'Fort Road',
  cuisines: const ['Pakistani', 'Mughlai', 'BBQ'],
  menus: const [
    Menu(
      id: 'm',
      name: 'Main menu',
      items: [
        MenuItem(id: '1', name: 'Karahi', portion: Portion.full, price: 2350),
        MenuItem(id: '2', name: 'Biryani', portion: Portion.full, price: 1480),
        MenuItem(
          id: '3',
          name: 'Naan',
          portion: Portion.full,
          price: 90,
          isAvailable: false, // must not count as the lowest price
        ),
      ],
    ),
  ],
  deals: [
    deal('Dinner Deal', endsInDays: 5, percent: 20),
    deal('Old Deal', endsInDays: -1, percent: 50),
  ],
);

// No dishes, cuisines or active deals
final cafe = Restaurant(
  id: 'cafe',
  name: 'Chai Cafe',
  category: Category.coffeeShop,
  area: 'Gulberg',
  deals: [deal('Ended Deal', endsInDays: -3)],
);

final codePlace = Restaurant(
  id: 'code',
  name: 'Code Place',
  category: Category.fastFood,
  area: 'Johar Town',
  deals: [deal('Code Deal', endsInDays: 5, type: DealType.sbSpecial)],
);

Future<void> openHome(
  WidgetTester tester,
  List<Restaurant> restaurants, {
  bool guest = false,
}) async {
  // A tall phone, so the whole Home screen is visible
  tester.view.physicalSize = const Size(400, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    testApp(
      restaurants: FakeRestaurantRepository(() async => restaurants),
      auth: FakeAuthRepository(loggedIn: !guest),
    ),
  );
  await tester.pumpAndSettle();
  if (guest) {
    await tester.tap(find.text('Continue as guest'));
    await tester.pumpAndSettle();
  }
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

int openTab(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

bool chipSelected(WidgetTester tester, String label) =>
    tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label)).selected;

bool filterSelected(WidgetTester tester, String label) =>
    tester.widget<FilterChip>(find.widgetWithText(FilterChip, label)).selected;

void main() {
  test('Greeting follows the time and the name', () {
    String at(int hour, [String name = '']) =>
        greeting(DateTime(2026, 12, 29, hour), name);
    expect(at(5, 'Ayesha Khan'), 'Good morning, Ayesha');
    expect(at(12), 'Good afternoon');
    expect(at(17), 'Good evening');
    expect(at(1), 'Good evening');
  });

  test('Prices, dates and initials', () {
    expect(formatRupees(90), 'Rs. 90');
    expect(formatRupees(1250), 'Rs. 1,250');
    expect(formatRupees(1234567), 'Rs. 1,234,567');
    expect(formatDay(DateTime(2027, 1, 28)), '28 Jan');
    expect(initialsOf('Ayesha Noor Khan'), 'AN');
  });

  testWidgets('A user sees their name and initials', (tester) async {
    await openHome(tester, [dera]);
    expect(find.textContaining(', Ayesha'), findsOneWidget);
    await tap(tester, find.text('AK'));
    expect(openTab(tester), 4);
  });

  testWidgets('A guest sees no name, and a person icon', (tester) async {
    await openHome(tester, [dera], guest: true);
    expect(find.textContaining(RegExp(r'^Good \w+$')), findsOneWidget);
    expect(find.byIcon(Icons.person), findsOneWidget);
  });

  testWidgets('Shows active deals and the lowest available price', (
    tester,
  ) async {
    await openHome(tester, [dera, cafe]);
    expect(find.text('Dinner Deal'), findsOneWidget);
    expect(find.text('Old Deal'), findsNothing);
    expect(find.text('20% OFF'), findsNWidgets(2)); // deal card and badge
    expect(find.text('Pakistani • Mughlai'), findsOneWidget);
    // Only one, because the cafe has no dishes
    expect(find.textContaining('From Rs.'), findsOneWidget);
    expect(find.text('From Rs. 1,480'), findsOneWidget);
  });

  testWidgets('Hides the deals section when no deal is active', (tester) async {
    await openHome(tester, [cafe]);
    expect(find.text('Chai Cafe'), findsOneWidget);
    expect(find.text('Deals and discounts'), findsNothing);
  });

  testWidgets('Search bar opens Explore with the keyboard', (tester) async {
    await openHome(tester, [dera]);
    // Twice: Explore is new the first time, and already open the second time
    for (var i = 0; i < 2; i++) {
      await tap(tester, find.textContaining('Search restaurants, cuisines'));
      expect(openTab(tester), 1);
      expect(tester.testTextInput.isVisible, isTrue);
      await tap(tester, find.text('Home'));
      expect(tester.testTextInput.isVisible, isFalse);
    }
  });

  testWidgets('Filter icon opens Explore without the keyboard', (tester) async {
    await openHome(tester, [dera]);
    await tap(tester, find.byTooltip('Open filters'));
    expect(openTab(tester), 1);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('A category opens Explore with only that category', (
    tester,
  ) async {
    await openHome(tester, [dera, cafe]);
    // An old search must not stay
    await tap(tester, find.byTooltip('Open filters'));
    await tester.enterText(find.byType(TextField), 'karahi');
    await tap(tester, find.text('Home'));

    await tap(tester, find.text('Coffee Shops'));
    expect(filterSelected(tester, 'Coffee Shops'), isTrue);
    expect(find.text('Chai Cafe'), findsOneWidget);
    expect(find.text('Lahori Dera'), findsNothing);
    expect(find.text('karahi'), findsNothing);

    await tap(tester, find.widgetWithText(FilterChip, 'All'));
    expect(find.text('Lahori Dera'), findsOneWidget);
  });

  testWidgets('View all clears the category', (tester) async {
    await openHome(tester, [dera, cafe]);
    await tap(tester, find.text('Desi'));
    await tap(tester, find.text('Home'));
    await tap(tester, find.text('View all').last); // the first is for deals
    expect(filterSelected(tester, 'All'), isTrue);
    expect(find.text('Chai Cafe'), findsOneWidget);
  });

  testWidgets('View all opens the deals screen, and its filters work', (
    tester,
  ) async {
    final grill = Restaurant(
      id: 'grill',
      name: 'Grill House',
      category: Category.continental,
      area: 'Gulberg',
      deals: [
        deal('App Offer', endsInDays: 3, type: DealType.sbSpecial),
        deal('Card Offer', endsInDays: 3, type: DealType.bankCard),
      ],
    );
    await openHome(tester, [dera, cafe, grill]);
    await tap(tester, find.text('View all').first);

    void expectDeals(Set<String> shown) {
      for (final title in ['Dinner Deal', 'App Offer', 'Card Offer']) {
        expect(
          find.text(title),
          shown.contains(title) ? findsOneWidget : findsNothing,
          reason: title,
        );
      }
      expect(find.text('Old Deal'), findsNothing); // expired
    }

    expect(chipSelected(tester, 'All'), isTrue);
    expectDeals({'Dinner Deal', 'App Offer', 'Card Offer'});

    await tap(tester, find.text('SB Special'));
    expectDeals({'App Offer'});
    expect(find.text('SAMPLE-CODE'), findsOneWidget);

    // Copy puts the code on the clipboard and does not open the restaurant
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tap(tester, find.text('Copy'));
    expect(copied, 'SAMPLE-CODE');
    expect(find.text('Code copied'), findsOneWidget);
    expect(find.text('Deals and discounts'), findsOneWidget);

    await tester.ensureVisible(find.text('Bank card discounts'));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Bank card discounts'));
    expectDeals({'Card Offer'});
    expect(find.text('With a Sample Bank card'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('What are you craving?'), findsOneWidget);
  });

  testWidgets('A deals filter with no deals shows a message', (tester) async {
    await openHome(tester, [dera]);
    await tap(tester, find.text('View all').first);
    await tap(tester, find.text('SB Special'));
    expect(find.text('No deals here right now'), findsOneWidget);
  });

  testWidgets('With deals chip on Explore hides restaurants without one', (
    tester,
  ) async {
    await openHome(tester, [dera, cafe]);
    await tap(tester, find.text('Explore'));
    final chip = find.widgetWithText(FilterChip, 'With deals');
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tap(tester, chip);
    expect(find.text('Lahori Dera'), findsOneWidget);
    expect(find.text('Chai Cafe'), findsNothing);
  });

  testWidgets('Banner opens the AI Assistant', (tester) async {
    await openHome(tester, [dera]);
    await tap(tester, find.text('Ask SmartBite'));
    expect(openTab(tester), 3);
  });

  testWidgets('A deal and a restaurant open the restaurant page', (
    tester,
  ) async {
    await openHome(tester, [dera]);
    for (final card in ['Dinner Deal', 'From Rs. 1,480']) {
      await tap(tester, find.text(card));
      expect(
        find.text('The menu and details are coming soon.'),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('What are you craving?'), findsOneWidget);
    }
  });

  testWidgets('Nothing overflows on small phones or with large text', (
    tester,
  ) async {
    for (final (width, scale) in [(320.0, 1.0), (320.0, 2.0), (400.0, 1.3)]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = Size(width, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        testApp(
          restaurants: FakeRestaurantRepository(
            () async => [dera, cafe, codePlace],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Lahori Dera'), findsWidgets);
      expect(tester.takeException(), isNull, reason: '$width at $scale');

      await tap(tester, find.text('View all').first);
      expect(find.text('Dinner Deal'), findsOneWidget);
      expect(find.text('SAMPLE-CODE'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'deals, $width at $scale');
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });
}
