import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/data/models/menu.dart';
import 'package:smartbite/data/models/menu_draft.dart';

import 'fakes.dart';

/// As the function saves it: only what the AI knows.
MenuDraft scanned() => MenuDraft.fromJson({
  'id': 'd1',
  'image_path': 'dera/menu-1.jpg',
  'created_at': '2026-12-30T17:05:00Z',
  'draft_items': [
    {
      'section': 'BBQ',
      'name': 'Karahi',
      'description': 'With butter',
      'portion': 'half',
      'price': 1250,
    },
    {
      'section': '',
      'name': 'Lassi',
      'description': '',
      'portion': '',
      'price': 260,
    },
    {
      'section': 'BBQ',
      'name': 'Kabab',
      'description': '',
      'portion': 'serves_2',
      'price': null,
    },
  ],
});

late FakeAdminRepository admin;

Future<void> openDraft(
  WidgetTester tester, {
  String id = 'd1',
  Size size = const Size(400, 2200), // tall, so everything is on the screen
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    testApp(
      auth: FakeAuthRepository(loggedIn: true, isAdmin: true),
      admin: admin,
    ),
  );
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(Scaffold).last))
    ..go('/admin')
    ..push('/admin/restaurants/dera/menu')
    ..push('/admin/restaurants/dera/menu/drafts/$id');
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).first);
  await tester.pumpAndSettle();
}

DraftDish saved(String name) =>
    admin.savedDraft!.singleWhere((dish) => dish.name == name);

void main() {
  setUp(() {
    admin = FakeAdminRepository(() async => [])..drafts = [scanned()];
  });

  test('A scan without a portion is Full, and nothing is lost by saving', () {
    final dishes = scanned().dishes;
    expect(dishes.map((d) => d.portion), [
      Portion.half,
      Portion.full,
      Portion.serves2,
    ]);
    expect(dishes.map((d) => d.serves), [1, 1, 2]);
    expect(dishes.map((d) => d.id).toSet(), hasLength(3));
    expect(draftSections(dishes).keys, ['BBQ', '']);
    for (final dish in dishes) {
      final changed = dish.withCourse(Course.side).withIncluded(false);
      expect(DraftDish.fromJson(changed.toJson()).toJson(), changed.toJson());
    }
  });

  testWidgets('Shows the dishes and what is missing', (tester) async {
    await openDraft(tester);
    expect(find.text('3 of 3 dishes chosen'), findsOneWidget);
    expect(find.textContaining('3 still need'), findsOneWidget);
    expect(find.text('Half: Rs. 1,250'), findsOneWidget);
    expect(find.text('No section'), findsOneWidget);
    expect(find.text('Price not found'), findsOneWidget);
    expect(find.text('Choose a course'), findsNWidgets(3));
    expect(admin.calls, isEmpty); // looking changes nothing
  });

  testWidgets('One tap sets the course of one section', (tester) async {
    await openDraft(tester);
    await tapText(tester, 'Main'); // BBQ is the first section
    expect(saved('Karahi').course, Course.main);
    expect(saved('Kabab').course, Course.main);
    expect(saved('Lassi').course, isNull);
    expect(find.text('Main, for 2 people'), findsOneWidget);
  });

  testWidgets('A dish without a tick needs no work', (tester) async {
    await openDraft(tester);
    await tester.tap(find.byType(Checkbox).at(1)); // Kabab, without a price
    await tester.pumpAndSettle();
    expect(saved('Kabab').isIncluded, isFalse);
    expect(find.text('2 of 3 dishes chosen'), findsOneWidget);
    expect(find.text('Price not found'), findsNothing);
  });

  testWidgets('A dish can be corrected', (tester) async {
    await openDraft(tester);
    await tapText(tester, 'Kabab');
    expect(find.text('People served'), findsNothing); // "Serves 2" says it
    await tapText(tester, 'Save changes');
    expect(find.text('Please enter the price in rupees'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(1), 'Seekh Kabab');
    await tester.enterText(find.byType(TextFormField).at(2), '1,480');
    await tapText(tester, 'Full');
    await tapText(tester, 'Main');
    await tapText(tester, 'Save changes');
    final dish = saved('Seekh Kabab');
    expect(
      (dish.price, dish.portion, dish.course),
      (1480, Portion.full, Course.main),
    );
    expect(admin.savedDraft, hasLength(3));
    expect(find.text('Full: Rs. 1,480'), findsOneWidget);
  });

  testWidgets('Leaving a changed dish asks first', (tester) async {
    await openDraft(tester);
    await tapText(tester, 'Karahi');
    await tester.enterText(find.byType(TextFormField).at(1), 'Other');
    await tester.pump(); // the page notices the change
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapText(tester, 'Leave');
    expect(find.text('Karahi'), findsOneWidget);
    expect(admin.calls, isEmpty);
  });

  testWidgets('Quick taps are saved one after the other, the last one wins', (
    tester,
  ) async {
    final first = Completer<void>();
    var saves = 0;
    admin.onSaveDraft = () async {
      if (++saves == 1) await first.future;
    };
    await openDraft(tester);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byType(Checkbox).at(i));
      await tester.pump();
    }
    expect(saves, 1); // the others wait
    first.complete();
    await tester.pumpAndSettle();
    expect(saves, 2);
    expect(admin.savedDraft!.every((dish) => !dish.isIncluded), isTrue);
  });

  testWidgets('A change that was not saved stays, and can be tried again', (
    tester,
  ) async {
    await openDraft(tester);
    admin.error = Exception('no internet');
    await tapText(tester, 'Main');
    expect(find.text('Not saved. Try again'), findsOneWidget);
    expect(find.text('Main, for 1 person'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Leave without saving?'), findsOneWidget);
    await tapText(tester, 'Cancel');

    admin.error = null;
    await tapText(tester, 'Not saved. Try again');
    expect(saved('Karahi').course, Course.main);
    expect(find.text('Not saved. Try again'), findsNothing);
  });

  testWidgets('Delete asks first, then goes back to the menu', (tester) async {
    await openDraft(tester);
    await tester.tap(find.byTooltip('Delete draft'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Cancel');
    expect(admin.calls, isEmpty);
    await tester.tap(find.byTooltip('Delete draft'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Delete');
    expect(admin.calls, ['delete draft d1']);
    expect(find.text('Scan menu'), findsOneWidget);
    expect(find.text('Drafts to check'), findsNothing);
  });

  testWidgets('The menu photo opens from the draft and the form', (
    tester,
  ) async {
    await openDraft(tester);
    await tester.tap(find.byType(Image).first);
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tester.tap(find.byTooltip('Close photo'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Karahi');
    await tester.tap(find.byTooltip('Open the menu photo'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
  });

  testWidgets('A draft that is gone shows a message', (tester) async {
    await openDraft(tester, id: 'other');
    expect(find.text('This draft is gone'), findsOneWidget);
  });

  testWidgets('Fits on a small phone with large text', (tester) async {
    await openDraft(tester, size: const Size(320, 568), textScale: 2);
    await tester.drag(find.byType(ListView).last, const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
