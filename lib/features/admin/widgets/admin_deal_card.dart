import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formats.dart';
import '../../../core/widgets/pill.dart';
import '../../../data/models/deal.dart';
import '../../../data/repositories/admin_repository.dart';
import 'admin_async.dart';
import 'confirm_dialog.dart';

/// One deal in the admin list. Tap it to edit.
class AdminDealCard extends ConsumerStatefulWidget {
  const AdminDealCard({
    super.key,
    required this.restaurantId,
    required this.deal,
    this.restaurantName,
    this.isDraft = false,
  });

  final String restaurantId;
  final Deal deal;

  // Only for the list of all deals
  final String? restaurantName;
  final bool isDraft; // people do not see the deals of a draft restaurant

  @override
  ConsumerState<AdminDealCard> createState() => _AdminDealCardState();
}

class _AdminDealCardState extends ConsumerState<AdminDealCard> {
  bool _isBusy = false;

  Future<void> _delete() async {
    final deal = widget.deal;
    final isSure = await confirm(
      context,
      title: 'Delete ${deal.title}?',
      message: 'This deletes the deal. You cannot undo this.',
      action: 'Delete',
      isDanger: true,
    );
    if (!isSure || !mounted) return;
    setState(() => _isBusy = true);
    try {
      await ref.read(adminRepositoryProvider).deleteDeal(deal.id);
      if (!mounted) return;
      reloadRestaurants(ref, id: widget.restaurantId);
      showMessage(context, '${deal.title} deleted');
    } catch (error) {
      debugPrint('Delete deal: $error');
      if (mounted) showMessage(context, adminErrorMessage(error));
    }
    if (mounted) setState(() => _isBusy = false);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final deal = widget.deal;
    final percent = deal.discountPercent;
    final endsSoon = endsSoonText(deal, DateTime.now());

    return Card(
      clipBehavior: Clip.antiAlias, // keeps the tap effect inside the corners
      child: InkWell(
        onTap: _isBusy
            ? null
            : () => context.push(
                AppRoutes.adminDeal(widget.restaurantId, deal.id),
              ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.sm,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xs,
                  children: [
                    Text(deal.title, style: text.titleMedium),
                    if (widget.restaurantName case final name?)
                      Text(name, style: text.bodyMedium),
                    Text(
                      [
                        dealTypeLabel(deal.type),
                        ?deal.bankName,
                        if (percent != null) '$percent% off',
                      ].join(' • '),
                      style: text.bodyMedium,
                    ),
                    if (deal.promoCode case final code?)
                      Text('Code: $code', style: text.bodyMedium),
                    Text(
                      '${formatDate(deal.startsOn)} to '
                      '${formatDate(deal.endsOn)}',
                      style: text.bodySmall,
                    ),
                    if (endsSoon != null || widget.isDraft)
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          if (endsSoon != null)
                            Pill(
                              icon: Icons.schedule,
                              label: endsSoon,
                              color: AppColors.warning,
                              background: AppColors.orangeLight,
                            ),
                          if (widget.isDraft)
                            const Pill(
                              icon: Icons.visibility_off_outlined,
                              label: 'Draft restaurant',
                              color: AppColors.primary,
                              background: AppColors.primaryLight,
                            ),
                        ],
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Delete ${deal.title}',
                onPressed: _isBusy ? null : _delete,
                color: AppColors.danger,
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Ends in 3 days" for an active deal in its last week, or null.
String? endsSoonText(Deal deal, DateTime now) {
  if (!deal.isActiveOn(now)) return null;
  // UTC days always have 24 hours, so the difference is a whole number
  final end = deal.endsOn;
  final days = DateTime.utc(
    end.year,
    end.month,
    end.day,
  ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
  return switch (days) {
    0 => 'Ends today',
    1 => 'Ends tomorrow',
    <= 7 => 'Ends in $days days',
    _ => null,
  };
}

/// The names of the types in the admin area.
String dealTypeLabel(DealType type) => switch (type) {
  DealType.restaurant => 'Restaurant deal',
  DealType.sbSpecial => 'SB Special',
  DealType.bankCard => 'Bank card',
};
