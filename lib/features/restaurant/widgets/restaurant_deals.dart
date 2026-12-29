import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/deal_card.dart';
import '../../../data/models/restaurant.dart';

/// The active deals of this restaurant. Shows nothing when there are none.
class RestaurantDeals extends StatelessWidget {
  const RestaurantDeals({super.key, required this.restaurant});

  final Restaurant restaurant;

  @override
  Widget build(BuildContext context) {
    final deals = restaurant.activeDeals(DateTime.now());
    if (deals.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Text(
            'Deals and discounts',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          for (final deal in deals)
            DealCard(
              deal: deal,
              restaurant: restaurant,
              showDetails: true,
              // We are already on the page of this restaurant
              linkToRestaurant: false,
            ),
        ],
      ),
    );
  }
}
