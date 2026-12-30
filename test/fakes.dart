import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_cache_manager/flutter_cache_manager.dart';
// MAP PAGE start
import 'package:flutter_map/flutter_map.dart'
    show TileCoordinates, TileLayer, TileProvider;
// MAP PAGE end
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart' show Fake;
import 'package:image_picker/image_picker.dart' show ImageSource, XFile;
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/core/utils/find_me.dart';
import 'package:smartbite/core/utils/internet.dart';
import 'package:smartbite/core/utils/open_link.dart';
import 'package:smartbite/core/utils/pick_photo.dart';
import 'package:smartbite/core/utils/read_menu_text.dart';
import 'package:smartbite/core/widgets/saved_photo.dart';
import 'package:smartbite/data/models/admin_deal.dart';
import 'package:smartbite/data/models/admin_menu.dart';
import 'package:smartbite/data/models/admin_restaurant.dart';
import 'package:smartbite/data/models/chat_search.dart';
import 'package:smartbite/data/models/deal.dart';
import 'package:smartbite/data/models/draft_plan.dart';
import 'package:smartbite/data/models/map_point.dart';
import 'package:smartbite/data/models/menu_draft.dart';
import 'package:smartbite/data/models/profile.dart';
import 'package:smartbite/data/models/restaurant.dart';
import 'package:smartbite/data/models/restaurant_link.dart';
import 'package:smartbite/data/repositories/admin_repository.dart';
import 'package:smartbite/data/repositories/auth_repository.dart';
import 'package:smartbite/data/repositories/chat_repository.dart';
import 'package:smartbite/data/repositories/favourites_repository.dart';
import 'package:smartbite/data/repositories/restaurant_repository.dart';
import 'package:smartbite/features/map/map_provider.dart'; // MAP PAGE
import 'package:smartbite/main.dart';
import 'package:smartbite/offline/saved_favourites.dart'; // OFFLINE
import 'package:smartbite/offline/saved_restaurants.dart'; // OFFLINE
import 'package:supabase_flutter/supabase_flutter.dart' show AuthChangeEvent;

// These stand in for Supabase, so tests need no internet or keys.

class FakeRestaurantRepository implements RestaurantRepository {
  FakeRestaurantRepository(this.load);

  Future<List<Restaurant>> Function() load;

  @override
  Future<List<Restaurant>> getPublishedRestaurants() => load();
}

// OFFLINE start
/// Stands in for the file on the phone. [data] is null when it is empty.
class FakeSavedRestaurants extends SavedRestaurants {
  FakeSavedRestaurants(this.data);

  final SavedData? data;

  @override
  Future<SavedData?> read() async => data;

  @override
  Future<void> save(List<Map<String, dynamic>> rows, DateTime savedAt) async {}
}

/// Stands in for the favourites file. [data] is null when there is no file.
class FakeSavedFavourites extends SavedFavourites {
  ({String userId, Set<String> ids})? data;

  @override
  Future<Set<String>?> read(String userId) async =>
      data?.userId == userId ? data!.ids : null;

  @override
  Future<void> save(String userId, Set<String> ids) async =>
      data = (userId: userId, ids: ids);

  @override
  Future<void> clear() async => data = null;
}
// OFFLINE end

/// The photos that people have seen before, as address and file content. All
/// other photos fail, like on a phone without internet.
class FakePhotoCache extends Fake implements BaseCacheManager {
  FakePhotoCache([this.photos = const {}]);

  Map<String, Uint8List> photos;

  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool? withProgress,
  }) async* {
    final photo = photos[url];
    if (photo == null) throw Exception('no internet');
    final file = await MemoryCacheSystem().createFile('photo');
    await file.writeAsBytes(photo);
    yield FileInfo(file, FileSource.Cache, DateTime(2100), url);
  }
}

// MAP PAGE start
/// An empty picture instead of the map, so tests never load OpenStreetMap.
class FakeMapTiles extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(TileProvider.transparentImage);
}
// MAP PAGE end

class FakeChatRepository implements ChatRepository {
  /// What the AI understands from a message, and what it replies.
  Future<ChatFilters> Function(String message) onUnderstand = (_) async =>
      const ChatFilters(isAboutFood: false);
  Future<String> Function() onReply = () async => 'A reply from the AI.';

  /// What the app sent, in order.
  final messages = <String>[];
  final earlier = <ChatFilters?>[];
  final facts = <Map<String, dynamic>>[];
  List<String> areas = [];

  @override
  Future<ChatFilters> understand(
    String message, {
    required List<String> areas,
    ChatFilters? earlier,
  }) {
    messages.add(message);
    this.earlier.add(earlier);
    this.areas = areas;
    return onUnderstand(message);
  }

  @override
  Future<String> writeReply(String message, Map<String, dynamic> facts) {
    this.facts.add(facts);
    return onReply();
  }
}

