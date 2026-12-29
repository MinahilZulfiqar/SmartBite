import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formats.dart';
import '../../../data/models/menu.dart';
import '../../../data/models/restaurant.dart';

/// Small label that says if the menu prices were checked. It has an icon and
/// text, so people who cannot see the colours still understand it.
class PriceStatusBadge extends StatelessWidget {
  const PriceStatusBadge({super.key, required this.restaurant});

  final Restaurant restaurant;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final status = restaurant.priceStatusAt(now);
    if (status == null) return const SizedBox.shrink(); // no dishes

    final (icon, label, color, background) = switch (status) {
      PriceStatus.verified => (
        Icons.check_circle,
        'Prices verified • ${lastUpdateText(restaurant, now)}',
        AppColors.primary,
        AppColors.primaryLight,
      ),
      PriceStatus.due => (
        Icons.schedule,
        'Verification due',
        AppColors.warning,
        AppColors.orangeLight,
      ),
      PriceStatus.unverified => (
        Icons.error_outline,
        'Prices unverified',
        AppColors.danger,
        AppColors.dangerLight,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min, // only as wide as the text
        spacing: AppSpacing.xs,
        children: [
          Icon(icon, size: 16, color: color),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Updated 2 days ago", from the newest price check. Only for verified menus,
/// where every price has a date.
String lastUpdateText(Restaurant restaurant, DateTime now) {
  final dates = [
    for (final dish in restaurant.availableItems) ?dish.priceVerifiedAt,
  ];
  final newest = dates.reduce((a, b) => a.isAfter(b) ? a : b);
  return 'Updated ${daysAgo(newest, now)}';
}
