import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show FileOptions, PostgrestException, Supabase, SupabaseClient;

import '../models/admin_restaurant.dart';
import '../models/restaurant_link.dart';
import 'restaurant_repository.dart';

/// Reads and changes restaurants for the admin screens, drafts included. It is
/// separate from RestaurantRepository, so drafts can never reach Home or
/// Explore.
///
/// The database checks the role again: for anyone who is not an admin, Row
/// Level Security leaves out the drafts and refuses every change.
class AdminRepository {
  AdminRepository(this._client);

  final SupabaseClient _client;

  static const _timeout = Duration(seconds: 15);
  static const _photoTimeout = Duration(seconds: 60); // for slow internet

  /// Published and draft restaurants, newest first.
  /// Supabase sends at most 1000 rows, which is far more than we need.
  Future<List<AdminRestaurant>> getAllRestaurants() async {
    final rows = await _client
        .from('restaurants')
        .select('id, name, category, area, status, cover_image_url')
        .order('created_at', ascending: false)
        .order('name', ascending: true) // when added at the same moment
        .timeout(_timeout);
    return rows.map(AdminRestaurant.fromJson).toList();
  }

  Future<AdminRestaurantPage> getRestaurant(String id) async {
    final row = await _client
        .from('restaurants')
        .select('''
          id, name, description, category, cuisines, area, address, phone,
          location, cover_image_url, opening_hours, status,
          availability_status,
          restaurant_links(id, link_type, label, url),
          menus(menu_items(id)), deals(id)
        ''')
        .eq('id', id)
        .single()
        .timeout(_timeout);
    return AdminRestaurantPage.fromJson(row);
  }

  // Every change below ends with "select().single()". Without it, changing a
  // row that is gone or not allowed would look like a success.

  /// Adds a new restaurant when [id] is null. Returns its id.
  Future<String> saveDetails(String? id, RestaurantDetails details) async {
    final table = _client.from('restaurants');
    final change = id == null
        ? table.insert(details.toJson())
        : table.update(details.toJson()).eq('id', id);
    final row = await change.select('id').single().timeout(_timeout);
    return row['id'] as String;
  }

  Future<void> setPublished(String id, bool isPublished) => _client
      .from('restaurants')
      .update({'status': isPublished ? 'published' : 'draft'})
      .eq('id', id)
      .select('id')
      .single()
      .timeout(_timeout);

  /// The database also deletes its menus, dishes, deals, links and reviews.
  Future<void> deleteRestaurant(String id) async {
    await _client
        .from('restaurants')
        .delete()
        .eq('id', id)
        .select('id')
        .single()
        .timeout(_timeout);
    await _deletePhotos(id);
  }

  /// Uploads a new cover photo and removes the old one.
  Future<void> saveCoverPhoto(String id, CoverPhoto photo) async {
    // A new name every time, so phones do not keep showing the old photo.
    // Each restaurant has its own folder, which makes cleaning up easy.
    final name =
        'cover-${DateTime.now().millisecondsSinceEpoch}.${photo.extension}';
    final storage = _client.storage.from('photos');
    await storage
        .uploadBinary(
          '$id/$name',
          photo.bytes,
          fileOptions: FileOptions(contentType: photo.contentType),
        )
        .timeout(_photoTimeout);
    await _setCoverUrl(id, storage.getPublicUrl('$id/$name'));
    await _deletePhotos(id, onlyCovers: true, except: name);
  }

  Future<void> removeCoverPhoto(String id) async {
    await _setCoverUrl(id, null);
    await _deletePhotos(id, onlyCovers: true);
  }

  Future<void> _setCoverUrl(String id, String? url) => _client
      .from('restaurants')
      .update({'cover_image_url': url})
      .eq('id', id)
      .select('id')
      .single()
      .timeout(_timeout);