/// Stands in for the favorites table.
class FakeFavouritesRepository implements FavouritesRepository {
  FakeFavouritesRepository([this.ids = const {}]);

  Set<String> ids;

  /// Let a test decide when, and if, loading and saving are finished.
  Future<void> Function() onLoad = () async {};
  Future<void> Function() onSave = () async {};

  final calls = <String>[];

  @override
  Future<Set<String>> getIds(String userId) async {
    final loaded = ids; // like a slow answer: without later changes
    await onLoad();
    return loaded;
  }

  @override
  Future<void> add(String userId, String restaurantId) async {
    calls.add('add $restaurantId');
    await onSave();
    ids = {restaurantId, ...ids};
  }

  @override
  Future<void> remove(String userId, String restaurantId) async {
    calls.add('remove $restaurantId');
    await onSave();
    ids = {...ids}..remove(restaurantId);
  }
}

class FakeAdminRepository implements AdminRepository {
  FakeAdminRepository(this.load);

  Future<List<AdminRestaurant>> Function() load;

  /// How often the admin list was asked for.
  int loads = 0;

  @override
  Future<List<AdminRestaurant>> getAllRestaurants() {
    loads++;
    return load();
  }

  /// What the restaurant page shows.
  AdminRestaurantPage? page;

  /// If set, the next changes fail with this error.
  Object? error;

  /// If set, only the photo upload fails.
  Object? photoError;

  /// What the screens changed, in order.
  final calls = <String>[];
  RestaurantDetails? savedDetails;
  RestaurantLink? savedLink;

  void _record(String call) {
    if (error != null) throw error!;
    calls.add(call);
  }

  @override
  Future<AdminRestaurantPage> getRestaurant(String id) async =>
      page ?? (throw Exception('no page'));

  @override
  Future<String> saveDetails(String? id, RestaurantDetails details) async {
    _record('save $id');
    savedDetails = details;
    return id ?? 'new-id';
  }

  @override
  Future<void> setPublished(String id, bool isPublished) async =>
      _record('publish $id $isPublished');

  @override
  Future<void> deleteRestaurant(String id) async => _record('delete $id');

  @override
  Future<void> saveCoverPhoto(String id, PhotoFile photo) async {
    if (photoError != null) throw photoError!;
    _record('photo $id ${photo.contentType}');
  }

  @override
  Future<void> removeCoverPhoto(String id) async => _record('no photo $id');

  @override
  Future<void> saveLink(String restaurantId, RestaurantLink link) async {
    _record('link $restaurantId ${link.id}');
    savedLink = link;
  }

  /// What the menu page shows.
  AdminMenu menu = const AdminMenu(
    restaurantName: 'Lahori Dera',
    category: Category.desi,
  );
  DishChanges? savedDish;

  @override
  Future<AdminMenu> getMenu(String restaurantId) async => menu;

  @override
  Future<void> saveDish(String restaurantId, DishChanges changes) async {
    savedDish = changes; // also when it fails, to compare two tries
    _record('dish ${changes.items.first.name}');
  }

  @override
  Future<void> markMenuChecked(List<String> menuIds) async =>
      _record('checked ${menuIds.join(' ')}');

  @override
  Future<void> deleteDish(String restaurantId, AdminDish dish) async =>
      _record('delete dish ${dish.name}');

  /// The id of the draft that the AI made from a menu photo.
  Future<String> Function() onScan = () async => 'd1';

  @override
  Future<String> scanMenu(String restaurantId, PhotoFile photo, String text) {
    calls.add('scan $restaurantId ${photo.contentType} $text');
    return onScan();
  }

  List<MenuDraft> drafts = [];
  List<DraftDish>? savedDraft;

  /// Lets a test decide when, and if, saving a draft is finished.
  Future<void> Function() onSaveDraft = () async {};

  @override
  Future<List<MenuDraft>> getDrafts(String restaurantId) async => drafts;

  @override
  Future<void> saveDraft(String draftId, List<DraftDish> dishes) async {
    _record('save draft $draftId');
    await onSaveDraft();
    savedDraft = dishes;
  }

  DraftPlan? approved;

  @override
  Future<void> approveDraft(
    String restaurantId,
    String draftId,
    DraftPlan plan,
  ) async {
    _record('approve $restaurantId $draftId');
    approved = plan;
    drafts = [
      for (final other in drafts)
        if (other.id != draftId) other,
    ];
  }

  @override
  Future<void> deleteDraft(MenuDraft draft) async {
    _record('delete draft ${draft.id}');
    drafts = [
      for (final other in drafts)
        if (other.id != draft.id) other,
    ];
  }

