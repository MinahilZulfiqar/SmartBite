import 'package:material_ui/material_ui.dart';

import '../../core/widgets/category_icon.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/restaurants_loader.dart';

/// Placeholder. The real restaurant page is built on Day 3.
class RestaurantScreen extends StatelessWidget {
  const RestaurantScreen({super.key, required this.restaurantId});

  final String restaurantId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Restaurant')),
      body: RestaurantsLoader(
        builder: (restaurants) {
          final matches = restaurants.where((r) => r.id == restaurantId);
          // It may have been removed since the list was loaded
          if (matches.isEmpty) {
            return const EmptyState(
              icon: Icons.search_off,
              title: 'Restaurant not found',
              message: 'It may have been removed.',
            );
          }
          final restaurant = matches.first;
          return EmptyState(
            icon: categoryIcon(restaurant.category),
            title: restaurant.name,
            message: 'The menu and details are coming soon.',
          );
        },
      ),
    );
  }
}
