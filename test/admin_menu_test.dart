import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/data/models/admin_menu.dart';
import 'package:smartbite/data/models/menu.dart';

import 'fakes.dart';

Map<String, dynamic> row(
  String id,
  String name,
  String portion,
  int price, {
  String? section,
  DateTime? checked,
  bool isAvailable = true,
  String? course = 'main',
  int serves = 1,
}) => {
  'id': id,
  'name': name,
  'portion': portion,
  'price': price,
  'section': section,
  'course': course,
  'serves': serves,
  'description': null,
  'price_verified_at': checked?.toUtc().toIso8601String(),
  'image_url': null,
  'is_available': isAvailable,
};

final longAgo = DateTime.now().subtract(const Duration(days: 40));

/// Karahi with half and full, lassi that is sold out, and naan.
AdminMenu deraMenu() => AdminMenu.fromJson({
  'name': 'Lahori Dera',
  'category': 'desi',
  'menus': [
    {
      'id': 'm1',
      'name': 'Main menu',
      'menu_items': [
        row(
          'k2',
          'Karahi',
          'full',
          2350,
          section: 'BBQ',
          checked: longAgo,
          serves: 4,
        ),
        row(
          'k1',
          'Karahi',
          'half',
          1250,
          section: 'BBQ',
          checked: longAgo,
          isAvailable: false,
        ),
        row('l1', 'Lassi', 'full', 260, section: 'Drinks', isAvailable: false),
        // Saved before dishes had a course
        row('n1', 'Naan', 'full', 90, checked: DateTime.now(), course: null),
      ],
    },
  ],
});

FakeAdminRepository repository() =>
    FakeAdminRepository(() async => [])..menu = deraMenu();

Future<void> openMenu(
  WidgetTester tester,
  FakeAdminRepository admin, {
  Size size = const Size(400, 2600), // tall, so everything is on the screen
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    testApp(
      auth: FakeAuthRepository(loggedIn: true, isAdmin: true),
      admin: admin,
    ),
  );
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(Scaffold).last))
    ..go('/admin')
    ..push('/admin/restaurants/dera/menu');
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

Finder field(String hint) => find.widgetWithText(TextFormField, hint);
final nameField = field('For example Chicken Karahi');
final sectionField = field('For example BBQ or Drinks');

/// The price fields in the order of the screen.
Finder price([int index = 0]) => find
    .byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.keyboardType == TextInputType.number,
    )
    .at(index);

