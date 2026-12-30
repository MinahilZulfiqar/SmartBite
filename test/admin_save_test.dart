import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartbite/core/utils/formats.dart';
import 'package:smartbite/data/models/admin_menu.dart';
import 'package:smartbite/data/models/admin_restaurant.dart';
import 'package:smartbite/data/models/map_point.dart';
import 'package:smartbite/data/models/deal.dart';
import 'package:smartbite/data/models/draft_plan.dart';
import 'package:smartbite/data/models/menu.dart';
import 'package:smartbite/data/models/menu_draft.dart';
import 'package:smartbite/data/models/opening_hours.dart';
import 'package:smartbite/data/models/restaurant.dart';
import 'package:smartbite/data/repositories/admin_repository.dart';
import 'package:smartbite/features/admin/form_checks.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show FunctionException, PostgrestException, SupabaseClient;

const details = RestaurantDetails(
  name: 'Test Cafe',
  category: Category.coffeeShop,
  area: 'Gulberg',
  cuisines: ['Coffee', 'Cakes'],
  phone: '042 3576 0000',
  openingHours: OpeningHours({
    1: (open: 485, close: 60), // 8:05 AM to 1:00 AM
    7: (open: 720, close: 1410),
  }),
  availability: Availability.temporarilyClosed,
  location: MapPoint(31.511, 74.351),
);

final jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3, 4]);

