import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/restaurant.dart';
import '../router/app_router.dart';
import '../theme/app_theme.dart';
import '../utils/formats.dart';
import 'deal_badge.dart';
import 'favourite_button.dart';
import 'restaurant_photo.dart';

/// Wide restaurant card for lists: photo on the left, details on the right.
class RestaurantCard extends StatelessWidget {
  const RestaurantCard({
    super.key,
    required this.restaurant,
    this.matchingDishes = const [],
    this.showNextOpening = false,
    this.distanceKm,
  });

  final Restaurant restaurant;

  /// Dishes that match the search, so people see why this place was found.
  final List<String> matchingDishes;

  /// Adds "opens 11:00 AM" to "Closed now". Only the chatbot uses it.
  final bool showNextOpening;

  /// Only when "Near me" is on and the place has a location.
  final double? distanceKm;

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
                closedText: closedNowText(
                  showNextOpening && restaurant.isClosedForNowAt(now)
                      ? restaurant.openingHours.nextOpeningAfter(now)
                      : null,
                  now,
                ),
                matchingDishes: matchingDishes,
                distanceKm: distanceKm,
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
            Positioned(
              left: 0,
              top: 0,
              child: FavouriteButton(restaurant: restaurant),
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
  const _Details({
    required this.restaurant,
    required this.isOpen,
    required this.closedText,
    required this.matchingDishes,
    required this.distanceKm,
  });

  final Restaurant restaurant;
  final bool? isOpen; // null when the opening hours are unknown
  final String closedText;
  final List<String> matchingDishes;
  final double? distanceKm;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final typicalPrice = restaurant.typicalPrice;
    final distanceKm = this.distanceKm;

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
          if (distanceKm != null)
            Text(
              formatDistance(distanceKm),
              style: text.bodySmall?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          if (isOpen != null)
            Text(
              isOpen! ? 'Open now' : closedText,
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
          if (matchingDishes.isNotEmpty) _MatchingDishes(names: matchingDishes),
          const SizedBox(height: AppSpacing.xs),
          const _ViewMenuStrip(),
        ],
      ),
    );
  }
}

/// "Chicken Karahi, Chicken Handi +3 more". Only two names, so the cards stay
/// short.
class _MatchingDishes extends StatelessWidget {
  const _MatchingDishes({required this.names});

  final List<String> names;

  static const _shown = 2;

  @override
  Widget build(BuildContext context) {
    final more = names.length - _shown;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        const Icon(Icons.restaurant_menu, size: 16, color: AppColors.primary),
        Expanded(
          child: Text(
            '${names.take(_shown).join(', ')}${more > 0 ? ' +$more more' : ''}',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.primary),
          ),
        ),
      ],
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
