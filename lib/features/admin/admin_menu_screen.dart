import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/search_text.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/models/admin_menu.dart';
import '../../data/repositories/admin_repository.dart';
import 'widgets/admin_async.dart';
import 'widgets/dish_card.dart';
import 'widgets/drafts_card.dart';
import 'widgets/price_check_card.dart';

/// All dishes of one restaurant, by section, with search.
class AdminMenuScreen extends ConsumerStatefulWidget {
  const AdminMenuScreen({super.key, required this.restaurantId});

  final String restaurantId;

  @override
  ConsumerState<AdminMenuScreen> createState() => _AdminMenuScreenState();
}

class _AdminMenuScreenState extends ConsumerState<AdminMenuScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(AdminDish dish) =>
      matchesSearch(_search.text, '${dish.name} ${dish.section ?? ''}');

  @override
  Widget build(BuildContext context) {
    final provider = adminMenuProvider(widget.restaurantId);

    return Scaffold(
      appBar: AppBar(title: const Text('Menu')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            context.push(AppRoutes.adminNewDish(widget.restaurantId)),
        backgroundColor: AppColors.adminNavy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add dish'),
      ),
      body: ListView(
        // Space at the bottom, so the button never covers the last dish
        padding: const EdgeInsets.all(AppSpacing.md).copyWith(bottom: 96),
        children: [
          // Chrome cannot read text from photos
          if (!kIsWeb) ...[
            OutlinedButton.icon(
              onPressed: () =>
                  context.push(AppRoutes.adminScanMenu(widget.restaurantId)),
              icon: const Icon(Icons.document_scanner_outlined),
              label: const Text('Scan menu'),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          DraftsCard(restaurantId: widget.restaurantId),
          AdminAsync(
            value: ref.watch(provider),
            errorTitle: 'Could not load the menu',
            onRetry: () => ref.invalidate(provider),
            builder: _buildMenu,
          ),
        ],
      ),
    );
  }

  Widget _buildMenu(AdminMenu menu) {
    final text = Theme.of(context).textTheme;
    if (menu.dishes.isEmpty) {
      return EmptyState(
        icon: Icons.menu_book_outlined,
        title: 'No dishes yet',
        message: 'Tap "Add dish" to start the menu of ${menu.restaurantName}.',
      );
    }

    // Section name, then its dishes. The empty name is for dishes without one.
    final sections = <String, List<AdminDish>>{};
    for (final dish in menu.dishes.where(_matches)) {
      sections.putIfAbsent(dish.section ?? '', () => []).add(dish);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        Text(menu.restaurantName, style: text.titleLarge),
        PriceCheckCard(restaurantId: widget.restaurantId, menu: menu),
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          onTapOutside: (_) => FocusScope.of(context).unfocus(),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Dish or section',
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
        if (sections.isEmpty)
          const EmptyState(
            icon: Icons.search_off,
            title: 'Nothing found',
            message: 'Try another dish or section.',
          ),
        for (final MapEntry(key: section, value: dishes)
            in sections.entries) ...[
          Text(
            section.isEmpty ? 'No section' : section,
            style: text.titleLarge,
          ),
          for (final dish in dishes)
            DishCard(
              key: ValueKey(dish.id),
              restaurantId: widget.restaurantId,
              category: menu.category,
              dish: dish,
            ),
        ],
      ],
    );
  }
}
