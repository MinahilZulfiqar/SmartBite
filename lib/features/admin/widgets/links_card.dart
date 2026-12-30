import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/restaurant_link.dart';
import '../../../data/repositories/admin_repository.dart';
import 'admin_async.dart';
import 'confirm_dialog.dart';
import 'link_dialog.dart';

/// The order and booking links. Each one is saved at once, by itself.
class LinksCard extends ConsumerWidget {
  const LinksCard({super.key, required this.restaurantId, required this.links});

  final String restaurantId;
  final List<RestaurantLink> links;

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref, [
    RestaurantLink? link,
  ]) async {
    final isSaved = await showLinkDialog(context, restaurantId, link);
    if (!isSaved || !context.mounted) return;
    reloadRestaurants(ref, id: restaurantId);
    showMessage(context, 'Link saved');
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    RestaurantLink link,
  ) async {
    final isSure = await confirm(
      context,
      title: 'Delete this link?',
      message: '${linkTypeLabel(link.type)}: ${link.label}\n${link.url}',
      action: 'Delete',
      isDanger: true,
    );
    if (!isSure || !context.mounted) return;
    try {
      await ref.read(adminRepositoryProvider).deleteLink(link.id!);
      if (!context.mounted) return;
      reloadRestaurants(ref, id: restaurantId);
      showMessage(context, 'Link deleted');
    } catch (error) {
      debugPrint('Delete link: $error');
      if (context.mounted) {
        showMessage(
          context,
          'Not deleted. You need internet for this. Check your connection and try again.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Order and booking links', style: text.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            if (links.isEmpty)
              Text(
                'No links yet. The app shows "Call to Book" when there is a '
                'phone number.',
                style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
              ),
            for (final link in links)
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(linkTypeLabel(link.type), style: text.bodySmall),
                        Text(link.label, style: text.titleMedium),
                        Text(
                          link.url,
                          style: text.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit ${link.label}',
                    onPressed: () => _edit(context, ref, link),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  IconButton(
                    tooltip: 'Delete ${link.label}',
                    onPressed: () => _delete(context, ref, link),
                    color: AppColors.danger,
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: () => _edit(context, ref),
              icon: const Icon(Icons.add_link),
              label: const Text('Add link'),
            ),
          ],
        ),
      ),
    );
  }
}
