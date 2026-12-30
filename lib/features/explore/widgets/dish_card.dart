import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formats.dart';
import '../../../data/models/dish_search.dart';
import '../../../data/models/menu.dart';
import '../../restaurant/widgets/price_status_badge.dart';

/// One dish in one portion: its price, who sells it, and when the price was
/// checked. A tap opens the restaurant.
class DishCard extends StatelessWidget {
  const DishCard({
    super.key,
    required this.found,
    required this.now,
    this.distanceKm,
  });

  final FoundDish found;
  final DateTime now;

  /// Only when "Near me" is on and the place has a location.
  final double? distanceKm;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (:dish, :restaurant) = found;
    final distanceKm = this.distanceKm;

    return Card(
      clipBehavior: Clip.antiAlias, // keeps the tap effect inside corners
      child: InkWell(
        onTap: () => context.push(AppRoutes.restaurant(restaurant.id)),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.sm,
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xs,
                  children: [
                    Text(dish.name, style: text.titleMedium),
                    // A half is cheaper than a full one, so always say which
                    Text(_portionText(dish), style: text.bodyMedium),
                    Text(
                      [
                        restaurant.name,
                        restaurant.area,
                        if (distanceKm != null) formatDistance(distanceKm),
                      ].join(' • '),
                      style: text.bodySmall,
                    ),
                    if (restaurant.isOpenAt(now) == false)
                      Text(
                        closedNowText(null, now),
                        style: text.bodySmall?.copyWith(
                          color: AppColors.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    if (dish.priceStatusAt(now) == PriceStatus.verified)
                      Text(
                        'Price checked ${daysAgo(dish.priceVerifiedAt!, now)}',
                        style: text.bodySmall,
                      )
                    else
                      PriceStatusBadge(items: [dish], isShort: true),
                  ],
                ),
              ),
              // Also flexible, so a price in very large text goes to a new line
              Expanded(
                child: Text(
                  formatRupees(dish.price),
                  textAlign: TextAlign.end,
                  style: text.titleMedium?.copyWith(color: AppColors.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Half • serves 2". The portion "Serves 2" already says it.
String _portionText(MenuItem dish) => dish.portion == Portion.serves2
    ? dish.portion.label
    : '${dish.portion.label} • serves ${dish.serves}';
