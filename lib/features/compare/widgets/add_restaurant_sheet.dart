import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/category_icon.dart';
import '../../../data/models/restaurant.dart';
import '../compare_provider.dart';

/// Lets people choose a restaurant without leaving the Compare tab.
Future<void> showAddRestaurantSheet(
  BuildContext context,
  WidgetRef ref,
  List<Restaurant> restaurants,
) async {
  final chosen = ref.read(comparedRestaurantsProvider);
  final id = await showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true, // also covers the bottom tabs
    useSafeArea: true,
    isScrollControlled: true, // lets the sheet be taller than half the screen
    showDragHandle: true,
    builder: (context) => _AddRestaurantSheet(
      restaurants: [
        for (final restaurant in restaurants)
          if (!chosen.contains(restaurant)) restaurant,
      ],
    ),
  );
  if (id != null && context.mounted) ref.read(compareProvider.notifier).add(id);
}

class _AddRestaurantSheet extends StatelessWidget {
  const _AddRestaurantSheet({required this.restaurants});

  final List<Restaurant> restaurants;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return ListView(
      shrinkWrap: true, // only as tall as the list
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Text('Add restaurant', style: text.titleLarge),
        ),
        if (restaurants.isEmpty)
          const Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: Text('There are no other restaurants yet.'),
          ),
        for (final restaurant in restaurants)
          ListTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.primaryLight,
              child: Icon(
                categoryIcon(restaurant.category),
                color: AppColors.primary,
              ),
            ),
            title: Text(restaurant.name, style: text.titleMedium),
            subtitle: Text(
              '${restaurant.category.label} • ${restaurant.area}',
              style: text.bodySmall,
            ),
            onTap: () => Navigator.pop(context, restaurant.id),
          ),
      ],
    );
  }
}
