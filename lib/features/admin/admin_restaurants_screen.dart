import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/restaurant_photo.dart';
import '../../data/models/admin_restaurant.dart';
import '../../data/repositories/admin_repository.dart';
import 'widgets/admin_async.dart';
import 'widgets/status_label.dart';

/// All restaurants, drafts included, with search and a status filter.
class AdminRestaurantsScreen extends ConsumerStatefulWidget {
  const AdminRestaurantsScreen({super.key});

  @override
  ConsumerState<AdminRestaurantsScreen> createState() =>
      _AdminRestaurantsScreenState();
}

class _AdminRestaurantsScreenState
    extends ConsumerState<AdminRestaurantsScreen> {
  final _search = TextEditingController();
  bool? _published; // null = all, true = published, false = draft

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(AdminRestaurant restaurant) {
    final words = _search.text.toLowerCase().split(' ');
    final text =
        '${restaurant.name} ${restaurant.area} ${restaurant.category.label}'
            .toLowerCase();
    return words.every(text.contains) &&
        (_published == null || restaurant.isPublished == _published);
  }

  void _clear() => setState(() {
    _search.clear();
    _published = null;
  });

  @override
  Widget build(BuildContext context) {
    final restaurants = ref.watch(adminRestaurantsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Restaurants')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.adminNewRestaurant),
        backgroundColor: AppColors.adminNavy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add restaurant'),
      ),
      body: AdminRefresh(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          // Space at the bottom, so the button never covers the last card
          padding: const EdgeInsets.all(AppSpacing.md).copyWith(bottom: 96),
          children: [
            AdminAsync(
              value: restaurants,
              errorTitle: 'Could not load restaurants',
              onRetry: () => ref.invalidate(adminRestaurantsProvider),
              builder: (list) => list.isEmpty
                  ? const EmptyState(
                      icon: Icons.storefront_outlined,
                      title: 'No restaurants yet',
                      message: 'Tap "Add restaurant" to make the first one.',
                    )
                  : _buildList(list),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(List<AdminRestaurant> all) {
    final results = all.where(_matches).toList();
    final published = all.where((r) => r.isPublished).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          onTapOutside: (_) => FocusScope.of(context).unfocus(),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Name, area or category',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    onPressed: () => setState(_search.clear),
                    icon: const Icon(Icons.close),
                  ),
          ),
        ),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final (label, value) in [
              ('All ${all.length}', null),
              ('Published $published', true),
              ('Draft ${all.length - published}', false),
            ])
              ChoiceChip(
                label: Text(label),
                selected: _published == value,
                onSelected: (_) => setState(() => _published = value),
              ),
          ],
        ),
        if (results.isEmpty)
          EmptyState(
            icon: Icons.search_off,
            title: 'Nothing found',
            message: 'Try another search or status.',
            action: OutlinedButton(
              onPressed: _clear,
              child: const Text('Show all'),
            ),
          ),
        for (final restaurant in results) _RestaurantTile(restaurant),
      ],
    );
  }
}

/// Tap it to open the restaurant's admin page.
class _RestaurantTile extends StatelessWidget {
  const _RestaurantTile(this.restaurant);

  final AdminRestaurant restaurant;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias, // keeps the photo and tap effect inside
      child: InkWell(
        onTap: () => context.push(AppRoutes.adminRestaurant(restaurant.id)),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            spacing: AppSpacing.sm,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.small),
                child: SizedBox.square(
                  dimension: 80,
                  child: RestaurantPhoto(
                    category: restaurant.category,
                    url: restaurant.coverImageUrl,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(restaurant.name, style: text.titleMedium),
                    Text(
                      '${restaurant.category.label} • ${restaurant.area}',
                      style: text.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    StatusLabel(isPublished: restaurant.isPublished),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
