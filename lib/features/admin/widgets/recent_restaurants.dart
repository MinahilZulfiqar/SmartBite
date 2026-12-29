import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/admin_restaurant.dart';
import 'status_label.dart';

/// The newest restaurants with their status.
class RecentRestaurants extends StatelessWidget {
  const RecentRestaurants({super.key, required this.restaurants});

  final List<AdminRestaurant> restaurants;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Recently added', style: text.titleLarge),
            if (restaurants.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Text('No restaurants yet.', style: text.bodyMedium),
              ),
            for (final (index, restaurant) in restaurants.indexed) ...[
              if (index > 0) const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                // Wrap moves the label under the name if there is no room
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(restaurant.name, style: text.titleMedium),
                        Text(restaurant.area, style: text.bodySmall),
                      ],
                    ),
                    StatusLabel(isPublished: restaurant.isPublished),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
