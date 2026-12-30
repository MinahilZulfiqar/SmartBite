import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formats.dart';
import '../../../data/repositories/admin_repository.dart';

/// The scanned menus that still wait for a check. It shows nothing when there
/// are none.
class DraftsCard extends ConsumerWidget {
  const DraftsCard({super.key, required this.restaurantId});

  final String restaurantId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // No loading circle or error here, because the menu below has both
    final drafts = ref.watch(adminDraftsProvider(restaurantId)).value ?? [];
    if (drafts.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Card(
        clipBehavior: Clip.antiAlias, // keeps the tap effect inside the corners
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md).copyWith(bottom: 0),
              child: Text(
                'Drafts to check',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final draft in drafts)
              ListTile(
                leading: const Icon(Icons.fact_check_outlined),
                title: Text(
                  draft.dishes.length == 1
                      ? '1 dish'
                      : '${draft.dishes.length} dishes',
                ),
                subtitle: Text('Scanned ${formatDateTime(draft.createdAt)}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    context.push(AppRoutes.adminDraft(restaurantId, draft.id)),
              ),
          ],
        ),
      ),
    );
  }
}
