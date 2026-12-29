import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formats.dart';
import '../../../data/models/menu.dart';
import 'dish_photo.dart';

/// One heading, such as "BBQ", and a white card with its dishes.
class MenuSection extends StatelessWidget {
  const MenuSection({super.key, required this.name, required this.dishes});

  final String name;
  final Map<String, List<MenuItem>> dishes; // dish name and its portions

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          Text(name, style: Theme.of(context).textTheme.titleLarge),
          Card(
            child: Column(
              children: [
                for (final (index, portions) in dishes.values.indexed) ...[
                  if (index > 0)
                    const Divider(height: 1, color: AppColors.border),
                  _Dish(portions: portions),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Photo, name, description, and one line with the price for each portion.
class _Dish extends StatelessWidget {
  const _Dish({required this.portions});

  final List<MenuItem> portions;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // The portions are the same dish, so one description and photo is enough
    final description = portions
        .map((portion) => portion.description)
        .nonNulls
        .firstOrNull;
    final photoUrl = portions
        .map((portion) => portion.imageUrl)
        .nonNulls
        .firstOrNull;

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        Text(portions.first.name, style: text.titleMedium),
        if (description != null)
          Text(
            description,
            style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
          ),
        for (final portion in portions)
          // Portion left, price right. With very large text the price goes
          // to the next line instead of overflowing.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.md,
            children: [
              Text(portion.portion.label, style: text.bodyMedium),
              Text(
                formatRupees(portion.price),
                style: text.titleMedium?.copyWith(color: AppColors.primary),
              ),
            ],
          ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: photoUrl == null
          ? details
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.md,
              children: [
                DishPhoto(name: portions.first.name, url: photoUrl),
                Expanded(child: details),
              ],
            ),
    );
  }
}
