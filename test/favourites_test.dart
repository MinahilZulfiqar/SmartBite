import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/core/widgets/restaurant_card.dart';
import 'package:smartbite/data/models/restaurant.dart';

import 'fakes.dart';

Restaurant place(String id, String name) =>
    Restaurant(id: id, name: name, category: Category.desi, area: 'Gulberg');

final places = [place('a', 'Dera'), place('b', 'Bean')];

late FakeFavouritesRepository favourites;
late FakeSavedFavourites phone;
late FakeAuthRepository auth;

Future<void> openApp(
  WidgetTester tester, {
  Size size = const Size(400, 1200),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    testApp(
      auth: auth,
      favourites: favourites,
      savedFavourites: phone,
      restaurants: FakeRestaurantRepository(() async => places),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder addHeart(String name) => find.byTooltip('Add $name to favourites');
Finder removeHeart(String name) =>
    find.byTooltip('Remove $name from favourites');

Future<void> openPage(WidgetTester tester, String path) async {
  GoRouter.of(tester.element(find.byType(Scaffold).last)).push(path);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    favourites = FakeFavouritesRepository();
    phone = FakeSavedFavourites();
    auth = FakeAuthRepository(loggedIn: true);
  });

  testWidgets('The heart changes at once, before it is saved', (tester) async {
    final saving = Completer<void>();
    favourites.onSave = () => saving.future;
    await openApp(tester);
    await tapOn(tester, find.text('Explore'));

    await tapOn(tester, addHeart('Dera'));
    expect(removeHeart('Dera'), findsOneWidget);
    await tapOn(tester, removeHeart('Dera')); // too early, so it is ignored
    expect(favourites.calls, ['add a']);
    saving.complete();
    await tester.pumpAndSettle();
    expect(phone.data?.ids, {'a'});

    // Every page shows the same heart, and it can be removed there
    await tapOn(tester, find.widgetWithText(RestaurantCard, 'Dera'));
    await tapOn(tester, removeHeart('Dera'));
    expect(favourites.calls, ['add a', 'remove a']);
    expect(addHeart('Dera'), findsOneWidget);
    expect(phone.data?.ids, isEmpty);
  });

  testWidgets('When saving fails, the heart goes back with a message', (
    tester,
  ) async {
    favourites.ids = {'b'};
    favourites.onSave = () async => throw Exception('no internet');
    await openApp(tester);
    await tapOn(tester, find.text('Explore'));

    await tapOn(tester, addHeart('Dera'));
    expect(addHeart('Dera'), findsOneWidget);
    expect(find.textContaining('Could not save Dera'), findsOneWidget);
    await tapOn(tester, removeHeart('Bean'));
    expect(removeHeart('Bean'), findsOneWidget);
    expect(find.textContaining('Could not remove Bean'), findsOneWidget);

    favourites.onSave = () async {}; // and a new try works
    await tapOn(tester, addHeart('Dera'));
    expect(removeHeart('Dera'), findsOneWidget);
  });

  testWidgets('A heart that is tapped during loading is not lost', (
    tester,
  ) async {
    final loading = Completer<void>();
    favourites.onLoad = () => loading.future;
    await openApp(tester);
    await tapOn(tester, find.text('Explore'));
    await tapOn(tester, addHeart('Dera'));
    loading.complete(); // this answer does not have the new favourite yet
    await tester.pumpAndSettle();
    expect(removeHeart('Dera'), findsOneWidget);
  });

  testWidgets('The Favourites page opens from Profile', (tester) async {
    // "gone" is a restaurant that is not published any more
    favourites.ids = {'b', 'gone', 'a'};
    await openApp(tester);
    await tapOn(tester, find.text('Profile'));
    await tapOn(tester, find.text('Favourites'));
    final names = tester
        .widgetList<RestaurantCard>(find.byType(RestaurantCard))
        .map((card) => card.restaurant.name);
    expect(names, ['Bean', 'Dera']);

    await tapOn(tester, removeHeart('Bean'));
    expect(find.byType(RestaurantCard), findsOneWidget);
    await tapOn(tester, removeHeart('Dera'));
    expect(find.text('No favourites yet'), findsOneWidget);
  });

  testWidgets('If favourites cannot load, people can try again', (
    tester,
  ) async {
    favourites
      ..ids = {'a'}
      ..onLoad = () async => throw Exception('no internet');
    await openApp(tester);
    await openPage(tester, '/favourites');
    expect(find.text('Could not load your favourites'), findsOneWidget);
    favourites.onLoad = () async {};
    await tapOn(tester, find.text('Try again'));
    expect(removeHeart('Dera'), findsOneWidget);
  });

  group('Guests', () {
    setUp(() => auth = FakeAuthRepository());

    Future<void> openRestaurantAsGuest(WidgetTester tester) async {
      await openApp(tester);
      await tapOn(tester, find.text('Continue as guest'));
      await tapOn(tester, find.text('Explore'));
      await tapOn(tester, find.widgetWithText(RestaurantCard, 'Dera'));
      await tapOn(tester, addHeart('Dera'));
      expect(find.text('Log in to save favourites'), findsOneWidget);
    }

    Future<void> expectSamePlace(WidgetTester tester) async {
      expect(find.text('Reported availability'), findsOneWidget);
      await tester.tap(find.byType(BackButton)); // Explore is still under it
      await tester.pumpAndSettle();
      expect(find.text('Explore restaurants'), findsOneWidget);
    }

    testWidgets('come back to the same place after the login', (tester) async {
      favourites.ids = {'b'};
      await openRestaurantAsGuest(tester);
      await tapOn(tester, find.widgetWithText(FilledButton, 'Log in'));
      await tester.enterText(find.byType(TextFormField).first, 'a@example.com');
      await tester.enterText(find.byType(TextFormField).last, 'secret123');
      await tapOn(tester, find.text('Log In'));
      await expectSamePlace(tester);
      expect(removeHeart('Bean'), findsOneWidget); // now my own hearts
      expect(favourites.calls, isEmpty);
    });

    testWidgets('also come back when they log in from the sign up page', (
      tester,
    ) async {
      await openRestaurantAsGuest(tester);
      await tapOn(tester, find.widgetWithText(FilledButton, 'Log in'));
      await tapOn(tester, find.text('Sign up'));
      await auth.logIn(email: 'a', password: 'b'); // the link in the email
      await tester.pumpAndSettle();
      await expectSamePlace(tester);
    });

    testWidgets('can go back without a login', (tester) async {
      await openRestaurantAsGuest(tester);
      await tapOn(tester, find.text('Not now'));
      await tapOn(tester, addHeart('Dera'));
      await tapOn(tester, find.widgetWithText(FilledButton, 'Log in'));
      await tapOn(tester, find.text('Sign up'));
      await tapOn(tester, find.text('Log in')); // back to the login page
      await tapOn(tester, find.text('Continue as guest'));
      await expectSamePlace(tester);
    });
  });

  // OFFLINE start
  testWidgets('Saved favourites show offline', (tester) async {
    phone.data = (userId: '1', ids: {'b'});
    favourites.onLoad = () async => throw Exception('no internet');
    await openApp(tester);
    await openPage(tester, '/favourites');
    expect(find.text('Bean'), findsOneWidget);
    expect(find.byType(RestaurantCard), findsOneWidget);
  });

  testWidgets('A logout clears the hearts and the phone', (tester) async {
    favourites.ids = {'a'};
    await openApp(tester);
    expect(phone.data?.ids, {'a'});
    await tapOn(tester, find.text('Profile'));
    await tapOn(tester, find.text('Log out'));
    expect(phone.data, isNull);
    await tapOn(tester, find.text('Explore'));
    expect(addHeart('Dera'), findsOneWidget);
  });

  testWidgets('A save that ends after the logout keeps nothing', (
    tester,
  ) async {
    final saving = Completer<void>();
    favourites.onSave = () => saving.future;
    await openApp(tester);
    await tapOn(tester, find.text('Explore'));
    await tapOn(tester, addHeart('Dera'));
    await tapOn(tester, find.text('Profile'));
    await tapOn(tester, find.text('Log out'));
    saving.complete();
    await tester.pumpAndSettle();
    expect(phone.data, isNull);
  });
  // OFFLINE end

  testWidgets('Fits on a small phone with large text', (tester) async {
    favourites.ids = {'a'};
    await openApp(tester, size: const Size(320, 568), textScale: 2);
    await openPage(tester, '/favourites');
    expect(find.byType(RestaurantCard), findsOneWidget);
    await openPage(tester, '/restaurant/a');
    expect(tester.takeException(), isNull);
  });
}
