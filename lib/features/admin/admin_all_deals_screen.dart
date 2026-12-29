import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/models/admin_deal.dart';
import '../../data/models/deal.dart';
import '../../data/repositories/admin_repository.dart';
import 'widgets/admin_async.dart';
import 'widgets/admin_deal_card.dart';
import 'widgets/deal_groups.dart';

/// The deals of all restaurants, to see which ones end soon. New deals are
/// added on the page of a restaurant, so there is no "Add deal" button here.
class AdminAllDealsScreen extends ConsumerStatefulWidget {
  const AdminAllDealsScreen({super.key});

  @override
  ConsumerState<AdminAllDealsScreen> createState() =>
      _AdminAllDealsScreenState();
}

class _AdminAllDealsScreenState extends ConsumerState<AdminAllDealsScreen> {
  DealType? _type; // null means "All"

  // The same filters as the public deals page
  static const _filters = {
    null: 'All',
    DealType.sbSpecial: 'SB Special',
    DealType.bankCard: 'Bank card discounts',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('All deals')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          AdminAsync(
            value: ref.watch(adminAllDealsProvider),
            errorTitle: 'Could not load the deals',
            onRetry: () => ref.invalidate(adminAllDealsProvider),
            builder: _buildDeals,
          ),
        ],
      ),
    );
  }

  Widget _buildDeals(List<AdminDeal> all) {
    if (all.isEmpty) {
      return const EmptyState(
        icon: Icons.local_offer_outlined,
        title: 'No deals yet',
        message: 'Open a restaurant and tap "Deals" to add the first one.',
      );
    }
    final results = all
        .where((item) => _type == null || item.deal.type == _type)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final MapEntry(key: type, value: label) in _filters.entries)
              ChoiceChip(
                label: Text(label),
                selected: _type == type,
                onSelected: (_) => setState(() => _type = type),
              ),
          ],
        ),
        if (results.isEmpty)
          const EmptyState(
            icon: Icons.local_offer_outlined,
            title: 'No deals of this type',
            message: 'Try another filter.',
          )
        else
          DealGroups(
            cards: {
              for (final item in results)
                item.deal: AdminDealCard(
                  key: ValueKey(item.deal.id),
                  restaurantId: item.restaurantId,
                  deal: item.deal,
                  restaurantName: item.restaurantName,
                  isDraft: !item.isPublished,
                ),
            },
          ),
      ],
    );
  }
}