  /// Cleans up files that are not used any more. If it fails, a file stays in
  /// Storage but nothing is wrong in the app, so we only write it down.
  Future<void> _deletePhotos(
    String id, {
    bool onlyCovers = false,
    String? except,
  }) async {
    try {
      final storage = _client.storage.from('photos');
      final files = await storage.list(path: id).timeout(_timeout);
      final old = [
        for (final file in files)
          if (file.name != except &&
              (!onlyCovers || file.name.startsWith('cover-')))
            '$id/${file.name}',
      ];
      if (old.isNotEmpty) await storage.remove(old).timeout(_timeout);
    } catch (error) {
      debugPrint('Could not delete old photos: $error');
    }
  }

  /// Adds a new link, or changes it when it already has an id.
  Future<void> saveLink(String restaurantId, RestaurantLink link) {
    final table = _client.from('restaurant_links');
    final row = {
      'restaurant_id': restaurantId,
      'link_type': link.type.name,
      'label': link.label,
      'url': link.url,
    };
    final id = link.id;
    final change = id == null
        ? table.insert(row)
        : table.update(row).eq('id', id);
    return change.select('id').single().timeout(_timeout);
  }

  Future<void> deleteLink(String linkId) => _client
      .from('restaurant_links')
      .delete()
      .eq('id', linkId)
      .select('id')
      .single()
      .timeout(_timeout);
}

/// A photo that is ready to upload. The bucket accepts only these three types.
class CoverPhoto {
  const CoverPhoto._(this.bytes, this.contentType, this.extension);

  /// Null when the file is not a JPEG, PNG or WebP. Every file type starts
  /// with its own fixed bytes, so this is safer than trusting the file name.
  static CoverPhoto? fromBytes(Uint8List bytes) {
    bool has(int start, List<int> values) =>
        bytes.length > start + values.length &&
        listEquals(bytes.sublist(start, start + values.length), values);

    if (has(0, [0xFF, 0xD8, 0xFF])) {
      return CoverPhoto._(bytes, 'image/jpeg', 'jpg');
    }
    if (has(0, [0x89, 0x50, 0x4E, 0x47])) {
      return CoverPhoto._(bytes, 'image/png', 'png');
    }
    if (has(8, 'WEBP'.codeUnits)) {
      return CoverPhoto._(bytes, 'image/webp', 'webp');
    }
    return null;
  }

  static const maxBytes = 5 * 1024 * 1024; // the same limit as the bucket

  final Uint8List bytes;
  final String contentType;
  final String extension;
}

final adminRepositoryProvider = Provider(
  (ref) => AdminRepository(Supabase.instance.client),
);

/// "autoDispose" forgets the list when the admin pages close, so they always
/// open with fresh numbers.
final adminRestaurantsProvider =
    FutureProvider.autoDispose<List<AdminRestaurant>>((ref) async {
      try {
        return await ref.watch(adminRepositoryProvider).getAllRestaurants();
      } catch (error) {
        debugPrint('Could not load admin restaurants: $error');
        rethrow;
      }
    }, retry: (retryCount, error) => null);

/// One restaurant. "family" means there is a separate one for each id.
final adminRestaurantProvider = FutureProvider.autoDispose
    .family<AdminRestaurantPage, String>((ref, id) async {
      try {
        return await ref.watch(adminRepositoryProvider).getRestaurant(id);
      } catch (error) {
        debugPrint('Could not load restaurant $id: $error');
        rethrow;
      }
    }, retry: (retryCount, error) => null);

/// Call this after every change, so all screens show it, also Home and Explore.
/// After a delete, leave out [id], because there is nothing to load any more.
void reloadRestaurants(WidgetRef ref, {String? id}) {
  ref.invalidate(adminRestaurantsProvider);
  ref.invalidate(publishedRestaurantsProvider);
  if (id != null) ref.invalidate(adminRestaurantProvider(id));
}

/// Turns a save error into a message people can understand.
String adminErrorMessage(Object error) {
  if (error is! PostgrestException) {
    return 'Not saved. Check your internet and try again.';
  }
  return switch (error.code) {
    '23505' => 'This link is already added.', // must be unique
    // No row was changed, or the security rules said no
    'PGRST116' || '42501' =>
      'Not saved. It may be deleted already, or this account is not an admin.',
    _ => 'Not saved. Please check the fields and try again.',
  };
}
