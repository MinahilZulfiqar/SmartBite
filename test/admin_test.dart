import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/core/theme/app_theme.dart';
import 'package:smartbite/data/models/admin_restaurant.dart';
import 'package:smartbite/data/models/restaurant.dart';
import 'package:smartbite/features/admin/widgets/total_card.dart';

import 'fakes.dart';

AdminRestaurant place(String name, {bool isPublished = true}) =>
    AdminRestaurant(
      id: name,
      name: name,
      category: Category.desi,
      area: 'Gulberg',
      isPublished: isPublished,
    );

/// 5 restaurants: 3 published and 2 drafts.
FakeAdminRepository fiveRestaurants() => FakeAdminRepository(
  () async => [
    place('Newest Draft', isPublished: false),
    place('Karahi House'),
    place('Cafe One'),
    place('Second Draft', isPublished: false),
    place('Oldest Place'),
  ],
);

Future<void> openApp(
  WidgetTester tester, {
  required FakeAuthRepository auth,
  FakeAdminRepository? admin,
  Size size = const Size(400, 1000),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    testApp(auth: auth, admin: admin ?? fiveRestaurants()),
  );
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

/// Opens a page by its address, like a link would.
Future<void> goTo(WidgetTester tester, String address) async {
  GoRouter.of(tester.element(find.byType(Scaffold).last)).go(address);
  await tester.pumpAndSettle();
}

Future<void> logInAsAdmin(WidgetTester tester) async {
  await tapText(tester, 'Log in here');
  expect(find.text('Administrator Login'), findsOneWidget);
  // With large text the fields start below the screen, so scroll first
  await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
  await tester.pumpAndSettle();
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.first, 'ayesha@example.com');
  await tester.enterText(fields.last, 'secret123');
  await tapText(tester, 'Log in as Administrator');
}

/// The number on the card with this label.
Finder total(String label, int number) => find.descendant(
  of: find.widgetWithText(TotalCard, label),
  matching: find.text('$number'),
);

