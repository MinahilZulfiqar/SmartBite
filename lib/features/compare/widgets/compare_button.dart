import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/restaurant.dart';
import '../compare_provider.dart';

/// Adds a restaurant to the Compare tab. A second tap removes it again.
class CompareButton extends ConsumerWidget {
  const CompareButton({super.key, required this.restaurant});

  final Restaurant restaurant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdded = ref
        .watch(comparedRestaurantsProvider)
        .any((r) => r.id == restaurant.id);

    void toggle() {
      final compare = ref.read(compareProvider.notifier);
      if (isAdded) {
        compare.remove(restaurant.id);
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        return;
      }
      final added = compare.add(restaurant.id);
      final count = ref.read(comparedRestaurantsProvider).length;
      _showMessage(
        context,
        !added
            ? 'You can compare $maxCompared restaurants. Remove one first.'
            : count < maxCompared
            ? 'Added. Choose one more restaurant to compare.'
            : 'Ready to compare.',
      );
    }

    return Semantics(
      selected: isAdded, // screen readers say that it is on
      child: FilledButton.icon(
        onPressed: toggle,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primaryLight,
          foregroundColor: AppColors.primary,
          side: isAdded ? const BorderSide(color: AppColors.primary) : null,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        ),
        icon: Icon(isAdded ? Icons.check : Icons.swap_vert, size: 20),
        label: Text(isAdded ? 'Added' : 'Compare'),
      ),
    );
  }

  /// This page has no bottom tabs, so the message has a button to Compare.
  void _showMessage(BuildContext context, String message) {
    final router = GoRouter.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar() // so many taps do not make a queue
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          persist: false, // goes away by itself, also with a button
          action: SnackBarAction(
            label: 'Open Compare',
            onPressed: () => router.go(AppRoutes.compare),
          ),
        ),
      );
  }
}
