import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/data/models/admin_restaurant.dart';
import 'package:smartbite/data/models/map_point.dart';
import 'package:smartbite/data/models/opening_hours.dart';
import 'package:smartbite/data/models/restaurant.dart';
import 'package:smartbite/data/models/restaurant_link.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import 'fakes.dart';

/// A real picture of 1 pixel
final png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGA'
  'WjR9awAAAABJRU5ErkJggg==',
);

const website = RestaurantLink(
  id: 'l1',
  type: LinkType.order,
  label: 'Restaurant website',
  url: 'https://example.com/order',
);

AdminRestaurantPage dera({bool isPublished = true}) => AdminRestaurantPage(
  id: 'dera',
  isPublished: isPublished,
  details: const RestaurantDetails(
    name: 'Lahori Dera',
    category: Category.desi,
    area: 'Fort Road',
    phone: '042 3576 0000',
    openingHours: OpeningHours({1: (open: 720, close: 1410)}),
    location: MapPoint(31.589, 74.31),
  ),
  links: const [website],
  dishCount: 15,
  dealCount: 1,
);

FakeAdminRepository repository({bool isPublished = true}) =>
    FakeAdminRepository(
      () async => [
        AdminRestaurant(
          id: 'dera',
          name: 'Lahori Dera',
          category: Category.desi,
          area: 'Fort Road',
          isPublished: isPublished,
        ),
        const AdminRestaurant(
          id: 'bean',
          name: 'Chai and Bean',
          category: Category.coffeeShop,
          area: 'Gulberg',
          isPublished: false,
        ),
      ],
    )..page = dera(isPublished: isPublished);

/// Opens the app as an admin, on the page with this [address].
Future<void> openAt(
  WidgetTester tester,
  FakeAdminRepository admin,
  String address, {
  Size size = const Size(400, 2600), // tall, so everything is on the screen
  Future<Uint8List?> Function()? pickPhoto,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    testApp(
      auth: FakeAuthRepository(loggedIn: true, isAdmin: true),
      admin: admin,
      pickPhoto: pickPhoto,
    ),
  );
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(Scaffold).last))
    ..go('/admin')
    ..push('/admin/restaurants');
  await tester.pumpAndSettle();
  if (address != '/admin/restaurants') {
    GoRouter.of(tester.element(find.byType(Scaffold).last)).push(address);
    await tester.pumpAndSettle();
  }
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

/// The text field with this hint.
Finder field(String hint) => find.widgetWithText(TextFormField, hint);

Future<void> fillNewRestaurant(WidgetTester tester) async {
  await tester.enterText(field('Restaurant name'), '  New Cafe ');
  await tester.tap(find.byType(DropdownButtonFormField<Category>));
  await tester.pumpAndSettle();
  await tapText(tester, 'Coffee Shops');
  await tester.enterText(field('For example Gulberg'), 'DHA');
}

