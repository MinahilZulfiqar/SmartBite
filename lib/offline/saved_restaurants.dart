import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../data/models/restaurant.dart';

// Offline browsing. Everything for this feature is in the lib/offline folder.
// Lines in other files that use it are marked with the word OFFLINE.
//
// To remove the feature:
// 1. Delete lib/offline and test/offline_test.dart.
// 2. Search the project for OFFLINE and delete those lines. Between
//    "OFFLINE start" and "OFFLINE end", delete everything.
// 3. Search for WithOfflineBanner(child: ...) and keep only the page inside.
// 4. Run: flutter pub remove path_provider

/// Restaurants from the phone, and when they were loaded from Supabase.
typedef SavedData = ({List<Restaurant> restaurants, DateTime savedAt});

/// Keeps the last loaded restaurants in one JSON file, for offline browsing.
/// A problem with the file never stops the app: it just loads again.
class SavedRestaurants {
  SavedRestaurants({this.getFolder = getApplicationSupportDirectory});

  /// The app's own private folder. Tests use another folder.
  final Future<Directory> Function() getFolder;

  Future<File> _file() async =>
      File('${(await getFolder()).path}/restaurants.json');

  /// [rows] is the answer from Supabase, saved as it is. So the file is read
  /// with the same Restaurant.fromJson as new data.
  Future<void> save(List<Map<String, dynamic>> rows, DateTime savedAt) async {
    if (kIsWeb) return; // Chrome has no files, so nothing is saved there
    try {
      final file = await _file();
      // Write a second file first, then swap. If the app is closed halfway,
      // the old file is still complete.
      final newFile = File('${file.path}.new');
      await newFile.writeAsString(
        jsonEncode({
          'saved_at': savedAt.toUtc().toIso8601String(),
          'restaurants': rows,
        }),
        flush: true,
      );
      await newFile.rename(file.path);
    } catch (error) {
      debugPrint('Could not save restaurants: $error');
    }
  }

  /// Null when nothing is saved yet, or when the file is damaged.
  Future<SavedData?> read() async {
    if (kIsWeb) return null;
    try {
      final file = await _file();
      if (!await file.exists()) return null;
      final json = jsonDecode(await file.readAsString()) as Map;
      return (
        restaurants: [
          for (final row in json['restaurants'] as List)
            Restaurant.fromJson(row as Map<String, dynamic>),
        ],
        savedAt: DateTime.parse(json['saved_at'] as String).toLocal(),
      );
    } catch (error) {
      debugPrint('Could not read saved restaurants: $error');
      return null;
    }
  }
}

final savedRestaurantsProvider = Provider((ref) => SavedRestaurants());

/// When the restaurants on the screen were loaded from Supabase. The offline
/// banner shows it.
class DataTimeNotifier extends Notifier<DateTime?> {
  @override
  DateTime? build() => null;

  void set(DateTime time) => state = time;
}

final dataTimeProvider = NotifierProvider<DataTimeNotifier, DateTime?>(
  DataTimeNotifier.new,
);
