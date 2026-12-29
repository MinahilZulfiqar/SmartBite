import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/pull_to_refresh.dart';
import '../../data/models/restaurant.dart';
import 'menu_search.dart';
import 'widgets/menu_section.dart';
import 'widgets/menu_tabs.dart';
import 'widgets/price_status_badge.dart';
import 'widgets/restaurant_by_id.dart';

/// All dishes of one restaurant, with category tabs and a search box.
class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key, required this.restaurantId});

  final String restaurantId;

  @override
  Widget build(BuildContext context) => RestaurantById(
    id: restaurantId,
    builder: (restaurant) => _Menu(restaurant: restaurant),
  );
}

class _Menu extends StatefulWidget {
  const _Menu({required this.restaurant});

  final Restaurant restaurant;

  @override
  State<_Menu> createState() => _MenuState();
}

class _MenuState extends State<_Menu> {
  final _searchText = TextEditingController();
  final _scroll = ScrollController();
  String? _openTab; // a section name, or null for "All"

  @override
  void dispose() {
    _searchText.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _openSection(String? section) {
    setState(() => _openTab = section);
    _scroll.jumpTo(0); // so a new tab always starts at its first dish
  }

  // Searching looks in the whole menu, so it also goes back to "All".
  // Otherwise "lassi" would find nothing while the BBQ tab is open.
  void _search(String _) => setState(() => _openTab = null);

  void _clearSearch() {
    _searchText.clear();
    _search('');
  }

  @override
  Widget build(BuildContext context) {
    final restaurant = widget.restaurant;
    final tabs = menuSections(restaurant).keys.toList();
    // After a refresh the open section may be gone. Then we show "All".
    final openTab = tabs.contains(_openTab) ? _openTab : null;
    final found = menuSections(restaurant, query: _searchText.text);
    if (openTab != null) found.removeWhere((name, _) => name != openTab);

    return Scaffold(
      appBar: AppBar(title: Text(restaurant.name)),
      body: tabs.isEmpty
          ? const EmptyState(
              icon: Icons.menu_book_outlined,
              title: 'No menu yet',
              message: 'We have not added the dishes of this restaurant.',
            )
          : SafeArea(
              top: false,
              child: PullToRefresh(
                child: CustomScrollView(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    SliverToBoxAdapter(child: _top(restaurant)),
                    // Stays at the top while the dishes scroll under it
                    PinnedHeaderSliver(
                      child: MenuTabs(
                        sections: tabs,
                        openSection: openTab,
                        onOpen: _openSection,
                      ),
                    ),
                    if (found.isEmpty)
                      SliverToBoxAdapter(child: _nothingFound())
                    else
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        sliver: SliverList.list(
                          children: [
                            for (final MapEntry(:key, :value) in found.entries)
                              MenuSection(name: key, dishes: value),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }

  /// The price status and the search box.
  Widget _top(Restaurant restaurant) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.md,
        children: [
          PriceStatusBadge(items: restaurant.availableItems),
          TextField(
            controller: _searchText,
            onChanged: _search,
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search this menu',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchText.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: _clearSearch,
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _nothingFound() => EmptyState(
    icon: Icons.search_off,
    title: 'No dish found',
    message: 'Try another word, or look through the whole menu.',
    action: FilledButton.tonal(
      onPressed: _clearSearch,
      child: const Text('Show whole menu'),
    ),
  );
}
