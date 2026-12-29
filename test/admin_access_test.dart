import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/core/router/app_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthChangeEvent;

import 'admin_deals_test.dart' as deals;
import 'admin_menu_test.dart' as menu;
import 'admin_restaurants_test.dart' as restaurants;
import 'fakes.dart';

// Who can open the admin pages, and what happens to a form that is not saved.

/// Every admin address. Add new admin pages here.
final adminPages = [
  AppRoutes.admin,
  AppRoutes.adminRestaurants,
  AppRoutes.adminAllDeals,
  AppRoutes.adminNewRestaurant,
  AppRoutes.adminRestaurant('dera'),
  AppRoutes.adminEditRestaurant('dera'),
  AppRoutes.adminMenu('dera'),
  AppRoutes.adminNewDish('dera'),
  AppRoutes.adminDish('dera', 'k1'),
  AppRoutes.adminDeals('dera'),
  AppRoutes.adminNewDeal('dera'),
  AppRoutes.adminDeal('dera', 'd1'),
];

FakeAdminRepository repository() => restaurants.repository()
  ..menu = menu.deraMenu()
  ..deals = deals.someDeals()
  ..allDeals = deals.repository().allDeals;

Future<GoRouter> open(
  WidgetTester tester, {
  required FakeAuthRepository auth,
  FakeAdminRepository? admin,
}) async {
  tester.view.physicalSize = const Size(400, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(testApp(auth: auth, admin: admin ?? repository()));
  await tester.pumpAndSettle();
  return GoRouter.of(tester.element(find.byType(Scaffold).last));
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

const question = 'Leave without saving?';

void main() {
  testWidgets('A guest is sent to the admin login from every page', (
    tester,
  ) async {
    final admin = repository();
    final router = await open(tester, auth: FakeAuthRepository(), admin: admin);
    for (final page in adminPages) {
      router.go(page);
      await tester.pumpAndSettle();
      expect(find.text('Administrator Login'), findsOneWidget, reason: page);
      router.go(AppRoutes.login);
      await tester.pumpAndSettle();
    }
    expect(admin.loads, 0); // nothing was even asked for
  });

  testWidgets('A normal user sees "Administrators only" on every page', (
    tester,
  ) async {
    final admin = repository();
    final router = await open(
      tester,
      auth: FakeAuthRepository(loggedIn: true),
      admin: admin,
    );
    for (final page in adminPages) {
      router.go(page);
      await tester.pumpAndSettle();
      expect(find.text('Administrators only'), findsOneWidget, reason: page);
      expect(find.byType(TextField), findsNothing, reason: page);
      await tapText(tester, 'Go to Home');
    }
    expect(admin.loads, 0);
  });

  testWidgets('An admin can open every page', (tester) async {
    final router = await open(
      tester,
      auth: FakeAuthRepository(loggedIn: true, isAdmin: true),
    );
    for (final page in adminPages) {
      router.go(page);
      await tester.pumpAndSettle();
      expect(find.text('Administrators only'), findsNothing, reason: page);
      expect(find.text('Try again'), findsNothing, reason: page);
      expect(find.textContaining('is gone'), findsNothing, reason: page);
    }
  });

  // Each form, with a field to type in
  for (final (page, hint) in [
    (AppRoutes.adminNewRestaurant, null),
    (AppRoutes.adminEditRestaurant('dera'), null),
    (AppRoutes.adminNewDish('dera'), 'For example Chicken Karahi'),
    (AppRoutes.adminDish('dera', 'k1'), 'For example Chicken Karahi'),
    (AppRoutes.adminNewDeal('dera'), 'For example Weekday Dinner Deal'),
    (AppRoutes.adminDeal('dera', 'd1'), 'For example Weekday Dinner Deal'),
  ]) {
    testWidgets('Leaving asks only after a change: $page', (tester) async {
      final auth = FakeAuthRepository(loggedIn: true, isAdmin: true);
      final router = await open(tester, auth: auth);
      router.go(AppRoutes.admin);
      await tester.pumpAndSettle();

      // Without a change the back button just works
      router.push(page);
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(question), findsNothing);
      expect(find.byType(TextFormField), findsNothing);

      router.push(page);
      await tester.pumpAndSettle();
      final field = hint == null
          ? find.byType(TextFormField).first
          : find.widgetWithText(TextFormField, hint);
      await tester.enterText(field, 'My new text');
      // Supabase renews the login every hour. That must not clear the form.
      auth.controller.add(AuthChangeEvent.tokenRefreshed);
      await tester.pumpAndSettle();
      expect(find.text('My new text'), findsOneWidget);

      await tester.binding.handlePopRoute(); // the phone's back button
      await tester.pumpAndSettle();
      expect(find.text(question), findsOneWidget);
      await tapText(tester, 'Cancel');
      expect(find.text('My new text'), findsOneWidget); // nothing is lost

      await tester.tap(find.byType(BackButton)); // the arrow at the top
      await tester.pumpAndSettle();
      expect(find.text(question), findsOneWidget);
      await tapText(tester, 'Leave');
      expect(find.byType(TextFormField), findsNothing);
    });
  }

  testWidgets('The link form also asks, with Cancel and with back', (
    tester,
  ) async {
    final admin = repository();
    final router = await open(
      tester,
      auth: FakeAuthRepository(loggedIn: true, isAdmin: true),
      admin: admin,
    );
    router.go(AppRoutes.adminRestaurant('dera'));
    await tester.pumpAndSettle();

    await tapText(tester, 'Add link');
    await tapText(tester, 'Cancel'); // nothing typed, so no question
    expect(find.byType(AlertDialog), findsNothing);

    await tapText(tester, 'Add link');
    final link = find.widgetWithText(TextFormField, 'https://…');
    await tester.enterText(link, 'dera.pk');
    await tapText(tester, 'Cancel');
    expect(find.text(question), findsOneWidget);
    await tapText(tester, 'Cancel'); // stay in the form
    expect(find.text('dera.pk'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(question), findsOneWidget);
    await tapText(tester, 'Leave');
    expect(find.byType(AlertDialog), findsNothing);
    expect(admin.calls, isEmpty);
  });
}
