import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/restaurant_card.dart';
import '../../core/widgets/restaurants_loader.dart';
import '../../data/models/restaurant.dart';
import '../explore/explore_provider.dart';
import 'map_provider.dart';
import 'widgets/restaurant_map.dart';

// The map page. Everything for it is in the lib/features/map folder. Lines in
// other files that use it are marked with the words MAP PAGE.
//
// To remove the page:
// 1. Delete lib/features/map and test/map_test.dart.
// 2. Search the project for MAP PAGE and delete those lines. Between
//    "MAP PAGE start" and "MAP PAGE end", delete everything.
// 3. Run: flutter pub remove flutter_map latlong2
//
// "Near me" and "Directions" do not need this page, so they keep working.

/// The restaurants from Explore on a map, with the same search and filters.
class MapScreen extends ConsumerWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(exploreFilterProvider);
    final internet = ref.watch(mapInternetProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Map')),
      body: internet.isLoading
          ? const Center(
              child: CircularProgressIndicator(semanticsLabel: 'Loading map'),
            )
          : internet.value == false
          ? EmptyState(
              icon: Icons.cloud_off,
              title: 'The map needs internet',
              message: 'You can still search and see menus in Explore.',
              action: OutlinedButton(
                onPressed: () => ref.invalidate(mapInternetProvider),
                child: const Text('Try again'),
              ),
            )
          : RestaurantsLoader(
              builder: (all) =>
                  _MapWithCard(results: filter.apply(all, DateTime.now())),
            ),
    );
  }
}

/// How many places are on the map, the map, and the card of the tapped pin.
class _MapWithCard extends ConsumerStatefulWidget {
  const _MapWithCard({required this.results});

  final List<Restaurant> results;

  @override
  ConsumerState<_MapWithCard> createState() => _MapWithCardState();
}

class _MapWithCardState extends ConsumerState<_MapWithCard> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final onMap = [
      for (final restaurant in widget.results)
        if (restaurant.location != null) restaurant,
    ];
    final me = ref.watch(nearMeProvider);
    final selected = onMap.where((r) => r.id == _selectedId).firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Text(_countText(onMap.length, widget.results.length)),
        ),
        Expanded(
          child: RestaurantMap(
            restaurants: onMap,
            selectedId: selected?.id,
            onSelected: (id) => setState(() => _selectedId = id),
          ),
        ),
        // Under the map and not on top of it, so it never hides a pin
        if (selected != null)
          ConstrainedBox(
            // With very large text the card scrolls, and the map stays visible
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.4,
            ),
            child: SingleChildScrollView(
              child: SafeArea(
                top: false,
                minimum: const EdgeInsets.all(AppSpacing.md),
                child: RestaurantCard(
                  restaurant: selected,
                  distanceKm: me == null ? null : selected.location?.kmTo(me),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// "4 restaurants on the map. 2 have no location yet."
String _countText(int onMap, int results) {
  if (results == 0) {
    return 'Nothing found. Change your search or filters in Explore.';
  }
  final missing = results - onMap;
  final places = onMap == 1 ? '1 restaurant' : '$onMap restaurants';
  return [
    '$places on the map.',
    if (missing > 0)
      '$missing ${missing == 1 ? 'has' : 'have'} no location yet.',
  ].join(' ');
}
