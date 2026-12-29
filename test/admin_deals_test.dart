import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/data/models/admin_deal.dart';
import 'package:smartbite/data/models/deal.dart';
import 'package:smartbite/features/admin/form_checks.dart';
import 'package:smartbite/features/admin/widgets/admin_deal_card.dart';

import 'fakes.dart';

final today = DateUtils.dateOnly(DateTime.now());
DateTime inDays(int days) => DateUtils.addDaysToDate(today, days);

List<Deal> someDeals() => [
  Deal(
    id: 'd1',
    title: 'Coffee Code',
    type: DealType.sbSpecial,
    promoCode: 'Brew10',
    startsOn: inDays(-5),
    endsOn: today, // the last day still counts
  ),
  Deal(
    id: 'd2',
    title: 'Card Week',
    type: DealType.bankCard,
    bankName: 'Sample Bank',
    discountPercent: 15,
    startsOn: inDays(3),
    endsOn: inDays(9),
  ),
  Deal(
    id: 'd3',
    title: 'Old Deal',
    startsOn: DateTime(2026, 1, 1),
    endsOn: DateTime(2026, 1, 5),
  ),
];

FakeAdminRepository repository() => FakeAdminRepository(() async => [])
  ..deals = someDeals()
  ..allDeals = [
    AdminDeal(
      deal: Deal(
        id: 'd4',
        title: 'Long Deal',
        startsOn: inDays(-5),
        endsOn: inDays(30),
      ),
      restaurantId: 'cafe',
      restaurantName: 'Test Cafe',
      isPublished: false,
    ),
    for (final deal in someDeals())
      AdminDeal(
        deal: deal,
        restaurantId: 'dera',
        restaurantName: 'Lahori Dera',
        isPublished: true,
      ),
  ];

Future<void> openDeals(
  WidgetTester tester,
  FakeAdminRepository admin, {
  Size size = const Size(400, 1600),
  String page = '/admin/restaurants/dera/deals',
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    testApp(
      auth: FakeAuthRepository(loggedIn: true, isAdmin: true),
      admin: admin,
    ),
  );
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(Scaffold).last))
    ..go('/admin')
    ..push(page);
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

Finder field(String hint) => find.widgetWithText(TextFormField, hint);
final titleField = field('For example Weekday Dinner Deal');
final bankField = field('The bank of the card');
final codeField = field('The code from the restaurant');
final percentField = field('For example 20');

