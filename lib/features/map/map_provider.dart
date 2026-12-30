import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/internet.dart';

/// The map is made of small square pictures, called tiles. This loads them from
/// OpenStreetMap and keeps the seen ones on the phone for some time.
///
/// It is a provider, so tests can use fake tiles.
final mapTilesProvider = Provider<TileProvider Function()>(
  (ref) =>
      () => NetworkTileProvider(
        // OpenStreetMap blocks apps that do not say who they are
        headers: {'User-Agent': 'SmartBite (com.smartbitelahore.smartbite)'},
      ),
);

/// Checked each time the map page opens, and again after "Try again".
final mapInternetProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.watch(hasInternetProvider)(),
);
