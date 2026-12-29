import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formats.dart';
import '../../../data/models/admin_menu.dart';
import '../../../data/repositories/admin_repository.dart';
import '../../restaurant/widgets/price_status_badge.dart';
import 'admin_async.dart';
import 'confirm_dialog.dart';

/// The price status of the whole menu, and one button to check all prices.
class PriceCheckCard extends ConsumerStatefulWidget {
  const PriceCheckCard({
    super.key,
    required this.restaurantId,
    required this.menu,
  });

  final String restaurantId;
  final AdminMenu menu;

  @override
  ConsumerState<PriceCheckCard> createState() => _PriceCheckCardState();
}

class _PriceCheckCardState extends ConsumerState<PriceCheckCard> {
  bool _isSaving = false;

  Future<void> _markChecked() async {
    // Ask first, because this changes the date of every price
    final isSure = await confirm(
      context,
      title: 'Did you check the whole menu?',
      message:
          'All prices of ${widget.menu.restaurantName} will be marked as '
          'checked today. Do this only if every price is correct.',
      action: 'Yes, all checked',
    );
    if (!isSure || !mounted) return;
    setState(() => _isSaving = true);
    try {
      await ref
          .read(adminRepositoryProvider)
          .markMenuChecked(widget.menu.menuIds);
      if (!mounted) return;
      reloadRestaurants(ref, id: widget.restaurantId);
      showMessage(context, 'All prices are marked as checked today');
    } catch (error) {
      debugPrint('Mark menu checked: $error');
      if (mounted) showMessage(context, adminErrorMessage(error));
    }
    if (mounted) setState(() => _isSaving = false);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();
    final items = widget.menu.items;
    final checkedAt = widget.menu.checkedAt;
    final isCheckedToday =
        checkedAt != null && daysAgo(checkedAt, now) == 'today';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.sm,
          children: [
            Text('Menu prices', style: text.titleMedium),
            // The same label that people see on the restaurant page
            PriceStatusBadge(items: items.where((item) => item.isAvailable)),
            Text(
              checkedAt == null
                  ? 'Some prices are new or changed, and not checked yet.'
                  : 'Whole menu checked ${daysAgo(checkedAt, now)}.',
              style: text.bodyMedium,
            ),
            // Nothing to do when it was checked today
            if (!isCheckedToday)
              OutlinedButton.icon(
                onPressed: _isSaving ? null : _markChecked,
                icon: const Icon(Icons.check),
                label: Text(_isSaving ? 'Saving…' : 'Prices checked today'),
              ),
          ],
        ),
      ),
    );
  }
}
