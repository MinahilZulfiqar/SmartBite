import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/category_icon.dart';
import '../../../data/models/restaurant.dart';
import '../../explore/explore_provider.dart';

/// The four categories. Tapping one opens Explore with it selected.
class CategoryTiles extends ConsumerWidget {
  const CategoryTiles({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Four in a row. On a small phone or with large text the names do not
        // fit, so we use two rows of two.
        final neededWidth = MediaQuery.textScalerOf(context).scale(80);
        final perRow = constraints.maxWidth / 4 >= neededWidth ? 4 : 2;

        return Column(
          spacing: AppSpacing.sm,
          children: [
            for (final row in [
              for (var i = 0; i < Category.values.length; i += perRow)
                Category.values.sublist(i, i + perRow),
            ])
              // Makes all tiles in a row as tall as the tallest one
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.sm,
                  children: [
                    for (final category in row)
                      Expanded(
                        child: _Tile(
                          category: category,
                          onTap: () {
                            ref
                                .read(exploreFilterProvider.notifier)
                                .showOnly(category);
                            context.go(AppRoutes.explore);
                          },
                        ),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.category, required this.onTap});

  final Category category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.md,
          ),
          child: Column(
            children: [
              Icon(categoryIcon(category), size: 28, color: AppColors.primary),
              const SizedBox(height: AppSpacing.sm),
              Text(
                category.label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
