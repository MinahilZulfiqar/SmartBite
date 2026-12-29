import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/restaurants_loader.dart';
import '../../../data/models/restaurant.dart';
import '../../../data/repositories/restaurant_repository.dart';

/// Finds one restaurant in the loaded list and gives it to [builder]. The
/// restaurant page and the menu page both use it.
class RestaurantById extends ConsumerWidget {
  const RestaurantById({super.key, required this.id, required this.builder});

  final String id;
  final Widget Function(Restaurant restaurant) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restaurants = ref.watch(publishedRestaurantsProvider).value ?? [];
    final matches = restaurants.where((r) => r.id == id);
    if (matches.isNotEmpty) return builder(matches.first);

    return Scaffold(
      appBar: AppBar(title: const Text('Restaurant')),
      // Shows loading or an error by itself. If the list did load, the
      // restaurant is simply not in it any more.
      body: RestaurantsLoader(
        builder: (_) => const EmptyState(
          icon: Icons.search_off,
          title: 'Restaurant not found',
          message: 'It may have been removed.',
        ),
      ),
    );
  }
}
