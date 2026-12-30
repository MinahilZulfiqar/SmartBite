import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formats.dart';
import '../../../core/widgets/deal_badge.dart';
import '../../../core/widgets/favourite_button.dart';
import '../../../core/widgets/restaurant_photo.dart';
import '../../../core/widgets/section_title.dart';
import '../../../core/widgets/swipe_row.dart';
import '../../../data/models/restaurant.dart';
import '../../explore/explore_provider.dart';

/// Restaurant cards. We cannot measure "popular", so these are the first ones
/// by name.
class PopularSection extends ConsumerWidget {
  const PopularSection({super.key, required this.restaurants});

  final List<Restaurant> restaurants;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          'Popular restaurants',
          linkText: 'View all',
          onLinkTap: () {
            ref.read(exploreFilterProvider.notifier).clear();
            context.go(AppRoutes.explore);
          },
        ),
        SwipeRow(
          cardWidth: 230,
          cards: [
            for (final restaurant in restaurants.take(6))
              _PopularCard(restaurant: restaurant),
          ],
        ),
      ],
    );
  }
}

class _PopularCard extends StatelessWidget {
  const _PopularCard({required this.restaurant});

  final Restaurant restaurant;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final deals = restaurant.activeDeals(DateTime.now());
    final lowestPrice = restaurant.lowestPrice;

    return Card(
      clipBehavior: Clip.antiAlias, // rounds the photo corners too
      child: InkWell(
        onTap: () => context.push(AppRoutes.restaurant(restaurant.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                RestaurantPhoto(
                  category: restaurant.category,
                  url: restaurant.coverImageUrl,
                  height: 120,
                ),
                Positioned(
                  right: 0,
                  top: 0,
                  child: FavouriteButton(restaurant: restaurant),
                ),
                if (deals.isNotEmpty)
                  Positioned(
                    left: AppSpacing.sm,
                    bottom: AppSpacing.sm,
                    child: DealBadge(deal: deals.first),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.xs,
                children: [
                  Text(restaurant.name, style: text.titleMedium),
                  // Two are enough to give an idea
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
                      Expanded(
                        child: Text(restaurant.area, style: text.bodySmall),
                      ),
                    ],
                  ),
                  if (lowestPrice != null)
                    Text(
                      'From ${formatRupees(lowestPrice)}',
                      style: text.bodyMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
