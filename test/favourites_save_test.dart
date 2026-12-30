import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartbite/data/repositories/favourites_repository.dart';
import 'package:smartbite/offline/saved_favourites.dart'; // OFFLINE
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

/// Checks the real requests to Supabase, with a small server on this computer,
/// and the real file on the phone.
void main() {
  group('Requests', () {
    late HttpServer server;
    late SupabaseClient client;
    late FavouritesRepository repository;
    final requests = <String>[];
    Object? body;
    String? prefer;
    var status = 200;

    setUp(() async {
      requests.clear();
      status = 200;
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        requests.add('${request.method} ${request.uri}');
        prefer = request.headers.value('prefer');
        final text = await utf8.decodeStream(request);
        body = text.isEmpty ? null : jsonDecode(text);
        request.response
          ..statusCode = status
          ..headers.contentType = ContentType.json
          ..write(
            status == 200
                ? '[{"restaurant_id":"b"},{"restaurant_id":"a"}]'
                : '{"message":"no"}',
          );
        await request.response.close();
      });
      client = SupabaseClient('http://127.0.0.1:${server.port}', 'key');
      repository = FavouritesRepository(client);
    });
    tearDown(() async {
      await client.dispose();
      await server.close(force: true);
    });

    test('Loads only my favourites, the newest first', () async {
      expect((await repository.getIds('me')).toList(), ['b', 'a']);
      expect(requests.single, startsWith('GET /rest/v1/favorites'));
      expect(requests.single, contains('user_id=eq.me'));
      expect(requests.single, contains('order=created_at.desc'));
    });

    test('Adding twice is safe', () async {
      await repository.add('me', 'a');
      expect(requests.single, startsWith('POST /rest/v1/favorites'));
      expect(body, {'user_id': 'me', 'restaurant_id': 'a'});
      expect(prefer, contains('resolution=ignore-duplicates'));
    });

    test('Removes one favourite of one person', () async {
      await repository.remove('me', 'a');
      expect(requests.single, startsWith('DELETE /rest/v1/favorites'));
      expect(requests.single, contains('user_id=eq.me'));
      expect(requests.single, contains('restaurant_id=eq.a'));
    });

    test('A refused change gives an error', () async {
      status = 403;
      await expectLater(repository.add('me', 'a'), throwsA(anything));
    });
  });

  // OFFLINE start
  group('The file on the phone', () {
    late Directory folder;
    late SavedFavourites saved;

    setUp(() async {
      folder = await Directory.systemTemp.createTemp('favourites');
      saved = SavedFavourites(getFolder: () async => folder);
    });
    tearDown(() => folder.delete(recursive: true));

    test('Keeps the order, only for the same person', () async {
      expect(await saved.read('me'), isNull);
      await saved.save('me', {'b', 'a'});
      expect((await saved.read('me'))!.toList(), ['b', 'a']);
      expect(await saved.read('someone else'), isNull);
    });

    test('Clear removes the file, also when there is none', () async {
      await saved.save('me', {'a'});
      await saved.clear();
      expect(folder.listSync(), isEmpty);
      await saved.clear();
    });

    test('A damaged file is ignored', () async {
      await File('${folder.path}/favourites.json').writeAsString('{"user_');
      expect(await saved.read('me'), isNull);
    });
  });
  // OFFLINE end
}
