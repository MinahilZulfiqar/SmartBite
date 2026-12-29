import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartbite/data/models/admin_restaurant.dart';
import 'package:smartbite/data/models/map_point.dart';
import 'package:smartbite/data/models/opening_hours.dart';
import 'package:smartbite/data/models/restaurant.dart';
import 'package:smartbite/data/repositories/admin_repository.dart';
import 'package:smartbite/features/admin/form_checks.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show PostgrestException, SupabaseClient;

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

    setUp(() async {
      requests = [];
      bodies = [];
      rowExists = true;
      storageWorks = true;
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
        if (path.startsWith('/rest/') && !rowExists) {
          response.statusCode = 406;
          response.write(
            jsonEncode({'code': 'PGRST116', 'message': 'no rows'}),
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
      await repository.saveCoverPhoto('r1', CoverPhoto.fromBytes(jpeg)!);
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
    expect(CoverPhoto.fromBytes(jpeg)!.contentType, 'image/jpeg');
    final webp = Uint8List.fromList('RIFF1234WEBPVP8 '.codeUnits);
    expect(CoverPhoto.fromBytes(webp)!.contentType, 'image/webp');
    final svg = Uint8List.fromList('<svg xmlns="x"></svg>'.codeUnits);
    expect(CoverPhoto.fromBytes(svg), isNull);
    expect(CoverPhoto.fromBytes(Uint8List(0)), isNull);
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
