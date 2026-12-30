import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart' show ImageSource;
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/core/utils/read_menu_text.dart';

import 'fakes.dart';

const menuText = 'Chicken Karahi 1250\nSeekh Kabab 480\nPlain Naan 40';

/// Opens the menu of a restaurant and taps "Scan menu".
Future<void> openScan(
  WidgetTester tester, {
  Future<String?> Function(ImageSource)? pick,
  Future<String> Function(String)? read,
}) async {
  await tester.pumpWidget(
    testApp(
      auth: FakeAuthRepository(loggedIn: true, isAdmin: true),
      pickMenuPhoto: pick ?? (_) async => 'menu.jpg',
      readMenuText: read,
    ),
  );
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(Scaffold).last))
    ..go('/admin')
    ..push('/admin/restaurants/dera/menu');
  await tester.pumpAndSettle();
  await tester.tap(find.text('Scan menu'));
  await tester.pumpAndSettle();
  expect(find.text('Scan a printed menu'), findsOneWidget);
}

Future<void> tapButton(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  test('Only letters and numbers count as text', () {
    expect(isTooLittleText(''), isTrue);
    expect(isTooLittleText('... --- ' * 20), isTrue);
    expect(isTooLittleText('a' * 29), isTrue);
    expect(isTooLittleText('a' * 30), isFalse);
    expect(isTooLittleText(menuText), isFalse);
  });

  testWidgets('Camera and gallery both show the text of the photo', (
    tester,
  ) async {
    final sources = <ImageSource>[];
    final paths = <String>[];
    await openScan(
      tester,
      pick: (source) async {
        sources.add(source);
        return 'menu.jpg';
      },
      read: (path) async {
        paths.add(path);
        return menuText;
      },
    );
    await tapButton(tester, 'Take photo');
    expect(find.text(menuText), findsOneWidget);
    await tapButton(tester, 'Choose photo');
    expect(find.text(menuText), findsOneWidget);
    expect(sources, [ImageSource.camera, ImageSource.gallery]);
    expect(paths, ['menu.jpg', 'menu.jpg']);
  });

  testWidgets('Asks for a clearer photo when there is little text', (
    tester,
  ) async {
    await openScan(tester, read: (_) async => 'Naan 40');
    await tapButton(tester, 'Take photo');
    expect(find.text('Please use a clearer photo'), findsOneWidget);
    expect(find.text('Naan 40'), findsNothing);
  });

  testWidgets('Going back without a photo keeps the old text', (tester) async {
    String? path = 'menu.jpg';
    await openScan(
      tester,
      pick: (_) async => path,
      read: (_) async => menuText,
    );
    await tapButton(tester, 'Choose photo');
    path = null;
    await tapButton(tester, 'Choose photo');
    expect(find.text(menuText), findsOneWidget);
  });

  testWidgets('A photo that fails shows a message, and a new try works', (
    tester,
  ) async {
    var fails = true;
    await openScan(
      tester,
      read: (_) async => fails ? throw Exception('broken') : menuText,
    );
    await tapButton(tester, 'Choose photo');
    expect(find.text('Could not read this photo'), findsOneWidget);
    fails = false;
    await tapButton(tester, 'Choose photo');
    expect(find.text(menuText), findsOneWidget);
  });

  testWidgets('Buttons are off while reading, and leaving is safe', (
    tester,
  ) async {
    final reading = Completer<String>();
    await openScan(tester, read: (_) => reading.future);
    await tester.tap(find.text('Take photo'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    final button = find.ancestor(
      of: find.text('Choose photo'),
      matching: find.byWidgetPredicate((widget) => widget is ButtonStyleButton),
    );
    expect(tester.widget<ButtonStyleButton>(button).enabled, isFalse);

    await tester.pageBack();
    await tester.pumpAndSettle();
    reading.complete(menuText);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
