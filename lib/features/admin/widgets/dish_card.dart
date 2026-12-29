import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formats.dart';
import '../../../core/widgets/pill.dart';
import '../../../core/widgets/restaurant_photo.dart';
import '../../../data/models/admin_menu.dart';
import '../../../data/models/restaurant.dart' show Category;
import '../../../data/repositories/admin_repository.dart';
import 'admin_async.dart';
import 'confirm_dialog.dart';

/// One dish in the admin menu. Tap it to edit.
class DishCard extends ConsumerStatefulWidget {
  const DishCard({
    super.key,
    required this.restaurantId,
    required this.category,
    required this.dish,
  });

  final String restaurantId;
  final Category category;
  final AdminDish dish;

  @override
  ConsumerState<DishCard> createState() => _DishCardState();
}

class _DishCardState extends ConsumerState<DishCard> {
  bool _isBusy = false;

  Future<void> _delete() async {
    final dish = widget.dish;
    final portions = dish.items.length;
    final isSure = await confirm(
      context,
      title: 'Delete ${dish.name}?',
      message:
          'This deletes the dish'
          '${portions > 1 ? ' with all $portions portions' : ''}'
          '${dish.imageUrl == null ? '' : ' and its photo'}. '
          'You cannot undo this.\n\n'
          'If it is only sold out, edit it and turn off "Available".',
      action: 'Delete',
      isDanger: true,
    );
    if (!isSure || !mounted) return;
    setState(() => _isBusy = true);
    try {
      await ref
          .read(adminRepositoryProvider)
          .deleteDish(widget.restaurantId, dish);
      if (!mounted) return;
      reloadRestaurants(ref, id: widget.restaurantId);
      showMessage(context, '${dish.name} deleted');
    } catch (error) {
      debugPrint('Delete dish: $error');
      if (mounted) showMessage(context, adminErrorMessage(error));
    }
    if (mounted) setState(() => _isBusy = false);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final dish = widget.dish;

    return Card(
      clipBehavior: Clip.antiAlias, // keeps the tap effect inside the corners
      child: InkWell(
        onTap: _isBusy
            ? null
            : () => context.push(
                AppRoutes.adminDish(widget.restaurantId, dish.id),
              ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.sm,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.sm,
                children: [
                  if (dish.imageUrl != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.small),
                      child: SizedBox.square(
                        dimension: 56,
                        child: RestaurantPhoto(
                          category: widget.category,
                          url: dish.imageUrl,
                        ),
                      ),
                    ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(dish.name, style: text.titleMedium),
                        for (final item in dish.items)
                          Text(
                            '${item.portion.label}: ${formatRupees(item.price)}'
                            '${dish.isAvailable && !item.isAvailable ? ' (not available)' : ''}',
                            style: text.bodyMedium,
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Delete ${dish.name}',
                    onPressed: _isBusy ? null : _delete,
                    color: AppColors.danger,
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
              if (!dish.isAvailable)
                const Pill(
                  icon: Icons.visibility_off_outlined,
                  label: 'Not available, hidden in the app',
                  color: AppColors.textMuted,
                  background: AppColors.border,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
