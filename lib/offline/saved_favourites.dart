import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

/// Keeps the ids of the favourite restaurants in a small file, for offline
/// browsing. The restaurants themselves are in the file of saved_restaurants.
/// A problem with the file never stops the app.
class SavedFavourites {
  SavedFavourites({this.getFolder = getApplicationSupportDirectory});

  /// The app's own private folder. Tests use another folder.
  final Future<Directory> Function() getFolder;

  Future<File> _file() async =>
      File('${(await getFolder()).path}/favourites.json');

  /// The user id is saved too, so nobody ever sees the favourites of another
  /// person who used the same phone.
  Future<void> save(String userId, Set<String> ids) async {
    if (kIsWeb) return; // Chrome has no files
    try {
      await (await _file()).writeAsString(
        jsonEncode({'user_id': userId, 'restaurant_ids': ids.toList()}),
        flush: true,
      );
    } catch (error) {
      debugPrint('Could not save favourites: $error');
    }
  }

  /// Null when nothing is saved for this user, or when the file is damaged.
  Future<Set<String>?> read(String userId) async {
    if (kIsWeb) return null;
    try {
      final file = await _file();
      if (!await file.exists()) return null;
      final json = jsonDecode(await file.readAsString()) as Map;
      if (json['user_id'] != userId) return null;
      return {...(json['restaurant_ids'] as List).cast<String>()};
    } catch (error) {
      debugPrint('Could not read saved favourites: $error');
      return null;
    }
  }

  /// After a logout.
  Future<void> clear() async {
    if (kIsWeb) return;
    try {
      final file = await _file();
      if (await file.exists()) await file.delete();
    } catch (error) {
      debugPrint('Could not clear favourites: $error');
    }
  }
}

final savedFavouritesProvider = Provider((ref) => SavedFavourites());
