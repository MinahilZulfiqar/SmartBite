import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formats.dart';
import '../../../data/models/budget_plan.dart';
import '../../../data/models/menu.dart';
import '../../../data/models/restaurant.dart';
import '../../restaurant/widgets/price_status_badge.dart';

/// One suggested meal: the dishes, the total, and the money that is left.
class BudgetPlanCard extends StatelessWidget {
  const BudgetPlanCard({super.key, required this.plan, required this.now});

  final BudgetPlan plan;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final restaurant = plan.restaurant;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(AppRoutes.restaurant(restaurant.id)),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              PlaceHeader(restaurant: restaurant, now: now),
              const Divider(height: 1, color: AppColors.border),
              for (final line in plan.lines) _DishRow(line: line, now: now),
              const Divider(height: 1, color: AppColors.border),
              _AmountRow('Total', plan.total, isMain: true),
              _AmountRow('Per person', plan.perPerson),
              _AmountRow('Money left', plan.moneyLeft),
              if (plan.isFarBelowBudget)
                Text(
                  'Your budget is more than enough for '
                  '${peopleText(plan.request.people)} here.',
                  style: text.bodySmall,
                ),
              if (plan.hasUncheckedPrices(now))
                Text(
                  'Some prices are not verified, so the real total can be '
                  'different.',
                  style: text.bodySmall,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The name, the area and the opening status at the top of a card. The dish
/// list in the chatbot uses it too.
class PlaceHeader extends StatelessWidget {
  const PlaceHeader({super.key, required this.restaurant, required this.now});

  final Restaurant restaurant;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(restaurant.name, style: text.titleMedium),
              Text(
                '${restaurant.category.label} • ${restaurant.area}',
                style: text.bodySmall,
              ),
              if (restaurant.isOpenAt(now) == null)
                Text('Opening hours not known', style: text.bodySmall),
              if (restaurant.isClosedForNowAt(now))
                Text(
                  closedNowText(
                    restaurant.openingHours.nextOpeningAfter(now),
                    now,
                  ),
                  style: text.bodySmall?.copyWith(
                    color: AppColors.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right, color: AppColors.primary),
      ],
    );
  }
}

/// "2 × Chicken Karahi", its portion, and the price of both together.
class _DishRow extends StatelessWidget {
  const _DishRow({required this.line, required this.now});

  final BudgetLine line;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final item = line.item;
    // Without the price of one, "2 × ... Rs. 960" is hard to check
    final priceOfOne = line.quantity > 1
        ? ' • ${formatRupees(item.price)} each'
        : '';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.xs,
            children: [
              Text('${line.quantity} × ${item.name}', style: text.bodyMedium),
              Text('${item.portion.label}$priceOfOne', style: text.bodySmall),
              // Only the prices that need care have a label
              if (item.priceStatusAt(now) != PriceStatus.verified)
                PriceStatusBadge(items: [item], isShort: true),
            ],
          ),
        ),
        Text(formatRupees(line.total), style: text.bodyMedium),
      ],
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow(this.label, this.amount, {this.isMain = false});

  final String label;
  final int amount;
  final bool isMain;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      spacing: AppSpacing.sm,
      children: [
        Expanded(
          child: Text(
            label,
            style: isMain ? text.titleMedium : text.bodyMedium,
          ),
        ),
        Text(
          formatRupees(amount),
          style: isMain
              ? text.titleMedium?.copyWith(color: AppColors.primary)
              : text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
