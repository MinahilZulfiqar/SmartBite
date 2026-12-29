import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/restaurant_photo.dart';
import '../../../data/models/restaurant.dart';

/// The top of one column: photo, name, category and a button to remove it.
class CompareCard extends StatelessWidget {
  const CompareCard({
    super.key,
    required this.restaurant,
    required this.onRemove,
  });

  final Restaurant restaurant;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias, // rounds the photo corners too
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              RestaurantPhoto(
                category: restaurant.category,
                url: restaurant.coverImageUrl,
                height: 88,
              ),
              Positioned(
                top: 0,
                right: 0,
                child: IconButton(
                  tooltip: 'Remove ${restaurant.name}',
                  onPressed: onRemove,
                  // White circle, so it is clear on every photo
                  icon: const CircleAvatar(
                    radius: 14,
                    backgroundColor: AppColors.surface,
                    child: Icon(
                      Icons.close,
                      size: 18,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(restaurant.name, style: text.titleMedium),
                Text(restaurant.category.label, style: text.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The empty second column, when only one restaurant is chosen.
class AddRestaurantCard extends StatelessWidget {
  const AddRestaurantCard({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: AppSpacing.sm,
            children: [
              const CircleAvatar(
                backgroundColor: AppColors.primaryLight,
                child: Icon(Icons.add, color: AppColors.primary),
              ),
              Text(
                'Add restaurant',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
