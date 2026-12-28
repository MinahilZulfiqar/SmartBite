import 'package:material_ui/material_ui.dart';

import '../../data/models/deal.dart';
import '../theme/app_theme.dart';

/// Small purple label, such as "20% OFF". Deals without a percentage, such as
/// "Buy 1 get 1", just say "Deal".
class DealBadge extends StatelessWidget {
  const DealBadge({super.key, required this.deal});

  final Deal deal;

  @override
  Widget build(BuildContext context) {
    final percent = deal.discountPercent;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Text(
        percent == null ? 'Deal' : '$percent% OFF',
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
      ),
    );
  }
}
