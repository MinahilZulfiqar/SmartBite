import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/core/theme/app_theme.dart';
import 'package:smartbite/data/models/restaurant.dart';
import 'package:smartbite/data/repositories/restaurant_repository.dart';
import 'package:smartbite/main.dart';

/// Stands in for Supabase, so tests need no internet or keys.
class FakeRestaurantRepository implements RestaurantRepository {
  FakeRestaurantRepository(this.load);

  Future<List<Restaurant>> Function() load;

  @override
  Future<List<Restaurant>> getPublishedRestaurants() => load();
}

const sample = Restaurant(
  id: '1',
  name: 'Lahori Dera (Sample)',
  area: 'Fort Road',
);

/// The app with a fake repository. By default it has no restaurants.
Widget app([FakeRestaurantRepository? repository]) => ProviderScope(
  overrides: [
    restaurantRepositoryProvider.overrideWithValue(
      repository ?? FakeRestaurantRepository(() async => []),
    ),
  ],
  child: const SmartBiteApp(),
);

/// Finds a bottom tab by its label.
Finder tab(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

/// Home is longer than the test screen, so scroll until we can see the item.
Future<void> scrollTo(WidgetTester tester, Finder finder) => tester
    .scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);

void main() {
  testWidgets('App opens on Home with the SmartBite theme', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.text('What are you craving?'), findsOneWidget);
    for (final category in [
      'Desi',
      'Fast Food',
      'Continental',
      'Coffee Shops',
    ]) {
      expect(find.text(category), findsOneWidget);
    }

    final context = tester.element(find.text('SmartBite'));
    expect(Theme.of(context).colorScheme.primary, AppColors.primary);
  });

  testWidgets('Each bottom tab opens its own screen', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    const titles = {
      'Explore': 'Search and filters will appear here.',
      'Compare': 'Compare restaurants',
      'AI Assistant': 'SmartBite AI',
      'Profile': 'You are browsing as a guest',
      'Home': 'What are you craving?',
    };
    for (final MapEntry(key: label, value: title) in titles.entries) {
      await tester.tap(tab(label));
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget, reason: '$label tab');
    }
  });

  testWidgets('Explore button on Home opens the Explore tab', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    final button = find.widgetWithText(FilledButton, 'Explore restaurants');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.text('Search and filters will appear here.'), findsOneWidget);
  });

  testWidgets('Home shows loading, then the restaurant names', (tester) async {
    final answer = Completer<List<Restaurant>>();
    await tester.pumpWidget(app(FakeRestaurantRepository(() => answer.future)));
    await tester.pump();
    await scrollTo(tester, find.byType(CircularProgressIndicator));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    answer.complete([sample]);
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await scrollTo(tester, find.text(sample.name));
    expect(find.text(sample.area), findsOneWidget);
  });

  testWidgets('Home shows a message when there are no restaurants', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('No restaurants yet'));
    expect(find.text('Please check back soon.'), findsOneWidget);
  });

  testWidgets('Home shows an error, and Try again loads the list', (
    tester,
  ) async {
    final repository = FakeRestaurantRepository(
      () async => throw Exception('no internet'),
    );
    await tester.pumpWidget(app(repository));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Try again'));
    expect(find.text('Could not load restaurants'), findsOneWidget);

    repository.load = () async => [sample];
    await tester.ensureVisible(find.text('Try again'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Could not load restaurants'), findsNothing);
    await scrollTo(tester, find.text(sample.name));
  });

  testWidgets('Missing Supabase values show a help message', (tester) async {
    await tester.pumpWidget(const ConfigMissingApp());
    expect(find.text('Supabase is not set up'), findsOneWidget);
  });

  testWidgets('All tabs fit on a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      app(FakeRestaurantRepository(() async => [sample])),
    );
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text(sample.name));
    // The test fails by itself if anything overflows the screen.
    for (final label in ['Explore', 'Compare', 'AI Assistant', 'Profile']) {
      await tester.tap(tab(label));
      await tester.pumpAndSettle();
    }
  });
}
