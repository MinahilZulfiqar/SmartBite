import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/restaurant.dart';
import '../router/app_router.dart';
import '../theme/app_theme.dart';

/// Restaurant row on Explore. A simple version for now; the design from the
/// mockups comes when we finish Explore.
class RestaurantCard extends StatelessWidget {
  const RestaurantCard({super.key, required this.restaurant});

  final Restaurant restaurant;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final dishes = restaurant.allItems.length;
    final deals = restaurant.activeDeals(DateTime.now()).length;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: () => context.push(AppRoutes.restaurant(restaurant.id)),
          title: Text(restaurant.name, style: text.titleMedium),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(restaurant.area),
              Text(
                'Menu items: $dishes · Active deals: $deals',
                style: text.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
