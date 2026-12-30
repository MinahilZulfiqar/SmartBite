import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show
        FileOptions,
        FunctionException,
        PostgrestException,
        StorageException,
        Supabase,
        SupabaseClient;

import '../models/admin_deal.dart';
import '../models/admin_menu.dart';
import '../models/admin_restaurant.dart';
import '../models/deal.dart';
import '../models/draft_plan.dart';
import '../models/menu.dart';
import '../models/menu_draft.dart';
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
  // A little longer than Groq and Gemini together (40 + 40 seconds)
  static const _scanTimeout = Duration(seconds: 110);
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
          menus(id, menu_items(name, section)), deals(id)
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
  Future<void> saveCoverPhoto(String id, PhotoFile photo) async {
    final url = await _upload(id, 'cover', photo);
    await _setCoverUrl(id, url);
    await _deletePhotos(id, onlyCovers: true, except: url.split('/').last);
  }

  /// Uploads a photo and returns its public link.
  Future<String> _upload(
    String restaurantId,
    String kind,
    PhotoFile photo,
  ) async {
    // A new name every time, so phones do not keep showing the old photo.
    // Each restaurant has its own folder, which makes cleaning up easy.
    final time = DateTime.now().millisecondsSinceEpoch;
    final path = '$restaurantId/$kind-$time.${photo.extension}';
    final storage = _client.storage.from('photos');
    await storage
        .uploadBinary(
          path,
          photo.bytes,
          fileOptions: FileOptions(contentType: photo.contentType),
        )
        .timeout(_photoTimeout);
    return storage.getPublicUrl(path);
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

  static const _dealColumns = '''
    id, title, description, discount_percent, deal_type, bank_name,
    promo_code, starts_on, ends_on
  ''';

  /// The deals of all restaurants, also of drafts.
  Future<List<AdminDeal>> getAllDeals() async {
    final rows = await _client
        .from('deals')
        .select('$_dealColumns, restaurants(id, name, status)')
        .order('title', ascending: true)
        .timeout(_timeout);
    return [for (final row in rows) AdminDeal.fromJson(row)];
  }

  /// All deals of one restaurant, also ended ones. DealGroups sorts them by
  /// date.
  Future<List<Deal>> getDeals(String restaurantId) async {
    final rows = await _client
        .from('deals')
        .select(_dealColumns)
        .eq('restaurant_id', restaurantId)
        .order('title', ascending: true)
        .timeout(_timeout);
    return [for (final row in rows) Deal.fromJson(row)];
  }

  Future<void> saveDeal(String restaurantId, Deal deal, {required bool isNew}) {
    final table = _client.from('deals');
    final row = {...deal.toJson(), 'restaurant_id': restaurantId};
    // The form makes the id. With "upsert", trying again after bad internet
    // changes the same row and does not add a copy.
    final change = isNew
        ? table.upsert(row)
        : table.update(row).eq('id', deal.id);
    return change.select('id').single().timeout(_timeout);
  }

  Future<void> deleteDeal(String dealId) => _client
      .from('deals')
      .delete()
      .eq('id', dealId)
      .select('id')
      .single()
      .timeout(_timeout);

  Future<AdminMenu> getMenu(String restaurantId) async {
    final row = await _client
        .from('restaurants')
        .select('''
          name, category,
          menus(id, name, menu_items(
            id, name, description, section, course, serves, portion, price,
            price_verified_at, image_url, is_available
          ))
        ''')
        .eq('id', restaurantId)
        // The same order as on the public menu page
        .order('sort_order', referencedTable: 'menus', ascending: true)
        .order(
          'created_at',
          referencedTable: 'menus.menu_items',
          ascending: true,
        )
        .order('section', referencedTable: 'menus.menu_items', ascending: true)
        .order('name', referencedTable: 'menus.menu_items', ascending: true)
        .single()
        .timeout(_timeout);
    return AdminMenu.fromJson(row);
  }

  /// Adds or changes a dish. All its portions are sent together, so either all
  /// of them are saved or none.
  Future<void> saveDish(String restaurantId, DishChanges changes) async {
    final menuId = changes.menuId ?? await _createMenu(restaurantId);
    final photo = changes.newPhoto;
    final newUrl = photo == null
        ? null
        : await _upload(restaurantId, 'dish', photo);

    // "upsert" adds rows with a new id and changes rows with a known id. The
    // form makes the ids, so sending the same dish twice never adds a copy.
    final saved = await _client
        .from('menu_items')
        .upsert([
          for (final item in changes.items)
            {
              ...item.toJson(menuId: menuId),
              'image_url': newUrl ?? item.imageUrl,
            },
        ])
        .select('id')
        .timeout(_timeout);
    _expectRows(saved, changes.items.length);

    if (changes.removedItemIds.isNotEmpty) {
      await _client
          .from('menu_items')
          .delete()
          .inFilter('id', changes.removedItemIds)
          .timeout(_timeout);
    }
    final oldUrl = changes.oldPhotoUrl;
    if (newUrl != null || changes.items.every((i) => i.imageUrl != oldUrl)) {
      await _deletePhotoAt(restaurantId, oldUrl);
    }
  }

  /// Every restaurant needs a menu before it can have dishes. If it was made a
  /// moment ago, this gives back the same one.
  Future<String> _createMenu(String restaurantId) async {
    final row = await _client
        .from('menus')
        .upsert({
          'restaurant_id': restaurantId,
          'name': 'Main menu',
        }, onConflict: 'restaurant_id,name')
        .select('id')
        .single()
        .timeout(_timeout);
    return row['id'] as String;
  }

  /// The admin has just checked the whole menu at the restaurant, so every
  /// price gets the date of today.
  Future<void> markMenuChecked(List<String> menuIds) async {
    final rows = await _client
        .from('menu_items')
        .update({'price_verified_at': DateTime.now().toUtc().toIso8601String()})
        .inFilter('menu_id', menuIds)
        .select('id')
        .timeout(_timeout);
    if (rows.isEmpty) _expectRows(rows, 1); // nothing was changed
  }

  Future<void> deleteDish(String restaurantId, AdminDish dish) async {
    final rows = await _client
        .from('menu_items')
        .delete()
        .inFilter('id', [for (final item in dish.items) item.id])
        .select('id')
        .timeout(_timeout);
    _expectRows(rows, dish.items.length);
    await _deletePhotoAt(restaurantId, dish.imageUrl);
  }

  /// The same idea as "single()" above, for more than one row.
  void _expectRows(List<dynamic> rows, int count) {
    if (rows.length != count) {
      throw PostgrestException(
        message: 'Expected $count rows, got ${rows.length}',
        code: 'PGRST116',
      );
    }
  }

  /// Deletes one photo by its link. Links from outside our bucket are ignored.
  Future<void> _deletePhotoAt(String restaurantId, String? url) async {
    if (url == null || !url.contains('/photos/$restaurantId/')) return;
    try {
      await _client.storage
          .from('photos')
          .remove(['$restaurantId/${url.split('/').last}'])
          .timeout(_timeout);
    } catch (error) {
      debugPrint('Could not delete old photo: $error');
    }
  }

  /// Sends a photo of a printed menu and the text that the phone read. Our
  /// Supabase function "scan-menu" asks the AI and saves a draft. Returns the id
  /// of the draft.
  Future<String> scanMenu(
    String restaurantId,
    PhotoFile photo,
    String text,
  ) async {
    final time = DateTime.now().millisecondsSinceEpoch;
    final path = '$restaurantId/menu-$time.${photo.extension}';
    final storage = _client.storage.from('menu-scans'); // private
    await storage
        .uploadBinary(
          path,
          photo.bytes,
          fileOptions: FileOptions(contentType: photo.contentType),
        )
        .timeout(_photoTimeout);
    try {
      final response = await _client.functions
          .invoke(
            'scan-menu',
            body: {
              'restaurant_id': restaurantId,
              'image_path': path,
              // The function accepts at most 20,000 letters
              'raw_text': text.length > 20000 ? text.substring(0, 20000) : text,
            },
          )
          .timeout(_scanTimeout);
      return (response.data as Map<String, dynamic>)['id'] as String;
    } on FunctionException catch (error) {
      // The function said no, so there is no draft that needs this photo. When
      // the internet stops (status 0), we cannot know that, so it stays.
      if (error.status != 0) {
        try {
          await storage.remove([path]).timeout(_timeout);
        } catch (error) {
          debugPrint('Could not delete menu photo: $error');
        }
      }
      rethrow;
    }
  }

  /// The menu drafts that nobody has approved yet, newest first.
  Future<List<MenuDraft>> getDrafts(String restaurantId) async {
    final rows = await _client
        .from('ocr_extractions')
        .select('id, image_path, created_at, draft_items')
        .eq('restaurant_id', restaurantId)
        .eq('status', 'pending')
        .order('created_at', ascending: false)
        .timeout(_timeout);
    return rows.map(MenuDraft.fromJson).toList();
  }

  Future<void> saveDraft(String draftId, List<DraftDish> dishes) => _client
      .from('ocr_extractions')
      .update({
        'draft_items': [for (final dish in dishes) dish.toJson()],
      })
      .eq('id', draftId)
      .eq('status', 'pending') // an approved draft must stay as it was
      .select('id')
      .single()
      .timeout(_timeout);

  /// Adds the chosen dishes of a draft to the menu and closes the draft.
  ///
  /// The rows keep the ids of the draft. So when the internet stops halfway,
  /// trying again changes the same rows and never adds a dish twice.
  Future<void> approveDraft(
    String restaurantId,
    String draftId,
    DraftPlan plan,
  ) async {
    // Also saves the ids, for a draft that nobody has changed
    await saveDraft(draftId, [for (final line in plan.lines) line.dish]);
    final rows = plan.rows;
    final newMenuId = rows.any((row) => row.menuId == null)
        ? await _createMenu(restaurantId)
        : null;
    // One request, so either all dishes are saved or none
    final saved = await _client
        .from('menu_items')
        .upsert([
          for (final (:menuId, :item) in rows)
            item.toJson(menuId: menuId ?? newMenuId!),
        ])
        .select('id')
        .timeout(_timeout);
    _expectRows(saved, rows.length);

    await _client
        .from('ocr_extractions')
        .update({
          'status': 'approved',
          'reviewed_at': DateTime.now().toUtc().toIso8601String(),
          'reviewed_by': _client.auth.currentUser?.id,
        })
        .eq('id', draftId)
        .select('id')
        .single()
        .timeout(_timeout);
  }

  /// The bucket is private, so there is no link for this photo.
  Future<Uint8List> getDraftPhoto(String path) =>
      _client.storage.from('menu-scans').download(path).timeout(_photoTimeout);

  Future<void> deleteDraft(MenuDraft draft) async {
    await _client
        .from('ocr_extractions')
        .delete()
        .eq('id', draft.id)
        .select('id')
        .single()
        .timeout(_timeout);
    try {
      await _client.storage
          .from('menu-scans')
          .remove([draft.photoPath])
          .timeout(_timeout);
    } catch (error) {
      debugPrint('Could not delete menu photo: $error');
    }
  }
}

