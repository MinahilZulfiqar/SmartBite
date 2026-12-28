import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/core/theme/app_theme.dart';
import 'package:smartbite/main.dart';

const app = ProviderScope(child: SmartBiteApp());

/// Finds a bottom tab by its label.
Finder tab(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

void main() {
  testWidgets('App opens on Home with the SmartBite theme', (tester) async {
    await tester.pumpWidget(app);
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
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    const titles = {
      'Explore': 'Explore restaurants',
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
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Explore restaurants'));
    await tester.pumpAndSettle();

    expect(find.text('No restaurants yet'), findsOneWidget);
  });

  testWidgets('All tabs fit on a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    // The test fails by itself if anything overflows the screen.
    for (final label in ['Explore', 'Compare', 'AI Assistant', 'Profile']) {
      await tester.tap(tab(label));
      await tester.pumpAndSettle();
    }
  });
}