void main() {
  test('Portions with the same name and section are one dish', () {
    final menu = deraMenu();
    expect(menu.dishes.map((d) => d.name), ['Karahi', 'Lassi', 'Naan']);
    final karahi = menu.dishes.first;
    expect(karahi.items.map((i) => i.id), ['k1', 'k2']); // half first
    expect(karahi.isAvailable, isTrue); // the full one still is
    expect(menu.sections, ['BBQ', 'Drinks']);
    expect(menu.checkedAt, isNull); // the lassi was never checked
  });

  testWidgets('Menu shows sections, prices, status and search', (tester) async {
    await openMenu(tester, repository());
    expect(find.text('Half: Rs. 1,250 (not available)'), findsOneWidget);
    expect(find.text('Full: Rs. 2,350'), findsOneWidget);
    // One price label and one button for the whole menu. The lassi is sold
    // out, so its price does not count for the label that people see.
    expect(find.textContaining('Prices verified'), findsOneWidget);
    expect(find.textContaining('not checked yet'), findsOneWidget);
    expect(find.text('Prices checked today'), findsOneWidget);
    expect(find.text('Not available, hidden in the app'), findsOneWidget);
    expect(find.text('No section'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'drinks');
    await tester.pumpAndSettle();
    expect(find.text('Lassi'), findsOneWidget);
    expect(find.text('Karahi'), findsNothing);
  });

  testWidgets('Prices checked today asks first, then marks the whole menu', (
    tester,
  ) async {
    final admin = repository();
    await openMenu(tester, admin);
    await tapText(tester, 'Prices checked today');
    expect(find.text('Did you check the whole menu?'), findsOneWidget);
    await tapText(tester, 'Cancel');
    expect(admin.calls, isEmpty);

    await tapText(tester, 'Prices checked today');
    await tapText(tester, 'Yes, all checked');
    expect(admin.calls, ['checked m1']);
  });

  testWidgets('No button when the whole menu was checked today', (
    tester,
  ) async {
    final admin = repository()
      ..menu = AdminMenu.fromJson({
        'name': 'Lahori Dera',
        'category': 'desi',
        'menus': [
          {
            'id': 'm1',
            'name': 'Main menu',
            'menu_items': [
              row('n1', 'Naan', 'full', 90, checked: DateTime.now()),
            ],
          },
        ],
      });
    await openMenu(tester, admin);
    expect(find.text('Whole menu checked today.'), findsOneWidget);
    expect(find.text('Prices checked today'), findsNothing);
  });

  testWidgets('Add: wrong fields are not saved', (tester) async {
    final admin = repository();
    await openMenu(tester, admin);
    await tapText(tester, 'Add dish');
    await tapText(tester, 'Save dish');
    expect(find.text('Please enter the name'), findsOneWidget);
    expect(find.text('Please enter the price in rupees'), findsOneWidget);
    expect(find.text('Please choose the course'), findsOneWidget);
    await tapText(tester, 'Main');
    expect(find.text('Please choose the course'), findsNothing);

    // The same dish in the same section, with other capital letters
    await tester.enterText(sectionField, 'bbq');
    await tester.enterText(nameField, 'karahi');
    await tester.enterText(price(), '100');
    await tapText(tester, 'Save dish');
    expect(find.textContaining('already in this section'), findsOneWidget);
    expect(admin.calls, isEmpty);
  });

  testWidgets('Save and add another keeps section and portions', (
    tester,
  ) async {
    final admin = repository();
    await openMenu(tester, admin);
    await tapText(tester, 'Add dish');
    await tapText(tester, 'Drinks'); // the section chip
    await tapText(tester, 'Drink');
    await tapText(tester, 'Full'); // the last portion cannot be removed
    await tapText(tester, 'Small');
    await tapText(tester, 'Full');
    await tapText(tester, 'Large');
    await tester.enterText(nameField, 'Latte');
    await tester.enterText(price(0), '500');
    await tester.enterText(price(1), '1,700');
    await tester.tap(find.byTooltip('More people for Large'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Save and add another');

    final first = admin.savedDish!;
    expect(first.menuId, 'm1');
    expect(first.items.map((i) => (i.portion, i.price)), [
      (Portion.small, 500),
      (Portion.large, 1700),
    ]);
    expect(first.items.every((i) => i.section == 'Drinks'), isTrue);
    expect(first.items.first.priceVerifiedAt, isNull);
    expect(first.items.map((i) => (i.course, i.serves)), [
      (Course.drink, 1),
      (Course.drink, 2),
    ]);

    // The form is empty and ready to type the next name
    expect(find.text('Latte saved'), findsOneWidget);
    expect(find.text('Latte'), findsNothing);
    expect(tester.testTextInput.isVisible, isTrue);
    tester.testTextInput.enterText('Mocha');
    await tester.enterText(price(0), '600');
    await tester.enterText(price(1), '800');
    await tapText(tester, 'Save dish');
    final second = admin.savedDish!;
    expect(admin.calls, ['dish Latte', 'dish Mocha']);
    expect(second.items.first.section, 'Drinks');
    // The course stays, but the number of people starts again at 1
    expect(second.items.map((i) => (i.course, i.serves)), [
      (Course.drink, 1),
      (Course.drink, 1),
    ]);
    final ids = {...first.items, ...second.items}.map((i) => i.id).toSet();
    expect(ids.length, 4); // never the same id
    expect(find.text('Add dish'), findsOneWidget); // back in the menu
  });

  testWidgets('After "add another", back does not ask to save', (tester) async {
    await openMenu(tester, repository());
    await tapText(tester, 'Add dish');
    await tester.enterText(nameField, 'Tea');
    await tapText(tester, 'Drink');
    await tester.enterText(price(), '100');
    await tapText(tester, 'Save and add another');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Leave without saving?'), findsNothing);
    expect(find.text('Lahori Dera'), findsOneWidget);
  });

  testWidgets('Trying again after bad internet sends the same ids', (
    tester,
  ) async {
    final admin = repository()..error = Exception('no internet');
    await openMenu(tester, admin);
    await tapText(tester, 'Add dish');
    await tester.enterText(nameField, 'Tea');
    await tapText(tester, 'Drink');
    await tester.enterText(price(), '100');
    await tapText(tester, 'Save dish');
    expect(find.textContaining('Not saved.'), findsOneWidget);
    final firstId = admin.savedDish!.items.single.id;

    admin.error = null;
    await tapText(tester, 'Save dish');
    expect(admin.savedDish!.items.single.id, firstId);
    // Not checked, so it is Unverified
    expect(admin.savedDish!.items.single.priceVerifiedAt, isNull);
  });

  testWidgets('Edit: only the changed price loses its check', (tester) async {
    final admin = repository();
    await openMenu(tester, admin);
    await tapText(tester, 'Karahi');
    await tester.enterText(price(1), '2500');
    await tapText(tester, 'Save changes');

    final items = admin.savedDish!.items;
    expect(items.map((i) => (i.id, i.price)), [('k1', 1250), ('k2', 2500)]);
    expect(items.map((i) => i.priceVerifiedAt), [longAgo, null]);
    // The switch was not touched, so half stays sold out
    expect(items.map((i) => i.isAvailable), [false, true]);
  });

  testWidgets('Edit: each portion has its own number of people', (
    tester,
  ) async {
    final admin = repository();
    await openMenu(tester, admin);
    await tapText(tester, 'Karahi');
    // Never less than one person
    await tester.tap(find.byTooltip('Fewer people for Half'));
    await tester.tap(find.byTooltip('Fewer people for Full'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Serves 2'); // needs no buttons
    expect(find.byTooltip('More people for Serves 2'), findsNothing);
    await tester.enterText(price(2), '1300');
    await tapText(tester, 'Save changes');
    expect(admin.savedDish!.items.map((i) => (i.portion, i.serves)), [
      (Portion.half, 1),
      (Portion.full, 3),
      (Portion.serves2, 2),
    ]);
  });

  testWidgets('Edit: an old dish without a course must get one', (
    tester,
  ) async {
    final admin = repository();
    await openMenu(tester, admin);
    await tapText(tester, 'Naan');
    await tester.enterText(price(), '100');
    await tapText(tester, 'Save changes');
    expect(find.text('Please choose the course'), findsOneWidget);
    expect(admin.calls, isEmpty);
    await tapText(tester, 'Side');
    await tapText(tester, 'Save changes');
    expect(admin.savedDish!.items.single.course, Course.side);
  });

  testWidgets('Edit: removing a portion says so, and hides the dish', (
    tester,
  ) async {
    final admin = repository();
    await openMenu(tester, admin);
    await tapText(tester, 'Karahi');
    await tapText(tester, 'Half');
    expect(find.text('Half will be deleted when you save.'), findsOneWidget);
    await tapText(tester, 'Available');
    await tapText(tester, 'Save changes');
    expect(admin.savedDish!.removedItemIds, ['k1']);
    expect(admin.savedDish!.items.single.id, 'k2');
    expect(admin.savedDish!.items.single.isAvailable, isFalse);
  });

  testWidgets('Delete asks first and names the dish', (tester) async {
    final admin = repository();
    await openMenu(tester, admin);
    await tester.tap(find.byTooltip('Delete Karahi'));
    await tester.pumpAndSettle();
    expect(find.text('Delete Karahi?'), findsOneWidget);
    expect(find.textContaining('all 2 portions'), findsOneWidget);
    await tapText(tester, 'Cancel');
    expect(admin.calls, isEmpty);

    await tester.tap(find.byTooltip('Delete Karahi'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Delete');
    expect(admin.calls, ['delete dish Karahi']);
  });

  testWidgets('A restaurant without a menu can get its first dish', (
    tester,
  ) async {
    final admin = FakeAdminRepository(() async => []);
    await openMenu(tester, admin);
    expect(find.text('No dishes yet'), findsOneWidget);
    await tapText(tester, 'Add dish');
    await tester.enterText(nameField, 'Tea');
    await tapText(tester, 'Drink');
    await tester.enterText(price(), '100');
    await tapText(tester, 'Save dish');
    expect(admin.savedDish!.menuId, isNull);
    expect(admin.savedDish!.items.single.section, isNull);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('Menu pages fit on a small phone with text at $scale', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      // Overflowing text would fail the test by itself
      await openMenu(tester, repository(), size: const Size(320, 6000));
      await tester.tap(find.byTooltip('Delete Karahi'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Cancel');
      await tapText(tester, 'Add dish');
      for (final portion in ['Half', 'Per kg', 'Medium']) {
        await tapText(tester, portion);
      }
      await tapText(tester, 'Save and add another');
      expect(find.text('Please enter the name'), findsOneWidget);
    });
  }
}
