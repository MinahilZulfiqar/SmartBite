import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/core/widgets/restaurant_photo.dart';
import 'package:smartbite/data/models/deal.dart';
import 'package:smartbite/data/models/restaurant.dart';
import 'package:smartbite/data/repositories/restaurant_repository.dart';
import 'package:smartbite/offline/saved_restaurants.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import 'fakes.dart';

/// One restaurant, the way Supabase sends it.
const row = {
  'id': '1',
  'name': 'Lahori Dera',
  'description': null,
  'category': 'desi',
  'cuisines': ['Mughlai'],
  'area': 'Gulberg',
  'address': null,
  'phone': null,
  'cover_image_url': null,
  'opening_hours': {
    'mon': {'open': '12:00', 'close': '23:30'},
  },
  'availability_status': 'open',
  'availability_updated_at': '2026-12-01T10:00:00Z',
  'is_sample': true,
  'menus': [
    {
      'id': 'm',
      'name': 'Main menu',
      'menu_items': [
        {
          'id': 'd',
          'name': 'Chicken Karahi',
          'description': null,
          'section': 'Karahi',
          'course': 'main',
          'serves': 2,
          'portion': 'half',
          'price': 1450,
          'price_verified_at': '2026-12-01T10:00:00Z',
          'image_url': null,
          'is_available': true,
        },
      ],
    },
  ],
  'deals': [
    {
      'id': 'x',
      'title': 'Dinner Deal',
      'description': null,
      'discount_percent': 10,
      'deal_type': 'restaurant',
      'bank_name': null,
      'promo_code': null,
      'starts_on': '2026-12-01',
      'ends_on': '2026-12-31',
    },
  ],
  'restaurant_links': [
    {'link_type': 'order', 'label': 'Our website', 'url': 'https://a.pk'},
  ],
};

Restaurant place(String id, String name, {List<Deal> deals = const []}) =>
    Restaurant(
      id: id,
      name: name,
      category: Category.desi,
      area: 'Gulberg',
      deals: deals,
    );

