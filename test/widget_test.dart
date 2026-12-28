import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/core/theme/app_theme.dart';
import 'package:smartbite/main.dart';

void main() {
  testWidgets('App opens with the SmartBite theme and categories', (
    tester,
  ) async {
    await tester.pumpWidget(const SmartBiteApp());

    expect(find.text('SmartBite'), findsOneWidget);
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

  testWidgets('Explore button shows a message', (tester) async {
    await tester.pumpWidget(const SmartBiteApp());

    await tester.tap(find.text('Explore restaurants'));
    await tester.pump();

    expect(find.text('Explore is coming soon'), findsOneWidget);
  });
}
