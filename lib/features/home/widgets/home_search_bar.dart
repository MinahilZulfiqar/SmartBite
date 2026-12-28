import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../explore/explore_provider.dart';

/// Looks like a search field, but it is a button: the real search is on
/// Explore, so we do not need two search screens.
class HomeSearchBar extends ConsumerWidget {
  const HomeSearchBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;

    void openSearch() {
      context.go(AppRoutes.explore);
      // Wait until Explore is on screen, then open its keyboard
      final focusNode = ref.read(exploreSearchFocusProvider);
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => focusNode.requestFocus(),
      );
    }

    return Card(
      clipBehavior: Clip.antiAlias, // keeps the tap effect inside corners
      child: InkWell(
        onTap: openSearch,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xs),
          child: Row(
            children: [
              const SizedBox(width: AppSpacing.sm),
              const Icon(Icons.search, color: AppColors.textMuted),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Search restaurants, cuisines, dishes...',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Open filters',
                onPressed: () => context.go(AppRoutes.explore),
                style: IconButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.small),
                  ),
                ),
                icon: const Icon(Icons.filter_list),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
