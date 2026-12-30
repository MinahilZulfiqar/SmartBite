import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/data/models/admin_menu.dart';
import 'package:smartbite/data/models/draft_plan.dart';
import 'package:smartbite/data/models/menu.dart';
import 'package:smartbite/data/models/menu_draft.dart';
import 'package:smartbite/data/models/restaurant.dart' show Category;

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

/// A menu with one row for each (name, section, portion, price).
AdminMenu menuWith(List<(String, String?, Portion, int)> rows) => AdminMenu(
  restaurantName: 'Lahori Dera',
  category: Category.desi,
  menuIds: const ['m1'],
  dishes: [
    for (final (name, section, portion, price) in rows)
      AdminDish(
        menuId: 'm1',
        items: [
          MenuItem(
            id: 'old $name $section',
            name: name,
            section: section,
            portion: portion,
            price: price,
            course: Course.main,
            serves: 3,
            description: 'Old text',
            imageUrl: 'photo.jpg',
            priceVerifiedAt: DateTime(2026, 12),
            isAvailable: false,
          ),
        ],
      ),
  ],
);

DraftDish dish(
  String id,
  String name, {
  String section = 'BBQ',
  Portion portion = Portion.full,
  int? price = 500,
  Course? course = Course.side,
}) => DraftDish(
  id: id,
  name: name,
  section: section,
  portion: portion,
  price: price,
  course: course,
  description: 'New text',
);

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

  test('A new dish gets the spelling of the section on the menu', () {
    final plan = DraftPlan([
      dish('1', 'Kabab', section: 'bbq'),
    ], menuWith([('Karahi', 'BBQ', Portion.full, 900)]));
    final (:menuId, :item) = plan.rows.single;
    expect((menuId, item.id, item.section), ('m1', '1', 'BBQ'));
    expect((item.course, item.price), (Course.side, 500));
    expect(item.priceVerifiedAt, isNull);
    expect((plan.newDishes, plan.newPrices), (1, 0));
  });

  test('The same dish and price is not added again', () {
    final plan = DraftPlan([
      dish('1', 'KARAHI ', course: null),
    ], menuWith([('Karahi', 'BBQ', Portion.full, 500)]));
    expect(plan.lines.single.isDone, isTrue);
    expect(plan.rows, isEmpty);
    expect(plan.missing, 0); // it needs no course
  });

  test('Another price changes only the price and its check date', () {
    final menu = menuWith([('Karahi', 'BBQ', Portion.full, 900)]);
    final old = menu.items.single;
    final plan = DraftPlan([dish('1', 'karahi', course: null)], menu);
    expect(plan.missing, 0); // the menu has the course
    expect(plan.rows.single.item.toJson(menuId: 'm1'), {
      ...old.toJson(menuId: 'm1'),
      'price': 500,
      'price_verified_at': null,
    });
    expect((plan.newDishes, plan.newPrices), (0, 1));
  });

  test('A new portion joins the dish on the menu', () {
    final plan = DraftPlan([
      dish('1', 'karahi', section: 'bbq', portion: Portion.half),
    ], menuWith([('Karahi', 'BBQ', Portion.full, 900)]));
    final item = plan.rows.single.item;
    expect((item.id, item.name, item.section), ('1', 'Karahi', 'BBQ'));
    expect((item.portion, item.imageUrl), (Portion.half, 'photo.jpg'));
    expect(item.isAvailable, isTrue);
  });

  test('Another section matches only when there is nothing to guess', () {
    DraftLine lineOf(List<DraftDish> dishes, AdminMenu menu) =>
        DraftPlan(dishes, menu).lines.first;
    final burger = dish('1', 'Single', section: 'The smash zone');
    final one = menuWith([('Single', 'Burgers', Portion.full, 780)]);
    expect(lineOf([burger], one).onMenu, isNotNull);
    final coffee = dish('2', 'Single', section: 'Coffee');
    expect(lineOf([burger, coffee], one).onMenu, isNull);
    final two = menuWith([
      ('Single', 'Burgers', Portion.full, 780),
      ('Single', 'Coffee', Portion.full, 300),
    ]);
    expect(lineOf([burger], two).onMenu, isNull);
  });

  test('The same dish twice in the draft must be corrected first', () {
    final menu = menuWith([]);
    final twice = [dish('1', 'Wings'), dish('2', 'wings', price: 900)];
    expect(DraftPlan(twice, menu).missing, 2);
    expect(
      DraftPlan([twice.first, twice.last.withIncluded(false)], menu).missing,
      0,
    );
  });

  testWidgets('Adds the chosen dishes after a question', (tester) async {
    admin.menu = menuWith([
      ('Karahi', 'BBQ', Portion.half, 1100),
      ('Lassi', 'Drinks', Portion.full, 260),
    ]);
    await openDraft(tester);
    expect(find.text('On the menu: Rs. 1,100 → Rs. 1,250'), findsOneWidget);
    expect(find.text('Already on the menu in "Drinks"'), findsOneWidget);
    expect(find.text('2 of 3 dishes chosen'), findsOneWidget);
    // The kabab has no price and course yet
    await tapText(tester, 'Add 1 dish and change 1 price');
    expect(find.textContaining('people see this'), findsNothing);

    await tapText(tester, 'Kabab');
    await tester.enterText(find.byType(TextFormField).at(2), '480');
    await tapText(tester, 'Main');
    await tapText(tester, 'Save changes');
    await tapText(tester, 'Add 1 dish and change 1 price');
    expect(find.textContaining('people see this'), findsOneWidget);
    await tapText(tester, 'Cancel');
    expect(admin.approved, isNull);

    await tapText(tester, 'Add 1 dish and change 1 price');
    await tapText(tester, 'Yes, continue');
    expect(admin.calls.last, 'approve dera d1');
    expect(admin.approved!.rows.map((row) => row.item.price), [1250, 480]);
    expect(find.text('The menu is updated'), findsOneWidget);
    expect(find.text('Drafts to check'), findsNothing); // back on the menu
    expect(find.text('Scan menu'), findsOneWidget);
  });

  testWidgets('If adding fails, the draft stays open', (tester) async {
    await openDraft(tester);
    await tapText(tester, 'Main');
    await tester.tap(find.byType(Checkbox).at(1)); // Kabab, without a price
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox).at(2)); // Lassi, without a course
    await tester.pumpAndSettle();
    admin.error = Exception('no internet');
    await tapText(tester, 'Add 1 dish');
    await tapText(tester, 'Yes, continue');
    expect(find.textContaining('You need internet'), findsOneWidget);
    admin.error = null;
    await tapText(tester, 'Add 1 dish');
    await tapText(tester, 'Yes, continue');
    expect(admin.approved!.rows, hasLength(1));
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