void main() {
  // A small local server stands in for Supabase and writes down the requests
  group('Requests', () {
    late HttpServer server;
    late SupabaseClient client;
    late AdminRepository repository;
    late List<String> requests;
    late List<dynamic> bodies;
    var rowExists = true;
    var storageWorks = true;
    var dishRows = 1;
    var scanWorks = true;
    String? scanKey;

    setUp(() async {
      requests = [];
      bodies = [];
      rowExists = true;
      storageWorks = true;
      dishRows = 1;
      scanWorks = true;
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        final path = request.uri.path;
        final bytes = await request.expand((part) => part).toList();
        requests.add('${request.method} $path ${request.uri.query}'.trim());
        final isJson =
            request.headers.contentType?.mimeType == 'application/json';
        if (isJson && bytes.isNotEmpty) {
          bodies.add(jsonDecode(utf8.decode(bytes)));
        }

        final response = request.response
          ..headers.contentType = ContentType.json;
        if (path == '/functions/v1/scan-menu') {
          scanKey = request.headers.value('apikey');
          response.statusCode = scanWorks ? 200 : 422;
          response.write(
            jsonEncode(
              scanWorks
                  ? {'id': 'd1', 'ai': 'groq', 'dishes': <Object>[]}
                  : {'error': 'no_dishes'},
            ),
          );
        } else if (path.startsWith('/rest/') && !rowExists) {
          response.statusCode = 406;
          response.write(
            jsonEncode({'code': 'PGRST116', 'message': 'no rows'}),
          );
        } else if (path == '/rest/v1/menu_items') {
          // Answers with as many rows as the test wants
          response.write(
            jsonEncode([
              for (var i = 0; i < dishRows; i++) {'id': '$i'},
            ]),
          );
        } else if (path.startsWith('/rest/')) {
          response.write(jsonEncode({'id': 'r1'}));
        } else if (!storageWorks) {
          response.statusCode = 500;
          response.write(jsonEncode({'message': 'storage is down'}));
        } else if (path.contains('/object/list/')) {
          response.write(
            jsonEncode([
              {'name': 'cover-1.jpg', 'id': 'a'},
              {'name': 'dish-1.jpg', 'id': 'b'},
            ]),
          );
        } else if (request.method == 'DELETE') {
          response.write('[]');
        } else {
          response.write(jsonEncode({'Key': 'photos/x', 'Id': 'x'}));
        }
        await response.close();
      });
      client = SupabaseClient('http://127.0.0.1:${server.port}', 'test-key');
      repository = AdminRepository(client);
    });

    tearDown(() async {
      await client.dispose();
      await server.close(force: true);
    });

    test(
      'A new restaurant is sent without a status, so it is a draft',
      () async {
        expect(await repository.saveDetails(null, details), 'r1');
        expect(requests.single, startsWith('POST /rest/v1/restaurants'));
        expect(bodies.single, {
          'name': 'Test Cafe',
          'category': 'coffee_shop',
          'area': 'Gulberg',
          'cuisines': ['Coffee', 'Cakes'],
          'description': null,
          'address': null,
          'phone': '042 3576 0000',
          'opening_hours': {
            'mon': {'open': '08:05', 'close': '01:00'},
            'sun': {'open': '12:00', 'close': '23:30'},
          },
          'availability_status': 'temporarily_closed',
          'location': 'POINT(74.351 31.511)',
        });
      },
    );

    test('A menu photo goes to the private bucket, then to the AI', () async {
      final id = await repository.scanMenu(
        'r1',
        PhotoFile.fromBytes(jpeg)!,
        'x' * 25000,
      );
      expect(
        requests[0],
        startsWith('POST /storage/v1/object/menu-scans/r1/menu-'),
      );
      expect(requests[1], 'POST /functions/v1/scan-menu');
      expect(requests, hasLength(2)); // the photo stays, the draft needs it
      expect(scanKey, 'test-key');
      final body = bodies.single as Map;
      expect(body['restaurant_id'], 'r1');
      expect(requests[0], endsWith(body['image_path'] as String));
      expect(body['raw_text'], hasLength(20000)); // the function's limit
      expect(id, 'd1');
    });

    test('A draft is saved only while it is pending', () async {
      await repository.saveDraft('d1', const [
        DraftDish(id: '1', name: 'Naan', price: 40, isIncluded: false),
      ]);
      expect(requests.single, startsWith('PATCH /rest/v1/ocr_extractions'));
      expect(requests.single, contains('id=eq.d1'));
      expect(requests.single, contains('status=eq.pending'));
      expect(bodies.single, {
        'draft_items': [
          {
            'id': '1',
            'name': 'Naan',
            'section': '',
            'description': '',
            'portion': 'full',
            'price': 40,
            'course': null,
            'serves': 1,
            'is_included': false,
          },
        ],
      });
    });

    test(
      'Approving saves all dishes together, then closes the draft',
      () async {
        dishRows = 2;
        final plan = DraftPlan(const [
          DraftDish(id: '1', name: 'Naan', price: 40, course: Course.side),
          DraftDish(id: '2', name: 'Karahi', price: 900, course: Course.main),
          DraftDish(id: '3', name: 'Tea', isIncluded: false),
        ], const AdminMenu(restaurantName: 'Dera', category: Category.desi));
        await repository.approveDraft('r1', 'd1', plan);
        expect(requests[0], startsWith('PATCH /rest/v1/ocr_extractions'));
        expect(
          requests[1],
          startsWith('POST /rest/v1/menus'),
        ); // its first menu
        expect(requests[2], startsWith('POST /rest/v1/menu_items'));
        expect(requests[3], startsWith('PATCH /rest/v1/ocr_extractions'));
        final rows = bodies[2] as List;
        expect(rows.map((row) => (row as Map)['id']), ['1', '2']);
        expect(rows.map((row) => (row as Map)['menu_id']), ['r1', 'r1']);
        expect((bodies[3] as Map)['status'], 'approved');
        expect((bodies[3] as Map)['reviewed_at'], isNotNull);
      },
    );

    test('When the dishes are not saved, the draft stays open', () async {
      dishRows = 0;
      final plan = DraftPlan(
        const [
          DraftDish(id: '1', name: 'Naan', price: 40, course: Course.side),
        ],
        const AdminMenu(
          restaurantName: 'Dera',
          category: Category.desi,
          menuIds: ['m1'],
        ),
      );
      await expectLater(
        repository.approveDraft('r1', 'd1', plan),
        throwsA(isA<PostgrestException>()),
      );
      expect(requests, hasLength(2)); // it was never marked as approved
    });

    test('Deleting a draft also deletes its private photo', () async {
      await repository.deleteDraft(
        MenuDraft(
          id: 'd1',
          photoPath: 'r1/menu-1.jpg',
          createdAt: DateTime(2026),
          dishes: const [],
        ),
      );
      expect(requests[0], startsWith('DELETE /rest/v1/ocr_extractions'));
      expect(requests[0], contains('id=eq.d1'));
      expect(requests[1], startsWith('DELETE /storage/v1/object/menu-scans'));
    });

    test('Without a draft, the menu photo is deleted again', () async {
      scanWorks = false;
      await expectLater(
        repository.scanMenu('r1', PhotoFile.fromBytes(jpeg)!, 'text'),
        throwsA(
          isA<FunctionException>().having(
            scanErrorMessage,
            'message',
            contains('No dishes found'),
          ),
        ),
      );
      expect(requests.last, startsWith('DELETE /storage/v1/object/menu-scans'));
    });

    test('Every change is only for one row', () async {
      await repository.saveDetails('r1', details);
      await repository.setPublished('r1', true);
      await repository.deleteLink('l1');
      for (final (request, method, id) in [
        (requests[0], 'PATCH', 'r1'),
        (requests[1], 'PATCH', 'r1'),
        (requests[2], 'DELETE', 'l1'),
      ]) {
        expect(request, startsWith(method));
        expect(request, contains('id=eq.$id'));
      }
      expect(bodies.last, {'status': 'published'});
    });

    test('Changing a row that is gone is an error, not a success', () async {
      rowExists = false;
      final gone = throwsA(
        isA<PostgrestException>().having((e) => e.code, 'code', 'PGRST116'),
      );
      await expectLater(repository.setPublished('r1', true), gone);
      await expectLater(repository.deleteRestaurant('r1'), gone);
      // The photos stay when the restaurant was not deleted
      expect(requests.where((r) => r.contains('/storage/')), isEmpty);
    });

    test('A new photo is saved first, then only the old cover goes', () async {
      await repository.saveCoverPhoto('r1', PhotoFile.fromBytes(jpeg)!);
      expect(
        requests[0],
        startsWith('POST /storage/v1/object/photos/r1/cover-'),
      );
      expect(requests[1], startsWith('PATCH /rest/v1/restaurants'));
      expect(requests[3], startsWith('DELETE /storage/v1/object/photos'));
      final url = (bodies.first as Map)['cover_image_url'] as String;
      expect(url, contains('/object/public/photos/r1/cover-'));
      expect(bodies.last, {
        'prefixes': ['r1/cover-1.jpg'],
      });
    });

    test('Deleting a restaurant also deletes all its photos', () async {
      await repository.deleteRestaurant('r1');
      expect(requests.first, startsWith('DELETE /rest/v1/restaurants'));
      expect(bodies.last, {
        'prefixes': ['r1/cover-1.jpg', 'r1/dish-1.jpg'],
      });
    });

    MenuItem latte(Portion portion, int price, {String? imageUrl}) => MenuItem(
      id: 'id-${portion.code}',
      name: 'Latte',
      section: 'Coffee',
      course: Course.drink,
      portion: portion,
      price: price,
      priceVerifiedAt: DateTime.utc(2026, 12, 1, 10),
      imageUrl: imageUrl,
    );

    test('All portions of a dish are sent in one request', () async {
      dishRows = 2;
      await repository.saveDish(
        'r1',
        DishChanges(
          menuId: 'm1',
          items: [latte(Portion.small, 500), latte(Portion.large, 700)],
        ),
      );
      expect(requests.single, startsWith('POST /rest/v1/menu_items'));
      final rows = bodies.single as List;
      expect(rows.last, {
        'id': 'id-large',
        'menu_id': 'm1',
        'name': 'Latte',
        'description': null,
        'section': 'Coffee',
        'course': 'drink',
        'serves': 1,
        'portion': 'large',
        'price': 700,
        'price_verified_at': '2026-12-01T10:00:00.000Z',
        'image_url': null,
        'is_available': true,
      });
    });

    test('The first dish makes the menu, and a removed portion goes', () async {
      await repository.saveDish(
        'r1',
        DishChanges(
          menuId: null,
          items: [latte(Portion.full, 500)],
          removedItemIds: ['old-1'],
        ),
      );
      expect(requests[0], startsWith('POST /rest/v1/menus'));
      expect(bodies[0], {'restaurant_id': 'r1', 'name': 'Main menu'});
      expect(requests[1], startsWith('POST /rest/v1/menu_items'));
      expect(requests[2], startsWith('DELETE /rest/v1/menu_items'));
      expect(Uri.decodeFull(requests[2]), contains('id=in.("old-1")'));
    });

    test('A dish photo is replaced, but a used one is never deleted', () async {
      const old = 'https://x.supabase.co/object/public/photos/r1/dish-9.jpg';
      await repository.saveDish(
        'r1',
        DishChanges(
          menuId: 'm1',
          items: [latte(Portion.full, 500, imageUrl: old)],
          oldPhotoUrl: old,
        ),
      );
      expect(requests.where((r) => r.contains('/storage/')), isEmpty);

      await repository.saveDish(
        'r1',
        DishChanges(
          menuId: 'm1',
          items: [latte(Portion.full, 500, imageUrl: old)],
          oldPhotoUrl: old,
          newPhoto: PhotoFile.fromBytes(jpeg),
        ),
      );
      expect(
        requests[1],
        startsWith('POST /storage/v1/object/photos/r1/dish-'),
      );
      final row = (bodies[1] as List).single as Map;
      expect(row['image_url'], contains('/photos/r1/dish-'));
      expect(row['image_url'], isNot(old));
      expect(bodies.last, {
        'prefixes': ['r1/dish-9.jpg'],
      });
    });

    test('Checking the menu changes only the date of its prices', () async {
      dishRows = 15;
      await repository.markMenuChecked(['m1', 'm2']);
      expect(requests.single, startsWith('PATCH /rest/v1/menu_items'));
      expect(
        Uri.decodeFull(requests.single),
        contains('menu_id=in.("m1","m2")'),
      );
      expect((bodies.single as Map).keys, ['price_verified_at']);

      dishRows = 0; // not allowed, or the dishes are gone
      await expectLater(
        repository.markMenuChecked(['m1']),
        throwsA(isA<PostgrestException>()),
      );
    });

    test('A new deal is added, an old one is changed', () async {
      final deal = Deal(
        id: 'd1',
        title: 'Card Week',
        type: DealType.bankCard,
        bankName: 'Sample Bank',
        startsOn: DateTime(2026, 12, 9),
        endsOn: DateTime(2026, 12, 31),
      );
      await repository.saveDeal('r1', deal, isNew: true);
      expect(requests.last, startsWith('POST /rest/v1/deals'));
      expect(bodies.last, {
        'id': 'd1',
        'restaurant_id': 'r1',
        'title': 'Card Week',
        'description': null,
        'discount_percent': null,
        'deal_type': 'bank_card',
        'bank_name': 'Sample Bank',
        'promo_code': null,
        'starts_on': '2026-12-09',
        'ends_on': '2026-12-31',
      });
      await repository.saveDeal('r1', deal, isNew: false);
      expect(requests.last, startsWith('PATCH /rest/v1/deals id=eq.d1'));
      await repository.deleteDeal('d1');
      expect(requests.last, startsWith('DELETE /rest/v1/deals id=eq.d1'));

      rowExists = false; // deleted already, or not an admin
      await expectLater(
        repository.saveDeal('r1', deal, isNew: false),
        throwsA(isA<PostgrestException>()),
      );
    });

    test('A failed clean-up does not look like a failed delete', () async {
      storageWorks = false;
      await repository.deleteRestaurant('r1');
    });
  });

  test('A map point is read from the database format', () {
    // Copied from the real database
    final point = MapPoint.fromDatabase(
      '0101000020E6100000A4703D0AD7935240105839B4C8963F40',
    )!;
    expect('$point', '31.589, 74.31');
    expect(MapPoint.fromDatabase(null), isNull);
  });

  test('Photos are recognised by their first bytes', () {
    expect(PhotoFile.fromBytes(jpeg)!.contentType, 'image/jpeg');
    final webp = Uint8List.fromList('RIFF1234WEBPVP8 '.codeUnits);
    expect(PhotoFile.fromBytes(webp)!.contentType, 'image/webp');
    final svg = Uint8List.fromList('<svg xmlns="x"></svg>'.codeUnits);
    expect(PhotoFile.fromBytes(svg), isNull);
    expect(PhotoFile.fromBytes(Uint8List(0)), isNull);
  });

  test('Price checks', () {
    expect(parsePrice(' 1,250 '), 1250);
    expect(checkPrice('350'), isNull);
    for (final bad in ['', '0', '-5', '12.5', 'abc', '250000', '9' * 30]) {
      expect(checkPrice(bad), isNotNull, reason: bad);
    }
  });

  test('Field checks', () {
    expect(checkName('  '), isNotNull);
    expect(checkName('a' * 121), isNotNull);
    expect(checkName('Cafe'), isNull);

    for (final good in ['', '042 3576 0000', '+92 (42) 3576-0000']) {
      expect(checkPhone(good), isNull, reason: good);
    }
    for (final bad in ['12345', 'call us', '-------', '0' * 21]) {
      expect(checkPhone(bad), isNotNull, reason: bad);
    }

    expect(checkMapPoint(''), isNull);
    expect(checkMapPoint(' 31.511,74.351 '), isNull);
    expect(checkMapPoint('74.351, 31.511'), contains('swapped'));
    expect(checkMapPoint('24.86, 67.00'), contains('not in Lahore'));
    for (final bad in ['31.5', 'a, b', '1, 2, 3', 'NaN, NaN']) {
      expect(checkMapPoint(bad), isNotNull, reason: bad);
    }

    for (final good in [
      'example.com',
      'https://www.foodpanda.pk/restaurant/x1?a=b',
    ]) {
      expect(checkUrl(good), isNull, reason: good);
    }
    for (final bad in ['', 'food', 'https://', 'ftp://a.com', 'a b.com']) {
      expect(checkUrl(bad), isNotNull, reason: bad);
    }
    expect(completeUrl(' example.com '), 'https://example.com');

    expect(checkAppName('Foodpanda'), isNull);
    expect(checkAppName('My Website'), isNotNull);
    expect(splitCuisines('BBQ, , Karahi,bbq '), ['BBQ', 'Karahi']);
  });
}
