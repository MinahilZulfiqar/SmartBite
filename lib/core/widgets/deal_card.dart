import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/deal.dart';
import '../../data/models/restaurant.dart';
import '../router/app_router.dart';
import '../theme/app_theme.dart';
import '../utils/formats.dart';
import 'deal_badge.dart';

/// One deal. Home shows the short version, the deals screen also shows the
/// terms and the discount code. Tapping it opens the restaurant, except on the
/// page of that restaurant.
class DealCard extends StatelessWidget {
  const DealCard({
    super.key,
    required this.deal,
    required this.restaurant,
    this.showDetails = false,
    this.linkToRestaurant = true,
  });

  final Deal deal;
  final Restaurant restaurant;
  final bool showDetails;
  final bool linkToRestaurant;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final terms = deal.description;
    final code = deal.promoCode;

    return Card(
      clipBehavior: Clip.antiAlias, // keeps the tap effect inside corners
      child: InkWell(
        onTap: linkToRestaurant
            ? () => context.push(AppRoutes.restaurant(restaurant.id))
            : null,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.xs,
            children: [
              DealBadge(deal: deal),
              const SizedBox(height: AppSpacing.xs),
              Text(deal.title, style: text.titleMedium),
              if (linkToRestaurant)
                Text(restaurant.name, style: text.bodyMedium),
              // Normal deals need nothing special, so they have no line.
              switch (deal.type) {
                DealType.restaurant => const SizedBox.shrink(),
                DealType.sbSpecial => const _TypeLine(
                  icon: Icons.star_outline,
                  label: 'SmartBite discount code',
                ),
                DealType.bankCard => _TypeLine(
                  icon: Icons.credit_card,
                  label: 'With a ${deal.bankName} card',
                ),
              },
              if (showDetails && terms != null)
                Text(terms, style: text.bodyMedium),
              if (showDetails && code != null) _CodeBox(code: code),
              Text('Ends ${formatDay(deal.endsOn)}', style: text.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

/// The discount code with a Copy button.
class _CodeBox extends StatelessWidget {
  const _CodeBox({required this.code});

  final String code;

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar() // so many taps do not make a queue
      ..showSnackBar(const SnackBar(content: Text('Code copied')));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        Container(
          padding: const EdgeInsets.only(left: AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(AppRadius.small),
          ),
          child: Row(
            children: [
              Expanded(child: Text(code, style: text.titleMedium)),
              TextButton.icon(
                onPressed: () => _copy(context),
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('Copy'),
              ),
            ],
          ),
        ),
        Text(
          "Enter this code on the restaurant's website when you order.",
          style: text.bodySmall,
        ),
      ],
    );
  }
}

/// Small purple line with an icon.
class _TypeLine extends StatelessWidget {
  const _TypeLine({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