void main() {
  testWidgets('List: opens from the dashboard, search and status', (
    tester,
  ) async {
    await openAt(tester, repository(), '/admin/restaurants');
    expect(find.text('Lahori Dera'), findsOneWidget);
    expect(find.text('Chai and Bean'), findsOneWidget);

    await tapText(tester, 'Draft 1');
    expect(find.text('Lahori Dera'), findsNothing);
    await tapText(tester, 'All 2');

    await tester.enterText(find.byType(TextField), 'fort  DERA');
    await tester.pumpAndSettle();
    expect(find.text('Lahori Dera'), findsOneWidget);
    expect(find.text('Chai and Bean'), findsNothing);

    await tester.enterText(find.byType(TextField), 'pizza');
    await tester.pumpAndSettle();
    expect(find.text('Nothing found'), findsOneWidget);
    await tapText(tester, 'Show all');
    expect(find.text('Chai and Bean'), findsOneWidget);

    await tapText(tester, 'Lahori Dera');
    expect(find.text('Edit details'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Chai and Bean'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Manage restaurants'), findsOneWidget);
  });

  testWidgets('Add: empty and wrong fields are not saved', (tester) async {
    final admin = repository();
    await openAt(
      tester,
      admin,
      '/admin/restaurants/new',
      size: const Size(400, 700), // small, so the errors are off the screen
    );
    await tapText(tester, 'Save as draft');
    expect(admin.calls, isEmpty);
    expect(find.text('Please enter the name'), findsOneWidget);
    expect(find.text('Please choose a category'), findsOneWidget);
    expect(find.text('Please enter the area'), findsOneWidget);

    await fillNewRestaurant(tester);
    await tester.enterText(field('042 3576 0000'), '123');
    await tester.enterText(field('31.5110, 74.3510'), '74.35, 31.51');
    await tapText(tester, 'Save as draft');
    expect(admin.calls, isEmpty);
    // It scrolled to the first problem
    final error = find.textContaining('Please enter a real number');
    expect(tester.getCenter(error).dy, inInclusiveRange(60, 640));
  });

  testWidgets('Add: saves a draft with photo and hours, then opens it', (
    tester,
  ) async {
    final admin = repository(isPublished: false);
    await openAt(
      tester,
      admin,
      '/admin/restaurants/new',
      pickPhoto: () async => png,
    );
    await fillNewRestaurant(tester);
    await tester.enterText(field('31.5110, 74.3510'), '31.47, 74.40');
    await tapText(tester, 'Add opening hours');
    await tapText(tester, 'Same hours every day'); // now each day by itself
    await tapText(tester, 'Friday');
    expect(find.text('Friday: closed'), findsOneWidget);
    await tapText(tester, 'Choose photo');
    expect(find.text('Change photo'), findsOneWidget);
    expect(admin.calls, isEmpty); // nothing is uploaded before saving

    await tapText(tester, 'Save as draft');
    expect(admin.calls, ['save null', 'photo new-id image/png']);
    final saved = admin.savedDetails!;
    expect(saved.name, 'New Cafe'); // no spaces around it
    expect(saved.category, Category.coffeeShop);
    expect(saved.phone, isNull);
    expect('${saved.location}', '31.47, 74.4');
    expect(saved.openingHours.days.keys, [1, 2, 3, 4, 6, 7]);

    // The new restaurant opens, and back goes to the list, not to the form
    expect(find.text('Saved as a draft'), findsOneWidget);
    expect(find.text('Add link'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Add restaurant'), findsOneWidget);
    expect(find.text('Save as draft'), findsNothing);
  });

  testWidgets('Add: when only the photo fails, trying again adds no copy', (
    tester,
  ) async {
    final admin = repository()..photoError = Exception('no internet');
    await openAt(
      tester,
      admin,
      '/admin/restaurants/new',
      pickPhoto: () async => png,
    );
    await fillNewRestaurant(tester);
    await tapText(tester, 'Choose photo');
    await tapText(tester, 'Save as draft');
    expect(find.textContaining('but the photo is not'), findsOneWidget);

    admin.photoError = null;
    await tapText(tester, 'Save as draft');
    expect(admin.calls, ['save null', 'save new-id', 'photo new-id image/png']);
  });

  testWidgets('A file that is not a photo is refused', (tester) async {
    await openAt(
      tester,
      repository(),
      '/admin/restaurants/new',
      pickPhoto: () async => Uint8List.fromList('%PDF-1.7 hello'.codeUnits),
    );
    await tapText(tester, 'Choose photo');
    expect(find.textContaining('JPEG, PNG or WebP'), findsOneWidget);
    expect(find.text('Choose photo'), findsOneWidget);
  });

  testWidgets('Edit: shows the saved values and keeps the other ones', (
    tester,
  ) async {
    final admin = repository();
    await openAt(tester, admin, '/admin/restaurants/dera/edit');
    expect(find.text('31.589, 74.31'), findsOneWidget);
    expect(find.text('Monday'), findsOneWidget);
    expect(find.text('Tuesday: closed'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(1), 'Old Lahore');
    await tapText(tester, 'Open as usual');
    await tapText(tester, 'Temporarily closed');
    await tapText(tester, 'Save changes');
    expect(admin.calls, ['save dera']);
    final saved = admin.savedDetails!;
    expect(saved.area, 'Old Lahore');
    expect(saved.name, 'Lahori Dera');
    expect(saved.availability, Availability.temporarilyClosed);
    expect(saved.openingHours.days, {1: (open: 720, close: 1410)});
    expect('${saved.location}', '31.589, 74.31');
  });

  testWidgets('Edit: back asks first, but only after a change', (tester) async {
    await openAt(tester, repository(), '/admin/restaurants/dera');
    await tapText(tester, 'Edit details');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Edit details'), findsOneWidget);

    await tapText(tester, 'Edit details');
    await tester.enterText(find.byType(TextFormField).first, 'Changed');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton).last);
    await tester.pumpAndSettle();
    expect(find.text('Leave without saving?'), findsOneWidget);
    await tapText(tester, 'Cancel');
    expect(find.text('Changed'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tapText(tester, 'Leave');
    expect(find.text('Edit details'), findsOneWidget);
  });

  testWidgets('Edit: a failed save keeps the form and says so', (tester) async {
    final admin = repository()..error = Exception('no internet');
    await openAt(tester, admin, '/admin/restaurants/dera/edit');
    await tester.enterText(find.byType(TextFormField).first, 'New name');
    await tapText(tester, 'Save changes');
    expect(find.textContaining('Not saved.'), findsOneWidget);
    expect(find.text('New name'), findsOneWidget);
  });

  testWidgets('Publish says what is missing, and asks first', (tester) async {
    final admin = repository(isPublished: false);
    await openAt(tester, admin, '/admin/restaurants/dera');
    await tapText(tester, 'Publish');
    expect(find.textContaining('missing: address, photo.'), findsOneWidget);
    await tapText(tester, 'Cancel');
    expect(admin.calls, isEmpty);

    await tapText(tester, 'Publish');
    admin.page = dera();
    await tapText(tester, 'Publish');
    expect(admin.calls, ['publish dera true']);
    expect(find.text('Unpublish'), findsOneWidget); // loaded again

    await tapText(tester, 'Unpublish');
    await tapText(tester, 'Unpublish');
    expect(admin.calls.last, 'publish dera false');
  });

  testWidgets('Delete says what is lost, and asks first', (tester) async {
    final admin = repository();
    await openAt(tester, admin, '/admin/restaurants/dera');
    await tapText(tester, 'Delete restaurant');
    for (final part in ['15 dishes', '1 deal', '1 link', 'favourites', 'undo']) {
      expect(find.textContaining(part), findsWidgets, reason: part);
    }
    await tapText(tester, 'Cancel');
    expect(admin.calls, isEmpty);

    await tapText(tester, 'Delete restaurant');
    await tapText(tester, 'Delete');
    expect(admin.calls, ['delete dera']);
    expect(find.text('Add restaurant'), findsOneWidget); // back in the list
  });

  testWidgets('A failed delete keeps the page open', (tester) async {
    final admin = repository()..error = Exception('no internet');
    await openAt(tester, admin, '/admin/restaurants/dera');
    await tapText(tester, 'Delete restaurant');
    await tapText(tester, 'Delete');
    expect(find.textContaining('Not deleted.'), findsOneWidget);
    expect(find.text('Delete restaurant'), findsOneWidget);
  });

  testWidgets('Links: website, delivery app, edit and delete', (tester) async {
    final admin = repository();
    await openAt(tester, admin, '/admin/restaurants/dera');
    await tapText(tester, 'Add link');
    await tapText(tester, 'Save link');
    expect(find.text('Please enter the link'), findsOneWidget);

    await tester.enterText(field('https://…'), 'dera.pk/order');
    await tapText(tester, 'Save link');
    expect(admin.savedLink!.isWebsite, isTrue);
    expect(admin.savedLink!.url, 'https://dera.pk/order');

    await tapText(tester, 'Add link');
    await tapText(tester, 'Delivery app');
    await tester.enterText(field('For example Foodpanda'), 'Foodpanda');
    await tester.enterText(field('https://…'), 'https://foodpanda.pk/dera');
    await tapText(tester, 'Save link');
    expect(admin.savedLink!.label, 'Foodpanda');
    expect(admin.savedLink!.type, LinkType.order);

    await tester.tap(find.byTooltip('Edit Restaurant website'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Book a Table');
    await tapText(tester, 'Save link');
    expect(admin.savedLink!.type, LinkType.booking);
    expect(admin.calls, ['link dera null', 'link dera null', 'link dera l1']);

    await tester.tap(find.byTooltip('Delete Restaurant website'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Delete');
    expect(admin.calls.last, 'delete link l1');
  });

  testWidgets('Links: a link that exists already shows a clear message', (
    tester,
  ) async {
    final admin = repository()
      ..error = const PostgrestException(message: 'x', code: '23505');
    await openAt(tester, admin, '/admin/restaurants/dera');
    await tapText(tester, 'Add link');
    await tester.enterText(field('https://…'), 'example.com/order');
    await tapText(tester, 'Save link');
    expect(find.text('This link is already added.'), findsOneWidget);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('Pages fit on a small phone with text at $scale', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      // Overflowing text would fail the test by itself. The width is that of a
      // small phone, and the height shows everything at once.
      const size = Size(320, 5000);
      await openAt(tester, repository(), '/admin/restaurants', size: size);
      await tapText(tester, 'Lahori Dera');
      await tapText(tester, 'Add link');
      await tapText(tester, 'Delivery app');
      await tapText(tester, 'Cancel');
      await tapText(tester, 'Leave'); // the form asks after a change
      await tapText(tester, 'Delete restaurant');
      await tapText(tester, 'Cancel');
      await tapText(tester, 'Edit details');
      expect(find.text('Save changes'), findsOneWidget);
    });
  }
}