void main() {
  testWidgets('Admin login opens the dashboard with real totals', (
    tester,
  ) async {
    final auth = FakeAuthRepository(isAdmin: true);
    await openApp(tester, auth: auth);
    await logInAsAdmin(tester);

    expect(auth.calls, ['logIn ayesha@example.com secret123']);
    expect(find.text('Welcome back, Ayesha Khan'), findsOneWidget);
    expect(total('All restaurants', 5), findsOneWidget);
    expect(total('Published', 3), findsOneWidget);
    expect(total('Draft', 2), findsOneWidget);
    // The newest four, not all five
    expect(find.text('Newest Draft'), findsOneWidget);
    expect(find.text('Oldest Place'), findsNothing);
    // The status is on the right side of the card, next to the name
    expect(tester.getTopRight(find.text('Published').last).dx, 360);

    final bar = tester.element(find.text('Dashboard'));
    expect(Theme.of(bar).appBarTheme.backgroundColor, AppColors.adminNavy);
  });

  testWidgets('A normal user cannot get in through the admin login', (
    tester,
  ) async {
    final admin = fiveRestaurants();
    await openApp(tester, auth: FakeAuthRepository(), admin: admin);
    await logInAsAdmin(tester);

    expect(find.text('Administrators only'), findsOneWidget);
    expect(find.text('Dashboard'), findsNothing);
    expect(admin.loads, 0); // the list was not even asked for

    await tapText(tester, 'Go to Home');
    expect(find.text('What are you craving?'), findsOneWidget);
  });

  testWidgets('Opening the admin address directly is also blocked', (
    tester,
  ) async {
    final admin = fiveRestaurants();
    final auth = FakeAuthRepository();
    await openApp(tester, auth: auth, admin: admin);
    await goTo(tester, '/admin');
    expect(find.text('Administrator Login'), findsOneWidget); // guest

    await tapText(tester, 'Back to user login');
    await auth.logIn(email: 'a', password: 'b');
    await tester.pumpAndSettle();
    await goTo(tester, '/admin');
    expect(find.text('Administrators only'), findsOneWidget); // user
    expect(admin.loads, 0);
  });

  testWidgets('Only admins see Platform administration in Profile', (
    tester,
  ) async {
    await openApp(tester, auth: FakeAuthRepository(loggedIn: true));
    await tapText(tester, 'Profile');
    expect(find.text('Ayesha Khan'), findsOneWidget);
    expect(find.text('Platform administration'), findsNothing);
  });

  testWidgets('Guests do not see Platform administration', (tester) async {
    await openApp(tester, auth: FakeAuthRepository());
    await tapText(tester, 'Continue as guest');
    await tapText(tester, 'Profile');
    expect(find.text('Platform administration'), findsNothing);
  });

  testWidgets('Admin opens it from Profile, and the back button returns', (
    tester,
  ) async {
    final admin = fiveRestaurants();
    await openApp(
      tester,
      auth: FakeAuthRepository(loggedIn: true, isAdmin: true),
      admin: admin,
    );
    await tapText(tester, 'Profile');
    await tapText(tester, 'Platform administration');
    expect(total('All restaurants', 5), findsOneWidget);

    await tester.binding.handlePopRoute(); // the phone's back button
    await tester.pumpAndSettle();
    expect(find.text('Platform administration'), findsOneWidget);

    // Opening it again asks for new numbers
    await tapText(tester, 'Platform administration');
    expect(admin.loads, 2);

    await tester.tap(find.byTooltip('Admin menu'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Back to the app');
    expect(find.text('What are you craving?'), findsOneWidget);
  });

  testWidgets('Log out from the admin menu closes the admin area', (
    tester,
  ) async {
    final auth = FakeAuthRepository(loggedIn: true, isAdmin: true);
    await openApp(tester, auth: auth);
    await tapText(tester, 'Profile');
    await tapText(tester, 'Platform administration');
    await tester.tap(find.byTooltip('Admin menu'));
    await tester.pumpAndSettle();
    // Dark, because the menu is white
    expect(
      tester.widget<Icon>(find.byIcon(Icons.logout).last).color,
      AppColors.textDark,
    );
    await tapText(tester, 'Log out');

    expect(auth.userId, isNull);
    expect(find.text('Continue as guest'), findsOneWidget);
    await goTo(tester, '/admin');
    expect(find.text('Administrator Login'), findsOneWidget);
  });

  testWidgets('The phone back button on the admin login returns to login', (
    tester,
  ) async {
    await openApp(tester, auth: FakeAuthRepository());
    await tapText(tester, 'Log in here');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Continue as guest'), findsOneWidget);
  });

  testWidgets('Without internet nobody gets in, and Try again works', (
    tester,
  ) async {
    final auth = FakeAuthRepository(loggedIn: true, isAdmin: true)
      ..profileError = Exception('no internet');
    final admin = FakeAdminRepository(() async => throw Exception('offline'));
    await openApp(tester, auth: auth, admin: admin);
    await goTo(tester, '/admin');
    expect(find.text('Could not check your account'), findsOneWidget);
    expect(find.textContaining('admin area needs internet'), findsOneWidget);
    expect(admin.loads, 0);

    auth.profileError = null;
    await tapText(tester, 'Try again');
    expect(find.text('Could not load the numbers'), findsOneWidget);

    admin.load = () async => [place('Cafe One')];
    await tapText(tester, 'Try again');
    expect(total('All restaurants', 1), findsOneWidget);
    expect(total('Draft', 0), findsOneWidget);

    // A failed refresh keeps the old numbers and says so
    admin.load = () async => throw Exception('offline');
    await tester.fling(
      find.text('All restaurants'),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Could not refresh. Showing the last loaded data.'),
      findsOneWidget,
    );
    expect(total('All restaurants', 1), findsOneWidget);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('Admin pages fit on a small phone with text at $scale', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await openApp(
        tester,
        auth: FakeAuthRepository(isAdmin: true),
        size: const Size(320, 568),
      );
      // Overflowing text would fail the test by itself
      await logInAsAdmin(tester);
      await tester.drag(find.byType(ListView).last, const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(find.text('Newest Draft'), findsOneWidget);
    });
  }
}
