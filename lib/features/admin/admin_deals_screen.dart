import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/models/deal.dart';
import '../../data/repositories/admin_repository.dart';
import 'widgets/admin_async.dart';
import 'widgets/admin_deal_card.dart';
import 'widgets/deal_groups.dart';

/// All deals of one restaurant, also the ones that people cannot see because
/// they start later or have ended.
class AdminDealsScreen extends ConsumerWidget {
  const AdminDealsScreen({super.key, required this.restaurantId});

  final String restaurantId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = adminDealsProvider(restaurantId);

    return Scaffold(
      appBar: AppBar(title: const Text('Deals')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.adminNewDeal(restaurantId)),
        backgroundColor: AppColors.adminNavy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add deal'),
      ),
      body: ListView(
        // Space at the bottom, so the button never covers the last deal
        padding: const EdgeInsets.all(AppSpacing.md).copyWith(bottom: 96),
        children: [
          AdminAsync(
            value: ref.watch(provider),
            errorTitle: 'Could not load the deals',
            onRetry: () => ref.invalidate(provider),
            builder: _buildDeals,
          ),
        ],
      ),
    );
  }

  Widget _buildDeals(List<Deal> deals) {
    if (deals.isEmpty) {
      return const EmptyState(
        icon: Icons.local_offer_outlined,
        title: 'No deals yet',
        message: 'Tap "Add deal" to add the first one.',
      );
    }
    return DealGroups(
      cards: {
        for (final deal in deals)
          deal: AdminDealCard(
            key: ValueKey(deal.id),
            restaurantId: restaurantId,
            deal: deal,
          ),
      },
    );
  }
}