  @override
  Future<Uint8List> getDraftPhoto(String path) async => base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGA'
    'WjR9awAAAABJRU5ErkJggg==',
  );

  /// What the deals page shows.
  List<Deal> deals = [];
  Deal? savedDeal;

  /// What the page with all deals shows.
  List<AdminDeal> allDeals = [];

  @override
  Future<List<AdminDeal>> getAllDeals() async => allDeals;

  @override
  Future<List<Deal>> getDeals(String restaurantId) async => deals;

  @override
  Future<void> saveDeal(
    String restaurantId,
    Deal deal, {
    required bool isNew,
  }) async {
    savedDeal = deal; // also when it fails, to compare two tries
    _record('${isNew ? 'add' : 'change'} deal ${deal.title}');
  }

  @override
  Future<void> deleteDeal(String dealId) async =>
      _record('delete deal $dealId');

  @override
  Future<void> deleteLink(String linkId) async =>
      _record('delete link $linkId');
}

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({bool loggedIn = false, this.isAdmin = false})
    : userId = loggedIn ? '1' : null;

  final controller = StreamController<AuthChangeEvent>.broadcast();

  final bool isAdmin;

  /// If set, the profile cannot be loaded.
  Object? profileError;

  /// If set, the next actions fail with this error.
  Object? error;

  /// What the screens asked for, in order.
  final calls = <String>[];

  @override
  String? userId;

  @override
  String? get email => userId == null ? null : 'ayesha@example.com';

  @override
  Stream<AuthChangeEvent> get events => controller.stream;

  void _record(String call) {
    calls.add(call);
    if (error != null) throw error!;
  }

  void openResetLink() {
    userId = '1';
    controller.add(AuthChangeEvent.passwordRecovery);
  }

  @override
  Future<void> logIn({required String email, required String password}) async {
    _record('logIn $email $password');
    userId = '1';
    controller.add(AuthChangeEvent.signedIn);
  }

  @override
  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _record('signUp $fullName $email $password');
    return true;
  }

  @override
  Future<void> sendPasswordReset(String email) async => _record('reset $email');

  @override
  Future<void> changePassword(String newPassword) async =>
      _record('change $newPassword');

  @override
  Future<void> logOut() async {
    userId = null;
    controller.add(AuthChangeEvent.signedOut);
    _record('logOut');
  }

  @override
  Future<Profile> getProfile(String userId) async {
    if (profileError != null) throw profileError!;
    return Profile(fullName: 'Ayesha Khan', isAdmin: isAdmin);
  }
}

/// The whole app with fake data. By default: logged in, no restaurants.
Widget testApp({
  FakeRestaurantRepository? restaurants,
  FakeAuthRepository? auth,
  FakeAdminRepository? admin,
  FakeChatRepository? chat,
  SavedData? saved, // OFFLINE
  FakeSavedFavourites? savedFavourites, // OFFLINE
  FakeFavouritesRepository? favourites,
  Future<bool> Function(Uri link)? openLink,
  bool hasInternet = true, // for links and the map
  bool Function()? checkInternet, // when it changes during the test
  Future<Uint8List?> Function()? pickPhoto,
  Future<XFile?> Function(ImageSource source)? pickMenuPhoto,
  Future<String> Function(String path)? readMenuText,
  FakePhotoCache? photos,
  Future<MapPoint> Function()? findMe,
}) => ProviderScope(
  overrides: [
    restaurantRepositoryProvider.overrideWithValue(
      restaurants ?? FakeRestaurantRepository(() async => []),
    ),
    // OFFLINE start
    savedRestaurantsProvider.overrideWithValue(FakeSavedRestaurants(saved)),
    savedFavouritesProvider.overrideWithValue(
      savedFavourites ?? FakeSavedFavourites(),
    ),
    // OFFLINE end
    authRepositoryProvider.overrideWithValue(
      auth ?? FakeAuthRepository(loggedIn: true),
    ),
    favouritesRepositoryProvider.overrideWithValue(
      favourites ?? FakeFavouritesRepository(),
    ),
    adminRepositoryProvider.overrideWithValue(
      admin ?? FakeAdminRepository(() async => []),
    ),
    chatRepositoryProvider.overrideWithValue(chat ?? FakeChatRepository()),
    photoCacheProvider.overrideWithValue(photos ?? FakePhotoCache()),
    pickPhotoProvider.overrideWithValue(pickPhoto ?? () async => null),
    pickMenuPhotoProvider.overrideWithValue(pickMenuPhoto ?? (_) async => null),
    readMenuTextProvider.overrideWithValue(readMenuText ?? (_) async => ''),
    hasInternetProvider.overrideWithValue(
      () async => checkInternet?.call() ?? hasInternet,
    ),
    findMeProvider.overrideWithValue(
      findMe ?? () async => const MapPoint(31.51, 74.35),
    ),
    mapTilesProvider.overrideWithValue(FakeMapTiles.new), // MAP PAGE
    // Tests never open a real browser or dialler
    openLinkProvider.overrideWithValue(openLink ?? (_) async => true),
  ],
  child: const SmartBiteApp(),
);
