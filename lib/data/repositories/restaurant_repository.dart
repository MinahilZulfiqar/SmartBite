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

  Future<List<Restaurant>> getPublishedRestaurants() async {
    final rows = await _client
        .from('restaurants')
        .select('id, name, area')
        // Guests can only read published rows anyway, but admins can also read
        // drafts, so we still ask for published ones.
        .eq('status', 'published')
        .order('name', ascending: true) // A to Z; the default is Z to A
        .timeout(const Duration(seconds: 15));
    return rows.map(Restaurant.fromJson).toList();
  }
}

final restaurantRepositoryProvider = Provider(
  (ref) => RestaurantRepository(Supabase.instance.client),
);

/// Loads the published restaurants and remembers them for every screen.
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
