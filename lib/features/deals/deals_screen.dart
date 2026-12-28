import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/deal_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/pull_to_refresh.dart';
import '../../core/widgets/restaurants_loader.dart';
import '../../data/models/deal.dart';

/// All active deals, with filters. Opens from "View all" on Home.
class DealsScreen extends StatefulWidget {
  const DealsScreen({super.key});

  @override
  State<DealsScreen> createState() => _DealsScreenState();
}

class _DealsScreenState extends State<DealsScreen> {
  DealType? _type; // null means "All"

  // Normal restaurant deals have no chip of their own. They are under "All".
  static const _filters = {
    null: 'All',
    DealType.sbSpecial: 'SB Special',
    DealType.bankCard: 'Bank card discounts',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Deals and discounts')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              spacing: AppSpacing.sm,
              children: [
                for (final MapEntry(key: type, value: label)
                    in _filters.entries)
                  ChoiceChip(
                    label: Text(label),
                    selected: _type == type,
                    onSelected: (_) => setState(() => _type = type),
                  ),
              ],
            ),
          ),
          Expanded(
            child: PullToRefresh(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  RestaurantsLoader(
                    builder: (restaurants) {
                      final now = DateTime.now();
                      final cards = [
                        for (final restaurant in restaurants)
                          for (final deal in restaurant.activeDeals(now))
                            if (_type == null || deal.type == _type)
                              DealCard(
                                deal: deal,
                                restaurant: restaurant,
                                showDetails: true,
                              ),
                      ];
                      if (cards.isEmpty) {
                        return const EmptyState(
                          icon: Icons.local_offer_outlined,
                          title: 'No deals here right now',
                          message: 'Try another filter, or check back soon.',
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpacing.md,
                        children: cards,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