void main() {
  test('Field checks', () {
    expect(checkEndDate(today, today), isNull); // a deal of one day
    expect(checkEndDate(today, inDays(1)), isNull);
    expect(checkEndDate(today, inDays(-1)), contains('before the start'));
    expect(checkEndDate(today, null), isNotNull);
    for (final good in ['', '1', '100', ' 20 ']) {
      expect(checkPercent(good), isNull, reason: good);
    }
    for (final bad in ['0', '101', '-5', '12.5', '20%', 'abc']) {
      expect(checkPercent(bad), isNotNull, reason: bad);
    }
    expect(checkDealTitle('  '), isNotNull);
    expect(checkDealTitle('a' * 121), isNotNull);
    expect(checkBankName('a' * 61), isNotNull);
    expect(checkPromoCode('a' * 41), isNotNull);
  });

  testWidgets('Deals are grouped by active, later and ended', (tester) async {
    await openDeals(tester, repository());
    expect(find.text('Active now'), findsOneWidget);
    expect(find.text('Starts later'), findsOneWidget);
    expect(find.text('Ended, hidden in the app'), findsOneWidget);
    expect(find.text('SB Special'), findsOneWidget);
    expect(find.text('Code: Brew10'), findsOneWidget);
    expect(find.text('Bank card • Sample Bank • 15% off'), findsOneWidget);
    expect(find.text('1 Jan 2026 to 5 Jan 2026'), findsOneWidget);
  });

  testWidgets('Add: missing fields are not saved', (tester) async {
    final admin = repository();
    await openDeals(tester, admin);
    await tapText(tester, 'Add deal');
    // A normal deal asks for no bank and no code
    expect(bankField, findsNothing);
    expect(codeField, findsNothing);
    await tapText(tester, 'Save deal');
    expect(find.text('Please enter the title'), findsOneWidget);
    expect(find.text('Please choose the end date'), findsOneWidget);

    await tapText(tester, 'Bank card');
    await tapText(tester, 'Save deal');
    expect(find.text('Please enter the bank name'), findsOneWidget);
    await tapText(tester, 'SB Special');
    await tapText(tester, 'Save deal');
    expect(find.text('Please enter the promo code'), findsOneWidget);
    expect(admin.calls, isEmpty);
  });

  testWidgets('Add: only the field of the chosen type is saved', (
    tester,
  ) async {
    final admin = repository()..error = Exception('no internet');
    await openDeals(tester, admin);
    await tapText(tester, 'Add deal');
    await tapText(tester, 'Bank card');
    await tester.enterText(bankField, 'Sample Bank');
    await tapText(tester, 'SB Special'); // changed their mind
    await tester.enterText(codeField, ' Save20 ');
    await tester.enterText(titleField, 'New Deal');
    await tester.enterText(percentField, '20');
    await tapText(tester, 'Choose a day');
    await tapText(tester, 'OK'); // today
    await tapText(tester, 'Save deal');
    expect(find.textContaining('Not saved.'), findsOneWidget);
    final first = admin.savedDeal!;

    admin.error = null;
    await tapText(tester, 'Save deal');
    expect(admin.calls, ['add deal New Deal']);
    final deal = admin.savedDeal!;
    expect(deal.id, first.id); // trying again adds no copy
    expect(deal.type, DealType.sbSpecial);
    expect(deal.promoCode, 'Save20');
    expect(deal.bankName, isNull);
    expect(deal.discountPercent, 20);
    expect((deal.startsOn, deal.endsOn), (today, today));
    expect(find.text('Add deal'), findsOneWidget); // back in the list
  });

  testWidgets('The end date cannot be before the start date', (tester) async {
    final admin = repository();
    await openDeals(tester, admin);
    await tapText(tester, 'Old Deal');
    expect(find.textContaining('This deal has ended'), findsOneWidget);

    // Move the start to after the end, by typing in the calendar
    await tapText(tester, '1 Jan 2026');
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '01/10/2026');
    await tapText(tester, 'OK');
    const problem = 'The end date cannot be before the start date';
    expect(find.text(problem), findsOneWidget); // before saving
    await tapText(tester, 'Save changes');
    expect(admin.calls, isEmpty);

    // The calendar of the end date starts at the start date
    await tapText(tester, '5 Jan 2026');
    await tapText(tester, 'OK');
    expect(find.text(problem), findsNothing);
    await tapText(tester, 'Save changes');
    expect(admin.calls, ['change deal Old Deal']);
    expect(admin.savedDeal!.id, 'd3');
    expect(admin.savedDeal!.endsOn, DateTime(2026, 1, 10));
  });

  testWidgets('Edit shows the saved values and asks before leaving', (
    tester,
  ) async {
    final admin = repository();
    await openDeals(tester, admin);
    await tapText(tester, 'Card Week');
    expect(find.text('Sample Bank'), findsOneWidget);
    expect(find.text('15'), findsOneWidget);
    expect(find.textContaining('People see this deal from'), findsOneWidget);
    await tapText(tester, 'Restaurant deal');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Leave without saving?'), findsOneWidget);
    await tapText(tester, 'Cancel');
    await tapText(tester, 'Save changes');
    expect(admin.savedDeal!.bankName, isNull);
  });

  testWidgets('Delete asks first', (tester) async {
    final admin = repository();
    await openDeals(tester, admin);
    await tester.tap(find.byTooltip('Delete Card Week'));
    await tester.pumpAndSettle();
    expect(find.text('Delete Card Week?'), findsOneWidget);
    await tapText(tester, 'Cancel');
    expect(admin.calls, isEmpty);
    await tester.tap(find.byTooltip('Delete Card Week'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Delete');
    expect(admin.calls, ['delete deal d2']);
  });

  testWidgets('A restaurant without deals', (tester) async {
    await openDeals(tester, repository()..deals = []);
    expect(find.text('No deals yet'), findsOneWidget);
  });

  test('Ends soon is only for the last week of an active deal', () {
    Deal ending(int days) => Deal(
      id: 'd',
      title: 'Deal',
      startsOn: inDays(-20),
      endsOn: inDays(days),
    );
    final now = DateTime.now();
    expect(endsSoonText(ending(-1), now), isNull); // ended
    expect(endsSoonText(ending(0), now), 'Ends today');
    expect(endsSoonText(ending(1), now), 'Ends tomorrow');
    expect(endsSoonText(ending(7), now), 'Ends in 7 days');
    expect(endsSoonText(ending(8), now), isNull);
  });

  testWidgets('All deals opens from the admin menu', (tester) async {
    await openDeals(tester, repository(), page: '/admin/restaurants');
    await tester.binding.handlePopRoute(); // to the dashboard
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Admin menu'));
    await tester.pumpAndSettle();
    await tapText(tester, 'All deals');
    expect(find.text('Long Deal'), findsOneWidget);
    expect(find.text('Lahori Dera'), findsNWidgets(3));
    expect(find.text('Add deal'), findsNothing);
  });

  testWidgets('All deals: ending first, filters, edit and delete', (
    tester,
  ) async {
    final admin = repository();
    await openDeals(tester, admin, page: '/admin/deals');
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Coffee Code'), lessThan(top('Long Deal')));
    expect(find.text('Ends today'), findsOneWidget);
    expect(find.text('Draft restaurant'), findsOneWidget);

    await tapText(tester, 'Bank card discounts');
    expect(find.text('Card Week'), findsOneWidget);
    expect(find.text('Coffee Code'), findsNothing);
    expect(find.text('Active now'), findsNothing); // no empty headings

    await tapText(tester, 'Card Week');
    expect(find.text('Edit deal'), findsOneWidget);
    await tester.enterText(bankField, 'Other Bank');
    await tapText(tester, 'Save changes');
    expect(admin.savedDeal!.bankName, 'Other Bank');
    expect(find.text('Bank card discounts'), findsOneWidget); // back in list

    await tester.tap(find.byTooltip('Delete Card Week'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Delete');
    expect(admin.calls, ['change deal Card Week', 'delete deal d2']);
  });

  testWidgets('All deals without deals', (tester) async {
    final admin = repository()..allDeals = [];
    await openDeals(tester, admin, page: '/admin/deals');
    expect(find.text('No deals yet'), findsOneWidget);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('Deal pages fit on a small phone with text at $scale', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      // Overflowing text would fail the test by itself
      await openDeals(
        tester,
        repository(),
        size: const Size(320, 4000),
        page: '/admin/deals',
      );
      expect(find.text('Long Deal'), findsOneWidget);
      GoRouter.of(tester.element(find.byType(Scaffold).last)).pop();
      await tester.pumpAndSettle();
      await openDeals(tester, repository(), size: const Size(320, 4000));
      await tapText(tester, 'Add deal');
      await tapText(tester, 'Bank card');
      await tapText(tester, 'SB Special');
      await tapText(tester, 'Save deal');
      expect(find.text('Please enter the promo code'), findsOneWidget);
    });
  }
}
