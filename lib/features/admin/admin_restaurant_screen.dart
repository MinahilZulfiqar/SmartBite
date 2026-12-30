import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/restaurant_photo.dart';
import '../../data/models/admin_restaurant.dart';
import '../../data/repositories/admin_repository.dart';
import 'widgets/admin_async.dart';
import 'widgets/confirm_dialog.dart';
import 'widgets/details_card.dart';
import 'widgets/links_card.dart';
import 'widgets/status_label.dart';

/// Everything about one restaurant in one place: status, details, links, menu
/// and deals.
class AdminRestaurantScreen extends ConsumerWidget {
  const AdminRestaurantScreen({super.key, required this.restaurantId});

  final String restaurantId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = adminRestaurantProvider(restaurantId);

    return Scaffold(
      appBar: AppBar(title: const Text('Restaurant')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          AdminAsync(
            value: ref.watch(provider),
            errorTitle: 'Could not load this restaurant',
            onRetry: () => ref.invalidate(provider),
            builder: (restaurant) => _Content(restaurant: restaurant),
          ),
        ],
      ),
    );
  }
}

class _Content extends ConsumerStatefulWidget {
  const _Content({required this.restaurant});

  final AdminRestaurantPage restaurant;

  @override
  ConsumerState<_Content> createState() => _ContentState();
}

class _ContentState extends ConsumerState<_Content> {
  bool _isBusy = false; // turns the buttons off while something is saving

  /// Publish or unpublish, after asking.
  Future<void> _changeStatus() async {
    final restaurant = widget.restaurant;
    final publish = !restaurant.isPublished;
    final missing = _missing(restaurant);

    final isSure = await confirm(
      context,
      title: publish
          ? 'Publish this restaurant?'
          : 'Unpublish this restaurant?',
      message: publish
          ? 'Everyone will see ${restaurant.details.name} in the app.'
                '${missing.isEmpty ? '' : '\n\nStill missing: ${missing.join(', ')}.'}'
          : '${restaurant.details.name} becomes a draft and disappears from '
                'the app. Nothing is deleted, and you can publish it again.',
      action: publish ? 'Publish' : 'Unpublish',
    );
    if (!isSure || !mounted) return;

    setState(() => _isBusy = true);
    try {
      await ref
          .read(adminRepositoryProvider)
          .setPublished(restaurant.id, publish);
      if (!mounted) return;
      reloadRestaurants(ref, id: restaurant.id);
      showMessage(context, publish ? 'Published' : 'Moved to drafts');
    } catch (error) {
      _showError(error);
    }
    if (mounted) setState(() => _isBusy = false);
  }

  Future<void> _delete() async {
    setState(() => _isBusy = true);
    try {
      // Load it again first, so the numbers in the question are correct
      final id = widget.restaurant.id;
      final restaurant = await ref
          .read(adminRepositoryProvider)
          .getRestaurant(id);
      if (!mounted) return;
      final isSure = await confirm(
        context,
        title: 'Delete ${restaurant.details.name}?',
        message: deleteWarning(restaurant),
        action: 'Delete',
        isDanger: true,
      );
      if (isSure) {
        await ref.read(adminRepositoryProvider).deleteRestaurant(id);
        if (!mounted) return;
        reloadRestaurants(ref);
        showMessage(context, 'Restaurant deleted');
        context.pop();
        return;
      }
    } catch (error) {
      _showError(
        error,
        'Not deleted. You need internet for this. Check your connection and try again.',
      );
    }
    if (mounted) setState(() => _isBusy = false);
  }

  void _showError(Object error, [String? message]) {
    debugPrint('Admin restaurant: $error');
    if (mounted) showMessage(context, message ?? adminErrorMessage(error));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final restaurant = widget.restaurant;
    final details = restaurant.details;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.medium),
          child: RestaurantPhoto(
            category: details.category,
            url: restaurant.coverImageUrl,
            height: 160,
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.xs,
          children: [
            Text(details.name, style: text.headlineMedium),
            Text(
              '${details.category.label} • ${details.area}',
              style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
            ),
            StatusLabel(isPublished: restaurant.isPublished),
          ],
        ),
        if (restaurant.isPublished)
          OutlinedButton.icon(
            onPressed: _isBusy ? null : _changeStatus,
            icon: const Icon(Icons.visibility_off_outlined),
            label: const Text('Unpublish'),
          )
        else
          FilledButton.icon(
            onPressed: _isBusy ? null : _changeStatus,
            icon: const Icon(Icons.publish),
            label: const Text('Publish'),
          ),
        DetailsCard(
          details: details,
          onEdit: _isBusy
              ? null
              : () =>
                    context.push(AppRoutes.adminEditRestaurant(restaurant.id)),
        ),
        LinksCard(restaurantId: restaurant.id, links: restaurant.links),
        _PageCard(
          icon: Icons.menu_book_outlined,
          title: 'Menu',
          subtitle: _count(restaurant.dishCount, 'dish', 'dishes'),
          page: AppRoutes.adminMenu(restaurant.id),
        ),
        _PageCard(
          icon: Icons.local_offer_outlined,
          title: 'Deals',
          subtitle: _count(restaurant.dealCount, 'deal', 'deals'),
          page: AppRoutes.adminDeals(restaurant.id),
        ),
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: AppColors.danger),
          onPressed: _isBusy ? null : _delete,
          icon: const Icon(Icons.delete_outline),
          label: const Text('Delete restaurant'),
        ),
      ],
    );
  }
}

/// A card that opens another page.
class _PageCard extends StatelessWidget {
  const _PageCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.page,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String page;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias, // keeps the tap effect inside corners
    child: ListTile(
      leading: Icon(icon),
      title: Text(title, style: Theme.of(context).textTheme.titleLarge),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(page),
    ),
  );
}

/// Things people will look for on the restaurant page.
List<String> _missing(AdminRestaurantPage restaurant) => [
  if (restaurant.dishCount == 0) 'dishes',
  if (restaurant.details.openingHours.isUnknown) 'opening hours',
  if (restaurant.details.address == null) 'address',
  if (restaurant.details.phone == null) 'phone',
  if (restaurant.coverImageUrl == null) 'photo',
];

/// Says exactly what is lost with a delete. We cannot count favourites, because
/// the security rules keep them private, also from admins.
String deleteWarning(AdminRestaurantPage restaurant) {
  final lost = [
    if (restaurant.dishCount > 0)
      'its menu with ${_count(restaurant.dishCount, 'dish', 'dishes')}',
    if (restaurant.dealCount > 0) _count(restaurant.dealCount, 'deal', 'deals'),
    if (restaurant.links.isNotEmpty)
      _count(restaurant.links.length, 'link', 'links'),
    if (restaurant.coverImageUrl != null) 'its photo',
    'all its reviews, and it leaves people\'s favourites',
  ];
  return 'This deletes the restaurant and:\n'
      '${lost.map((item) => '• $item').join('\n')}\n\n'
      'You cannot undo this.'
      '${restaurant.isPublished ? ' To only hide it, use Unpublish.' : ''}';
}

String _count(int number, String one, String many) =>
    '$number ${number == 1 ? one : many}';
