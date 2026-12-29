import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/restaurant.dart';
import '../router/app_router.dart';
import '../theme/app_theme.dart';
import '../utils/formats.dart';
import 'deal_badge.dart';
import 'restaurant_photo.dart';

/// Wide restaurant card for lists: photo on the left, details on the right.
class RestaurantCard extends StatelessWidget {
  const RestaurantCard({super.key, required this.restaurant});

  final Restaurant restaurant;

  static const _photoWidth = 108.0;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final deals = restaurant.activeDeals(now);

    return Card(
      clipBehavior: Clip.antiAlias, // rounds the photo corners too
      child: InkWell(
        onTap: () => context.push(AppRoutes.restaurant(restaurant.id)),
        // The details decide the height, and the photo fills that height
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: _photoWidth),
              child: _Details(
                restaurant: restaurant,
                isOpen: restaurant.isOpenAt(now),
              ),
            ),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: _photoWidth,
              child: RestaurantPhoto(
                category: restaurant.category,
                url: restaurant.coverImageUrl,
              ),
            ),
            if (deals.isNotEmpty)
              Positioned(
                left: AppSpacing.sm,
                bottom: AppSpacing.sm,
                child: ConstrainedBox(
                  // Large text wraps instead of covering the details
                  constraints: const BoxConstraints(
                    maxWidth: _photoWidth - AppSpacing.md,
                  ),
                  child: DealBadge(deal: deals.first),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.restaurant, required this.isOpen});

  final Restaurant restaurant;
  final bool? isOpen; // null when the opening hours are unknown

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final typicalPrice = restaurant.typicalPrice;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.xs,
        children: [
          Text(restaurant.name, style: text.titleMedium),
          if (restaurant.cuisines.isNotEmpty)
            Text(
              restaurant.cuisines.take(2).join(' • '),
              style: text.bodySmall,
            ),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 16,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(child: Text(restaurant.area, style: text.bodySmall)),
            ],
          ),
          if (isOpen != null)
            Text(
              isOpen! ? 'Open now' : 'Closed now',
              style: text.bodySmall?.copyWith(
                color: isOpen! ? AppColors.success : AppColors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          // The same price that the filter uses, so the results make sense
          if (typicalPrice != null)
            Text(
              'Typical dish ${formatRupees(typicalPrice)}',
              style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          const SizedBox(height: AppSpacing.xs),
          const _ViewMenuStrip(),
        ],
      ),
    );
  }
}

/// Looks like a button, but the whole card can be tapped.
class _ViewMenuStrip extends StatelessWidget {
  const _ViewMenuStrip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'View menu',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Icon(Icons.chevron_right, size: 20, color: AppColors.primary),
        ],
      ),
    );
  }
}
