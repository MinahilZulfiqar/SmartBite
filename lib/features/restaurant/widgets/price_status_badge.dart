import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formats.dart';
import '../../../core/widgets/pill.dart';
import '../../../data/models/menu.dart';

/// Small label that says if the menu prices were checked. There is one for the
/// whole menu, on the public pages and in the admin area.
class PriceStatusBadge extends StatelessWidget {
  const PriceStatusBadge({
    super.key,
    required this.items,
    this.isShort = false,
  });

  final Iterable<MenuItem> items; // only dishes that people can order
  final bool isShort; // for narrow places, such as the Compare page

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final status = menuPriceStatus(items, now);
    if (status == null) return const SizedBox.shrink(); // no dishes

    return switch (status) {
      PriceStatus.verified => Pill(
        icon: Icons.check_circle,
        label: isShort
            ? 'Verified'
            : 'Prices verified • ${lastUpdateText(items, now)}',
        color: AppColors.primary,
        background: AppColors.primaryLight,
      ),
      PriceStatus.due => const Pill(
        icon: Icons.schedule,
        label: 'Verification due',
        color: AppColors.warning,
        background: AppColors.orangeLight,
      ),
      PriceStatus.unverified => Pill(
        icon: Icons.error_outline,
        label: isShort ? 'Unverified' : 'Prices unverified',
        color: AppColors.danger,
        background: AppColors.dangerLight,
      ),
    };
  }
}

/// "Updated 2 days ago", from the newest price check. Only for verified menus,
/// where every price has a date.
String lastUpdateText(Iterable<MenuItem> items, DateTime now) {
  final dates = [for (final dish in items) ?dish.priceVerifiedAt];
  final newest = dates.reduce((a, b) => a.isAfter(b) ? a : b);
  return 'Updated ${daysAgo(newest, now)}';
}
