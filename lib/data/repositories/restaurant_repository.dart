import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show Supabase, SupabaseClient;

import '../models/restaurant.dart';

/// The only place that reads restaurants. Screens never talk to Supabase
/// directly, so we can add offline data here later without changing them.
class RestaurantRepository {
  RestaurantRepository(this._client);

  final SupabaseClient _client;

  // Tables in brackets are joined by Supabase, so one request brings everything.
  static const _columns = '''
    id, name, description, category, cuisines, area, address, phone,
    cover_image_url, opening_hours, availability_status,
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
    return rows.map(Restaurant.fromJson).toList();
  }
}

final restaurantRepositoryProvider = Provider(
  (ref) => RestaurantRepository(Supabase.instance.client),
);

/// Loads the published restaurants once and remembers them for every screen.
/// Search, filters, compare and budget all use this list.
final publishedRestaurantsProvider = FutureProvider<List<Restaurant>>(
  (ref) async {
    try {
      return await ref
          .watch(restaurantRepositoryProvider)
          .getPublishedRestaurants();
    } catch (error) {
      // The user sees a friendly message. This one is for us, in the terminal.
      debugPrint('Could not load restaurants: $error');
      rethrow;
    }
  },
  // Riverpod normally retries by itself. We turn that off, so the error and the
  // "Try again" button show straight away.
  retry: (retryCount, error) => null,
);
