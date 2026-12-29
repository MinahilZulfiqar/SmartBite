import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/pull_to_refresh.dart';
import '../../core/widgets/restaurants_loader.dart';
import '../../data/models/restaurant.dart';
import 'compare_provider.dart';
import 'widgets/add_restaurant_sheet.dart';
import 'widgets/compare_card.dart';
import 'widgets/compare_table.dart';

/// Two restaurants side by side. It shows only facts, and lets people decide
/// for themselves which one is better.
class CompareScreen extends StatelessWidget {
  const CompareScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        titleTextStyle: text.headlineMedium?.copyWith(color: Colors.white),
        title: const Text('Compare restaurants'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Continues the purple bar
          Container(
            color: AppColors.primary,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: Text(
              'Prices, deals and hours side by side',
              style: text.bodyMedium?.copyWith(color: AppColors.primaryLight),
            ),
          ),
          Expanded(
            child: PullToRefresh(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  RestaurantsLoader(
                    builder: (restaurants) => _Comparison(all: restaurants),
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

class _Comparison extends ConsumerWidget {
  const _Comparison({required this.all});

  final List<Restaurant> all;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chosen = ref.watch(comparedRestaurantsProvider);
    final compare = ref.read(compareProvider.notifier);
    void openSheet() => showAddRestaurantSheet(context, ref, all);

    if (chosen.isEmpty) {
      return EmptyState(
        icon: Icons.swap_vert,
        title: 'Nothing to compare yet',
        message: 'Choose two restaurants to see them side by side.',
        action: FilledButton(
          onPressed: openSheet,
          child: const Text('Add restaurant'),
        ),
      );
    }

    final isComplete = chosen.length == maxCompared;
    final categories = {for (final r in chosen) r.category};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        // Both cards get the height of the taller one
        IntrinsicHeight(
          child: _TwoColumns(
            children: [
              for (final restaurant in chosen)
                CompareCard(
                  restaurant: restaurant,
                  onRemove: () => compare.remove(restaurant.id),
                ),
              if (!isComplete) AddRestaurantCard(onTap: openSheet),
            ],
          ),
        ),
        if (!isComplete)
          Text(
            'Add one more restaurant to compare.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.textMuted),
          ),
        if (isComplete) ...[
          if (categories.length > 1) const _CategoryNote(),
          CompareTable(restaurants: chosen),
          IntrinsicHeight(
            child: _TwoColumns(
              children: [
                for (final restaurant in chosen)
                  FilledButton.tonal(
                    onPressed: () =>
                        context.push(AppRoutes.restaurant(restaurant.id)),
                    child: Text(
                      'View',
                      semanticsLabel: 'View ${restaurant.name}',
                    ),
                  ),
              ],
            ),
          ),
        ],
        TextButton(
          onPressed: compare.clear,
          child: const Text('Clear comparison'),
        ),
      ],
    );
  }
}

class _TwoColumns extends StatelessWidget {
  const _TwoColumns({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [for (final child in children) Expanded(child: child)],
  );
}

/// A café is usually cheaper than a karahi place, so "Lowest price" alone
/// would not be fair.
class _CategoryNote extends StatelessWidget {
  const _CategoryNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warningLight,
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm,
        children: [
          const Icon(Icons.info_outline, size: 18, color: AppColors.warning),
          Expanded(
            child: Text(
              'These places serve different kinds of food, so prices are not '
              'an exact match.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.warning),
            ),
          ),
        ],
      ),
    );
  }
}
