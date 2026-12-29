import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../explore/explore_provider.dart';

/// Looks like a search field, but it is a button: the real search is on
/// Explore, so we do not need two search screens. The filters are there too.
class HomeSearchBar extends ConsumerWidget {
  const HomeSearchBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;

    void openSearch() {
      // Starts fresh, so old filters do not hide what people search for
      ref.read(exploreFilterProvider.notifier).clear();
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
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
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
            ],
          ),
        ),
      ),
    );
  }
}
