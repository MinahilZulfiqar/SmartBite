import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formats.dart';
import '../../../data/models/menu.dart';
import '../../../data/models/restaurant.dart';
import 'dish_photo.dart';
import 'price_status_badge.dart';

/// A few dishes, to give an idea of the menu. Shows nothing without dishes.
class DishPreview extends StatelessWidget {
  const DishPreview({super.key, required this.restaurant});

  final Restaurant restaurant;

  @override
  Widget build(BuildContext context) {
    final dishes = previewDishes(restaurant);
    if (dishes.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.sm,
            children: [
              Text(
                'From the menu',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              PriceStatusBadge(items: restaurant.availableItems),
            ],
          ),
          Card(
            child: Column(
              children: [
                for (final (index, dish) in dishes.indexed) ...[
                  if (index > 0)
                    const Divider(height: 1, color: AppColors.border),
                  _DishRow(dish: dish),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The first available dish of each menu section, at most five. This shows
/// more variety than the first five dishes, which could all be karahi.
List<MenuItem> previewDishes(Restaurant restaurant) {
  final sections = <String?>{};
  return restaurant.allItems
      // "add" is false when the section was already in the set
      .where((dish) => dish.isAvailable && sections.add(dish.section))
      .take(5)
      .toList();
}

class _DishRow extends StatelessWidget {
  const _DishRow({required this.dish});

  final MenuItem dish;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // With very large text there is no space for the price beside the name
    final priceBelow = MediaQuery.textScalerOf(context).scale(16) > 22;
    final price = Text(
      formatRupees(dish.price),
      style: text.titleMedium?.copyWith(color: AppColors.primary),
    );

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.md,
        children: [
          if (dish.imageUrl case final url?)
            DishPhoto(name: dish.name, url: url),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                Text(dish.name, style: text.titleMedium),
                if (priceBelow) price,
                Text(dish.portion.label, style: text.bodySmall),
              ],
            ),
          ),
          if (!priceBelow) price,
        ],
      ),
    );
  }
}
