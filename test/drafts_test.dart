import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartbite/data/repositories/admin_repository.dart';
import 'package:smartbite/data/repositories/restaurant_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import 'fakes.dart'; // OFFLINE

// A small local server stands in for Supabase. It answers like Supabase does
// for an admin: drafts are included, unless the app asks for published only.

const rows = [
  {'id': '1', 'name': 'Open Cafe', 'status': 'published'},
  {'id': '2', 'name': 'Secret Draft', 'status': 'draft'},
];

void main() {
  late HttpServer server;
  late SupabaseClient client;

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) {
      final status = request.uri.queryParameters['status'];
      final answer = [
        for (final row in rows)
          if (status == null || status == 'eq.${row['status']}')
            {
              ...row,
              'category': 'desi',
              'area': 'Gulberg',
              'cuisines': <String>[],
              'opening_hours': <String, dynamic>{},
              'availability_status': 'open',
              'availability_updated_at': '2026-12-01T10:00:00Z',
              'is_sample': false,
              'menus': <dynamic>[],
              'deals': <dynamic>[],
              'restaurant_links': <dynamic>[],
            },
      ];
      request.response
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(answer))
        ..close();
    });
    client = SupabaseClient('http://127.0.0.1:${server.port}', 'test-key');
  });

  tearDown(() async {
    await client.dispose();
    await server.close(force: true);
  });

  test('Home and Explore never get drafts, also not for an admin', () async {
    final list = await RestaurantRepository(
      client,
      FakeSavedRestaurants(null), // OFFLINE
    ).getPublishedRestaurants();
    expect(list.map((r) => r.name), ['Open Cafe']);
  });

  test('The admin list has drafts, marked as not published', () async {
    final list = await AdminRepository(client).getAllRestaurants();
    expect(
      {for (final r in list) r.name: r.isPublished},
      {'Open Cafe': true, 'Secret Draft': false},
    );
  });
}
