import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/open_link.dart';
import '../../../data/models/restaurant.dart';
import '../map_provider.dart';
import 'restaurant_pin.dart';

/// The map with one pin for each restaurant. All of them must have a location.
class RestaurantMap extends ConsumerStatefulWidget {
  const RestaurantMap({
    super.key,
    required this.restaurants,
    required this.selectedId,
    required this.onSelected,
  });

  final List<Restaurant> restaurants;
  final String? selectedId;

  /// Gives null when people tap the map next to the pins.
  final ValueChanged<String?> onSelected;

  @override
  ConsumerState<RestaurantMap> createState() => _RestaurantMapState();
}

class _RestaurantMapState extends ConsumerState<RestaurantMap> {
  final _controller = MapController();
  late final _tiles = ref.read(mapTilesProvider)();

  static const _lahore = LatLng(31.52, 74.34);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  LatLng _pointOf(Restaurant restaurant) =>
      LatLng(restaurant.location!.latitude, restaurant.location!.longitude);

  /// The last pin is drawn on top of the others.
  List<Restaurant> _selectedLast() => [
    ...widget.restaurants.where((r) => r.id != widget.selectedId),
    ...widget.restaurants.where((r) => r.id == widget.selectedId),
  ];

  void _select(Restaurant restaurant) {
    widget.onSelected(restaurant.id);
    // The card makes the map smaller. Move the map only if that hides the pin,
    // so the other pins stay where they are.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final camera = _controller.camera;
      final point = _pointOf(restaurant);
      if (!camera.visibleBounds.contains(point)) {
        _controller.move(point, camera.zoom);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final points = [for (final r in widget.restaurants) _pointOf(r)];

    return FlutterMap(
      mapController: _controller,
      options: MapOptions(
        initialCenter: _lahore,
        initialZoom: 12,
        // Starts with all pins on the screen
        initialCameraFit: points.isEmpty
            ? null
            : CameraFit.coordinates(
                coordinates: points,
                // More space at the top, for the photo and name of a pin
                padding: const EdgeInsets.fromLTRB(64, 104, 64, 40),
                maxZoom: 15,
              ),
        minZoom: 9,
        maxZoom: 19, // OpenStreetMap has no closer pictures
        interactionOptions: const InteractionOptions(
          // No turning, so north is always up
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
        onTap: (_, _) => widget.onSelected(null),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          tileProvider: _tiles,
        ),
        MarkerLayer(
          markers: [
            for (final restaurant in _selectedLast())
              Marker(
                key: ValueKey(restaurant.id),
                point: _pointOf(restaurant),
                width: RestaurantPin.size.width,
                height: RestaurantPin.size.height,
                // The tip of the pin is on the place, not its middle
                alignment: Alignment.topCenter,
                child: RestaurantPin(
                  restaurant: restaurant,
                  isSelected: restaurant.id == widget.selectedId,
                  onTap: () => _select(restaurant),
                ),
              ),
          ],
        ),
        const _Attribution(),
      ],
    );
  }
}

/// OpenStreetMap is free, but its rules say that this text must be visible.
class _Attribution extends ConsumerWidget {
  const _Attribution();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Align(
      alignment: Alignment.bottomRight,
      child: GestureDetector(
        onTap: () => ref.read(openLinkProvider)(
          Uri.parse('https://www.openstreetmap.org/copyright'),
        ),
        child: Container(
          color: AppColors.surface,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          child: Text(
            '© OpenStreetMap contributors',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ),
    );
  }
}
