import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show Supabase, SupabaseClient;

import '../../offline/reload_on_reopen.dart'; // OFFLINE
import '../../offline/saved_favourites.dart'; // OFFLINE
import 'auth_repository.dart';

/// The only place that talks to Supabase about favourites. The security rules
/// make sure that people can read and change only their own.
class FavouritesRepository {
  FavouritesRepository(this._client);

  final SupabaseClient _client;

  static const _timeout = Duration(seconds: 15);

  /// The ids of the favourite restaurants, the newest first.
  Future<Set<String>> getIds(String userId) async {
    final rows = await _client
        .from('favorites')
        .select('restaurant_id')
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .timeout(_timeout);
    return {for (final row in rows) row['restaurant_id'] as String};
  }

  /// If it is already a favourite, nothing happens. So trying again is safe.
  Future<void> add(String userId, String restaurantId) => _client
      .from('favorites')
      .upsert({
        'user_id': userId,
        'restaurant_id': restaurantId,
      }, ignoreDuplicates: true)
      .timeout(_timeout);

  Future<void> remove(String userId, String restaurantId) => _client
      .from('favorites')
      .delete()
      .eq('user_id', userId)
      .eq('restaurant_id', restaurantId)
      .timeout(_timeout);
}

final favouritesRepositoryProvider = Provider(
  (ref) => FavouritesRepository(Supabase.instance.client),
);

/// The ids of the favourite restaurants. Every heart in the app uses this list.
/// It is empty for a guest.
class FavouritesNotifier extends AsyncNotifier<Set<String>> {
  /// Hearts that were tapped while the list was loading. The loaded list may
  /// not have them yet.
  final _tapped = <String, bool>{};

  /// Restaurants that are being saved now.
  final _saving = <String>{};

  @override
  Future<Set<String>> build() async {
    final userId = ref.watch(userIdProvider);
    final repository = ref.watch(favouritesRepositoryProvider);
    if (userId == null) {
      _tapped.clear();
      return {};
    }
    // Keep only the hearts that are still being saved
    _tapped.removeWhere((id, _) => !_saving.contains(id));
    reloadOnReopen(ref); // OFFLINE

    // OFFLINE start: first show the favourites that are saved on the phone
    if (state.value?.isEmpty ?? true) {
      final saved = await ref.read(savedFavouritesProvider).read(userId);
      if (saved != null && ref.mounted) state = AsyncData(_withTapped(saved));
    }
    // OFFLINE end

    try {
      final ids = _withTapped(await repository.getIds(userId));
      _saveOnPhone(userId, ids); // OFFLINE
      return ids;
    } catch (error) {
      debugPrint('Could not load favourites: $error');
      rethrow;
    }
  }

  /// Changes the heart at once and saves it afterwards. If saving fails, the
  /// heart changes back and this gives an error, so the screen can show a
  /// message.
  Future<void> change(String restaurantId, {required bool isFavourite}) async {
    final userId = ref.read(userIdProvider);
    if (userId == null) return;
    // A second tap waits for the first one, so they cannot arrive mixed up
    if (!_saving.add(restaurantId)) return;

    try {
      _show(restaurantId, isFavourite);
      final repository = ref.read(favouritesRepositoryProvider);
      isFavourite
          ? await repository.add(userId, restaurantId)
          : await repository.remove(userId, restaurantId);
      _saveOnPhone(userId, state.value ?? {}); // OFFLINE
    } catch (error) {
      debugPrint('Change favourite: $error');
      // Not after a logout: then the list belongs to nobody
      if (ref.read(userIdProvider) == userId) _show(restaurantId, !isFavourite);
      rethrow;
    } finally {
      _saving.remove(restaurantId);
    }
  }

  void _show(String restaurantId, bool isFavourite) {
    _tapped[restaurantId] = isFavourite;
    state = AsyncData(_withTapped(state.value ?? {}));
  }

  /// [ids] with the tapped hearts. A new favourite comes first.
  Set<String> _withTapped(Set<String> ids) => {
    for (final MapEntry(:key, :value) in _tapped.entries)
      if (value && !ids.contains(key)) key,
    for (final id in ids)
      if (_tapped[id] ?? true) id,
  };

  // OFFLINE start
  void _saveOnPhone(String userId, Set<String> ids) {
    // The person may have logged out while we were waiting
    if (ref.read(authRepositoryProvider).userId != userId) return;
    ref.read(savedFavouritesProvider).save(userId, ids);
  }

  // OFFLINE end
}

final favouritesProvider =
    AsyncNotifierProvider<FavouritesNotifier, Set<String>>(
      FavouritesNotifier.new,
      retry: (retryCount, error) => null,
    );
