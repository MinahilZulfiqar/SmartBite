import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart' show ImageSource, XFile;
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/core/utils/read_menu_text.dart';
import 'package:smartbite/data/models/menu.dart';
import 'package:smartbite/data/models/menu_draft.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show FunctionException;

import 'fakes.dart';

const menuText = 'Chicken Karahi 1250\nSeekh Kabab 480\nPlain Naan 40';

final jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3, 4]);
XFile photoOf(Uint8List bytes) => XFile.fromData(bytes, path: 'menu.jpg');

const draft = MenuDraft(
  id: 'd1',
  dishes: [
    DraftDish(
      name: 'Karahi',
      section: 'BBQ',
      description: 'With butter',
      portion: Portion.half,
      price: 1250,
    ),
    DraftDish(name: 'Plain Naan', price: 40),
    DraftDish(name: 'Seekh Kabab', section: 'BBQ'), // price could not be read
  ],
);

/// Opens the menu of a restaurant and taps "Scan menu".
Future<void> openScan(
  WidgetTester tester, {
  Future<XFile?> Function(ImageSource)? pick,
  Future<String> Function(String)? read,
  FakeAdminRepository? admin,
}) async {
  await tester.pumpWidget(
    testApp(
      auth: FakeAuthRepository(loggedIn: true, isAdmin: true),
      admin: admin,
      pickMenuPhoto: pick ?? (_) async => photoOf(jpeg),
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
        return photoOf(jpeg);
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
    XFile? photo = photoOf(jpeg);
    await openScan(
      tester,
      pick: (_) async => photo,
      read: (_) async => menuText,
    );
    await tapButton(tester, 'Choose photo');
    photo = null;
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

  testWidgets('Find the dishes sends the photo and shows the draft', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final admin = FakeAdminRepository(() async => []);
    final answer = Completer<MenuDraft>();
    admin.onScan = () => answer.future;
    await openScan(tester, read: (_) async => menuText, admin: admin);
    await tapButton(tester, 'Choose photo');
    expect(admin.calls, isEmpty); // nothing is sent before the tap

    await tester.tap(find.text('Find the dishes'));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('up to a minute and a half'), findsOneWidget);
    answer.complete(draft);
    await tester.pumpAndSettle();
    expect(admin.calls, ['scan dera image/jpeg $menuText']);
    expect(find.text('3 dishes found'), findsOneWidget);
    expect(find.text('BBQ'), findsOneWidget); // one heading for both dishes
    expect(find.text('No section'), findsOneWidget);
    expect(find.text('Half: Rs. 1,250'), findsOneWidget);
    expect(find.text('Rs. 40'), findsOneWidget);
    expect(find.text('Price not found'), findsOneWidget);
    expect(find.text('With butter'), findsOneWidget);

    // Another photo starts again with its own text
    await tapButton(tester, 'Choose photo');
    expect(find.text('3 dishes found'), findsNothing);
    expect(find.text(menuText), findsOneWidget);
  });

  testWidgets('After an error the text stays, and a new try works', (
    tester,
  ) async {
    final admin = FakeAdminRepository(() async => []);
    Object? error = const FunctionException(
      status: 503,
      details: {'error': 'ai_unavailable'},
    );
    admin.onScan = () async => error == null ? draft : throw error;
    await openScan(tester, read: (_) async => menuText, admin: admin);
    await tapButton(tester, 'Choose photo');
    await tapButton(tester, 'Find the dishes');
    expect(find.textContaining('Both AI services are busy'), findsOneWidget);
    expect(find.text(menuText), findsOneWidget);

    error = Exception('no internet');
    await tapButton(tester, 'Find the dishes');
    expect(find.textContaining('You need internet'), findsOneWidget);

    error = null;
    await tapButton(tester, 'Find the dishes');
    expect(find.text('3 dishes found'), findsOneWidget);
  });

  testWidgets('A file that is not a photo is not sent', (tester) async {
    final admin = FakeAdminRepository(() async => []);
    await openScan(
      tester,
      pick: (_) async =>
          photoOf(Uint8List.fromList('%PDF-1.7 hello'.codeUnits)),
      read: (_) async => menuText,
      admin: admin,
    );
    await tapButton(tester, 'Choose photo');
    await tapButton(tester, 'Find the dishes');
    expect(find.textContaining('JPEG, PNG or WebP'), findsOneWidget);
    expect(admin.calls, isEmpty);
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