/// What the dish form wants to save.
class DishChanges {
  const DishChanges({
    required this.menuId,
    required this.items,
    this.removedItemIds = const [],
    this.newPhoto,
    this.oldPhotoUrl,
  });

  final String? menuId; // null = the restaurant has no menu yet
  final List<MenuItem> items; // one for each portion
  final List<String> removedItemIds; // portions that were taken away
  final PhotoFile? newPhoto;

  /// The photo from before. It is deleted when no item uses it any more.
  final String? oldPhotoUrl;
}

/// A photo that is ready to upload. The bucket accepts only these three types.
class PhotoFile {
  const PhotoFile._(this.bytes, this.contentType, this.extension);

  /// Null when the file is not a JPEG, PNG or WebP. Every file type starts
  /// with its own fixed bytes, so this is safer than trusting the file name.
  static PhotoFile? fromBytes(Uint8List bytes) {
    bool has(int start, List<int> values) =>
        bytes.length > start + values.length &&
        listEquals(bytes.sublist(start, start + values.length), values);

    if (has(0, [0xFF, 0xD8, 0xFF])) {
      return PhotoFile._(bytes, 'image/jpeg', 'jpg');
    }
    if (has(0, [0x89, 0x50, 0x4E, 0x47])) {
      return PhotoFile._(bytes, 'image/png', 'png');
    }
    if (has(8, 'WEBP'.codeUnits)) {
      return PhotoFile._(bytes, 'image/webp', 'webp');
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

/// All dishes of one restaurant.
final adminMenuProvider = FutureProvider.autoDispose.family<AdminMenu, String>((
  ref,
  restaurantId,
) async {
  try {
    return await ref.watch(adminRepositoryProvider).getMenu(restaurantId);
  } catch (error) {
    debugPrint('Could not load menu $restaurantId: $error');
    rethrow;
  }
}, retry: (retryCount, error) => null);

/// The menu drafts of one restaurant that wait for a check.
final adminDraftsProvider = FutureProvider.autoDispose
    .family<List<MenuDraft>, String>((ref, restaurantId) async {
      try {
        return await ref.watch(adminRepositoryProvider).getDrafts(restaurantId);
      } catch (error) {
        debugPrint('Could not load drafts $restaurantId: $error');
        rethrow;
      }
    }, retry: (retryCount, error) => null);

/// The photo of a printed menu.
final draftPhotoProvider = FutureProvider.autoDispose.family<Uint8List, String>(
  (ref, path) => ref.watch(adminRepositoryProvider).getDraftPhoto(path),
  retry: (retryCount, error) => null,
);

/// All deals of one restaurant.
final adminDealsProvider = FutureProvider.autoDispose
    .family<List<Deal>, String>((ref, restaurantId) async {
      try {
        return await ref.watch(adminRepositoryProvider).getDeals(restaurantId);
      } catch (error) {
        debugPrint('Could not load deals $restaurantId: $error');
        rethrow;
      }
    }, retry: (retryCount, error) => null);

/// The deals of all restaurants.
final adminAllDealsProvider = FutureProvider.autoDispose<List<AdminDeal>>((
  ref,
) async {
  try {
    return await ref.watch(adminRepositoryProvider).getAllDeals();
  } catch (error) {
    debugPrint('Could not load all deals: $error');
    rethrow;
  }
}, retry: (retryCount, error) => null);

/// Call this after every change, so all screens show it, also Home and Explore.
/// After a delete, leave out [id], because there is nothing to load any more.
void reloadRestaurants(WidgetRef ref, {String? id}) {
  ref.invalidate(adminRestaurantsProvider);
  ref.invalidate(adminAllDealsProvider);
  ref.invalidate(publishedRestaurantsProvider);
  if (id != null) {
    ref.invalidate(adminRestaurantProvider(id));
    ref.invalidate(adminMenuProvider(id));
    ref.invalidate(adminDealsProvider(id));
  }
}

/// Turns an error of a menu scan into a message people can understand.
String scanErrorMessage(Object error) {
  if (error is FunctionException && error.status != 0) {
    final details = error.details;
    return switch (details is Map ? details['error'] : null) {
      'no_dishes' => 'No dishes found. Please use a photo of one menu page.',
      'ai_unavailable' =>
        'Both AI services are busy, or the menu is too long. Wait a minute and '
            'try again, or use a photo of a smaller part.',
      'login_needed' ||
      'admins_only' => 'This needs an admin account. Please log in again.',
      _ => 'Something went wrong. Please try again.',
    };
  }
  if (error is StorageException) {
    return 'Could not upload this photo. Please try another one.';
  }
  if (error is TimeoutException) {
    return 'This took too long. Check your internet and try again.';
  }
  return 'You need internet for this. Check your connection and try again.';
}

/// Turns a save error into a message people can understand.
String adminErrorMessage(Object error) {
  if (error is! PostgrestException) {
    return 'Not saved. You need internet for this. Check your connection and '
        'try again.';
  }
  return switch (error.code) {
    '23505' => 'This link is already added.', // must be unique
    // No row was changed, or the security rules said no
    'PGRST116' || '42501' =>
      'Not saved. It may be deleted already, or this account is not an admin.',
    _ => 'Not saved. Please check the fields and try again.',
  };
}
