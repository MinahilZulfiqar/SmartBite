import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/deal_card.dart';
import '../../../core/widgets/section_title.dart';
import '../../../core/widgets/swipe_row.dart';
import '../../../data/models/restaurant.dart';

/// Active deals from all restaurants. Shows nothing when there are none.
class DealsSection extends StatelessWidget {
  const DealsSection({super.key, required this.restaurants});

  final List<Restaurant> restaurants;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final cards = [
      for (final restaurant in restaurants)
        for (final deal in restaurant.activeDeals(now))
          DealCard(deal: deal, restaurant: restaurant),
    ];
    if (cards.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          'Deals and discounts',
          linkText: 'View all',
          onLinkTap: () => context.push(AppRoutes.deals),
        ),
        SwipeRow(cardWidth: 260, cards: cards),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }
}