void main() {
  group('The file', () {
    late Directory folder;
    late SavedRestaurants store;
    late File file;

    setUp(() async {
      folder = await Directory.systemTemp.createTemp('smartbite_test');
      store = SavedRestaurants(getFolder: () async => folder);
      file = File('${folder.path}/restaurants.json');
    });
    tearDown(() => folder.delete(recursive: true));

    test('gives back everything, and the time', () async {
      final time = DateTime(2026, 12, 30, 16, 55);
      await store.save([row], time);
      final saved = (await store.read())!;
      expect(saved.savedAt, time);
      final dera = saved.restaurants.single;
      expect(dera.name, 'Lahori Dera');
      expect(dera.allItems.single.price, 1450);
      expect(dera.deals.single.title, 'Dinner Deal');
      expect(dera.orderLink!.url, 'https://a.pk');
      expect(dera.openingHours.isUnknown, isFalse);
    });

    test('a new save replaces the old one', () async {
      await store.save([row], DateTime(2026));
      await store.save([], DateTime(2027));
      expect((await store.read())!.restaurants, isEmpty);
      expect(folder.listSync(), hasLength(1)); // no ".new" file left
    });

    test('is ignored when it is missing or damaged', () async {
      expect(await store.read(), isNull);
      final good = jsonEncode({
        'saved_at': '2026-12-30T10:00:00Z',
        'restaurants': [row],
      });
      for (final text in [
        '',
        'hello',
        '[]',
        '{}',
        good.substring(0, good.length ~/ 2), // cut off halfway
        good.replaceFirst('"desi"', '"unknown"'),
      ]) {
        await file.writeAsString(text);
        expect(await store.read(), isNull, reason: text);
      }
      await file.writeAsBytes([0xff, 0xfe, 0x00]); // not text at all
      expect(await store.read(), isNull);

      // Loading again repairs it
      await store.save([row], DateTime(2026));
      expect(await store.read(), isNotNull);
    });

    test('is written after a successful load', () async {
      // Flutter blocks the network in tests. Allow it here, for a small local
      // server that answers like Supabase.
      final blocked = HttpOverrides.current;
      HttpOverrides.global = null;
      addTearDown(() => HttpOverrides.global = blocked);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) {
        request.response
          ..headers.contentType = ContentType.json
          ..write(jsonEncode([row]))
          ..close();
      });
      final client = SupabaseClient('http://127.0.0.1:${server.port}', 'key');
      await RestaurantRepository(client, store).getPublishedRestaurants();
      expect((await store.read())!.restaurants.single.name, 'Lahori Dera');
      await client.dispose();
      await server.close(force: true);
    });

    test('a phone that cannot save does not break the app', () async {
      final broken = SavedRestaurants(getFolder: () => throw 'no space');
      await broken.save([row], DateTime(2026));
      expect(await broken.read(), isNull);
    });
  });

  group('The app', () {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final banner = find.textContaining("You're offline.");

    /// Tall enough for the whole Home screen.
    Future<void> open(
      WidgetTester tester,
      FakeRestaurantRepository repository,
      SavedData saved, {
      FakePhotoCache? photos,
    }) async {
      tester.view.physicalSize = const Size(400, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        testApp(restaurants: repository, saved: saved, photos: photos),
      );
      await tester.pump();
      await tester.pump();
    }

    testWidgets('shows saved data at once, then the new data', (tester) async {
      final answer = Completer<List<Restaurant>>();
      await open(tester, FakeRestaurantRepository(() => answer.future), (
        restaurants: [place('1', 'Old')],
        savedAt: yesterday,
      ));
      expect(find.text('Old'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(banner, findsNothing); // still loading, so not a problem yet

      answer.complete([place('1', 'New')]);
      await tester.pumpAndSettle();
      expect(find.text('Old'), findsNothing);
      expect(find.text('New'), findsOneWidget);
      expect(banner, findsNothing);
    });

    testWidgets('keeps saved data offline, with its age', (tester) async {
      final repository = FakeRestaurantRepository(
        () async => throw Exception('no internet'),
      );
      final saved = (
        restaurants: [
          place(
            '1',
            'Old',
            deals: [
              Deal(
                id: 'x',
                title: 'Ended deal',
                startsOn: DateTime(2020),
                endsOn: DateTime(2020, 2),
              ),
            ],
          ),
        ],
        savedAt: yesterday,
      );
      await open(tester, repository, saved);
      await tester.pumpAndSettle();
      expect(find.text('Old'), findsOneWidget);
      expect(find.text('Ended deal'), findsNothing);
      expect(
        find.text("You're offline. Prices last updated yesterday."),
        findsOneWidget,
      );

      // The restaurant page has the banner too
      await tester.tap(find.text('Old'));
      await tester.pumpAndSettle();
      expect(banner, findsOneWidget);
      expect(find.text('Could not load restaurants'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Back online: pull down, and the banner goes away
      repository.load = () async => [place('1', 'New')];
      await tester.fling(
        find.text('What are you craving?'),
        const Offset(0, 600),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('New'), findsOneWidget);
      expect(banner, findsNothing);
    });

    testWidgets('shows seen photos, and our icon for the others', (
      tester,
    ) async {
      Restaurant withPhoto(String id) => Restaurant(
        id: id,
        name: 'Place $id',
        category: Category.desi,
        area: 'Gulberg',
        coverImageUrl: 'https://a.pk/$id.png',
      );
      // The smallest PNG picture there is
      final png = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9Q'
        'DwADhgGAWjR9awAAAABJRU5ErkJggg==',
      );
      final list = [withPhoto('1'), withPhoto('2')];
      final repository = FakeRestaurantRepository(
        () async => throw Exception('no internet'),
      );
      final photos = FakePhotoCache({'https://a.pk/1.png': png});
      final realPhotos = find.byWidgetPredicate(
        (widget) => widget is RawImage && widget.image != null,
      );
      final inPhotoArea = find.descendant(
        of: find.byType(RestaurantPhoto),
        matching: realPhotos,
      );

      // Reading a picture takes real time, which tests normally skip
      Future<void> waitForPhotos() async {
        for (var i = 0; i < 5; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pumpAndSettle();
        }
      }

      await open(tester, repository, (
        restaurants: list,
        savedAt: yesterday,
      ), photos: photos);
      await waitForPhotos();
      expect(find.byType(RestaurantPhoto), findsNWidgets(2));
      expect(inPhotoArea, findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(RestaurantPhoto),
          matching: find.byType(Icon),
        ),
        findsOneWidget,
      );

      // Back online: the missing photo is tried again
      photos.photos = {...photos.photos, 'https://a.pk/2.png': png};
      repository.load = () async => list;
      await tester.fling(
        find.text('What are you craving?'),
        const Offset(0, 600),
        1000,
      );
      await waitForPhotos();
      expect(inPhotoArea, findsNWidgets(2));
    });

    testWidgets('loads again when people come back to the app', (tester) async {
      var loads = 0;
      final repository = FakeRestaurantRepository(() async {
        loads++;
        throw Exception('no internet');
      });
      await open(tester, repository, (
        restaurants: [place('1', 'Old')],
        savedAt: yesterday,
      ));
      await tester.pumpAndSettle();
      expect(banner, findsOneWidget);

      void phoneSays(List<AppLifecycleState> states) =>
          states.forEach(tester.binding.handleAppLifecycleStateChanged);

      // Only the notification panel: nothing to load
      phoneSays([AppLifecycleState.inactive, AppLifecycleState.resumed]);
      await tester.pumpAndSettle();
      expect(loads, 1);

      // Another app, twice: first still offline, then with internet
      const leaveAndReturn = [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ];
      phoneSays(leaveAndReturn);
      await tester.pumpAndSettle();
      expect(loads, 2);
      expect(find.text('Old'), findsOneWidget);
      expect(banner, findsOneWidget);

      repository.load = () async => [place('1', 'New')];
      phoneSays(leaveAndReturn);
      await tester.pumpAndSettle();
      expect(find.text('New'), findsOneWidget);
      expect(banner, findsNothing);
    });

    testWidgets('fits on a small phone with large text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(
        tester,
        FakeRestaurantRepository(() async => throw Exception('no internet')),
        (restaurants: [place('1', 'Old')], savedAt: yesterday),
      );
      tester.view.physicalSize = const Size(320, 568);
      await tester.pumpAndSettle();
      expect(banner, findsOneWidget);
      // The test fails by itself if anything overflows the screen
      for (final label in ['Explore', 'Compare', 'AI Assistant', 'Profile']) {
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(label),
          ),
        );
        await tester.pumpAndSettle();
      }
    });
  });
}
