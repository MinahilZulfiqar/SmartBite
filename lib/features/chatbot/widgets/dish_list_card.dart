import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formats.dart';
import '../../../data/models/chat_search.dart';
import '../../../data/models/menu.dart';
import '../../budget/widgets/budget_plan_card.dart';
import '../../restaurant/widgets/price_status_badge.dart';

/// The dishes of one restaurant that match, such as every burger under 1500.
class DishListCard extends StatelessWidget {
  const DishListCard({super.key, required this.match, required this.now});

  /// More dishes than this make the chat too long.
  static const maxDishes = 3;

  final DishMatch match;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final more = match.dishes.length - maxDishes;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(AppRoutes.restaurant(match.restaurant.id)),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              PlaceHeader(restaurant: match.restaurant, now: now),
              const Divider(height: 1, color: AppColors.border),
              for (final dish in match.dishes.take(maxDishes))
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.sm,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: AppSpacing.xs,
                        children: [
                          Text(
                            // "Full" is normal, so only other portions
                            dish.portion == Portion.full
                                ? dish.name
                                : '${dish.name} (${dish.portion.label})',
                            style: text.bodyMedium,
                          ),
                          // Only the prices that need care have a label
                          if (dish.priceStatusAt(now) != PriceStatus.verified)
                            PriceStatusBadge(items: [dish], isShort: true),
                        ],
                      ),
                    ),
                    Text(formatRupees(dish.price), style: text.bodyMedium),
                  ],
                ),
              if (more > 0) Text('+$more more', style: text.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
