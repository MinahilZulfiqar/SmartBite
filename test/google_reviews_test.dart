import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/data/models/restaurant.dart';

import 'fakes.dart';

Future<void> openPage(
  WidgetTester tester, {
  bool isSample = false,
  bool hasInternet = true,
  List<Uri>? opened,
}) async {
  await tester.pumpWidget(
    testApp(
      hasInternet: hasInternet,
      openLink: (link) async {
        opened?.add(link);
        return true;
      },
      restaurants: FakeRestaurantRepository(
        () async => [
          Restaurant(
            id: 'a',
            name: 'Johnny & Jugnu',
            category: Category.fastFood,
            area: 'Gulberg',
            isSample: isSample,
          ),
        ],
      ),
    ),
  );
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(Scaffold).last)).push('/restaurant/a');
  await tester.pumpAndSettle();
}

final button = find.text('See reviews on Google');

void main() {
  testWidgets('Searches the name, area and Lahore on Google Maps', (
    tester,
  ) async {
    final opened = <Uri>[];
    await openPage(tester, opened: opened);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(opened.single.host, 'www.google.com');
    expect(opened.single.path, '/maps/search/');
    // The "&" in the name must not break the link
    expect(opened.single.queryParameters, {
      'api': '1',
      'query': 'Johnny & Jugnu Gulberg Lahore',
    });
  });

  testWidgets('Offline it shows a message and opens nothing', (tester) async {
    final opened = <Uri>[];
    await openPage(tester, opened: opened, hasInternet: false);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.textContaining("You're offline"), findsOneWidget);
    expect(opened, isEmpty);
  });

  testWidgets('Hidden for a sample restaurant', (tester) async {
    await openPage(tester, isSample: true);
    expect(find.text('Johnny & Jugnu'), findsOneWidget);
    expect(button, findsNothing);
  });
}
