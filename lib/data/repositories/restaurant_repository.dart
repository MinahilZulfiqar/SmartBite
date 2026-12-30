import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show Supabase, SupabaseClient;

import '../../offline/reload_on_reopen.dart'; // OFFLINE
import '../../offline/saved_restaurants.dart'; // OFFLINE
import '../models/restaurant.dart';

/// The only place that reads restaurants. Screens never talk to Supabase
/// directly.
class RestaurantRepository {
  RestaurantRepository(
    this._client,
    this._saved, // OFFLINE
  );

  final SupabaseClient _client;
  final SavedRestaurants _saved; // OFFLINE

  // Tables in brackets are joined by Supabase, so one request brings everything.
  static const _columns = '''
    id, name, description, category, cuisines, area, address, phone,
    location, cover_image_url, opening_hours, availability_status,
    availability_updated_at, is_sample,
    menus(id, name, menu_items(
      id, name, description, section, course, serves, portion, price,
      price_verified_at, image_url, is_available
    )),
    deals(
      id, title, description, discount_percent, deal_type, bank_name,
      promo_code, starts_on, ends_on
    ),
    restaurant_links(link_type, label, url)
  ''';

  /// All published restaurants with their menus, deals and links.
  Future<List<Restaurant>> getPublishedRestaurants() async {
    final rows = await _client
        .from('restaurants')
        .select(_columns)
        // Guests can only read published rows anyway, but admins can also read
        // drafts, so we still ask for published ones.
        .eq('status', 'published')
        .order('name', ascending: true) // A to Z; the default is Z to A
        .order('sort_order', referencedTable: 'menus', ascending: true)
        // Dishes in the order they were added. Without this, a dish would move
        // to the end of the menu after every edit. Dishes added at the same
        // moment, such as the sample data, are sorted by section and name.
        .order(
          'created_at',
          referencedTable: 'menus.menu_items',
          ascending: true,
        )
        .order('section', referencedTable: 'menus.menu_items', ascending: true)
        .order('name', referencedTable: 'menus.menu_items', ascending: true)
        .timeout(const Duration(seconds: 15));
    final restaurants = rows.map(Restaurant.fromJson).toList();
    // OFFLINE start: after the line above, so we only save readable data
    await _saved.save(rows, DateTime.now());
    // OFFLINE end
    return restaurants;
  }
}

final restaurantRepositoryProvider = Provider(
  (ref) => RestaurantRepository(
    Supabase.instance.client,
    ref.watch(savedRestaurantsProvider), // OFFLINE
  ),
);

/// Gives the published restaurants to every screen. Search, filters, compare
/// and budget all use this list. If a refresh fails, the old list stays,
/// because Riverpod keeps it next to the error.
class PublishedRestaurantsNotifier extends AsyncNotifier<List<Restaurant>> {
  @override
  Future<List<Restaurant>> build() async {
    final repository = ref.watch(restaurantRepositoryProvider);
    reloadOnReopen(ref); // OFFLINE

    // OFFLINE start: when the app opens, show the saved restaurants first.
    // A refresh skips this, because the screens already have a list.
    if (!state.hasValue) {
      final saved = await ref.read(savedRestaurantsProvider).read();
      // "mounted" is false when a newer load has replaced this one
      if (saved != null && ref.mounted) {
        ref.read(dataTimeProvider.notifier).set(saved.savedAt);
        state = AsyncData(saved.restaurants);
      }
    }
    // OFFLINE end

    try {
      final restaurants = await repository.getPublishedRestaurants();
      // OFFLINE start: remember the time for the banner
      if (ref.mounted) {
        ref.read(dataTimeProvider.notifier).set(DateTime.now());
      }
      // OFFLINE end
      return restaurants;
    } catch (error) {
      // The user sees a friendly message. This one is for us, in the terminal.
      debugPrint('Could not load restaurants: $error');
      rethrow;
    }
  }
}

final publishedRestaurantsProvider =
    AsyncNotifierProvider<PublishedRestaurantsNotifier, List<Restaurant>>(
      PublishedRestaurantsNotifier.new,
      // Riverpod normally retries by itself. We turn that off, so the error
      // and the "Try again" button show straight away.
      retry: (retryCount, error) => null,
    );
