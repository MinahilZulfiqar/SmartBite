import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/open_link.dart';
import '../../../data/models/map_point.dart';

/// Shows the restaurant in the map app of the phone, which can give directions.
class DirectionsButton extends ConsumerWidget {
  const DirectionsButton({
    super.key,
    required this.name,
    required this.location,
  });

  final String name;
  final MapPoint location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> open() async {
      // Taken before waiting, because the page may be closed afterwards
      final messenger = ScaffoldMessenger.of(context);
      final opened = await ref.read(openLinkProvider)(_link);
      if (opened) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Could not open a map app.')),
        );
    }

    return OutlinedButton.icon(
      onPressed: open,
      icon: const Icon(Icons.directions_outlined, size: 20),
      label: const Text('Directions'),
    );
  }

  Uri get _link {
    final MapPoint(:latitude, :longitude) = location;
    // Chrome has no map app, so there it opens the OpenStreetMap website
    if (kIsWeb) {
      return Uri.parse(
        'https://www.openstreetmap.org/?mlat=$latitude&mlon=$longitude&zoom=17',
      );
    }
    // "geo:" opens any map app. The name in brackets is shown next to the pin.
    final point = '$latitude,$longitude';
    return Uri.parse('geo:$point?q=$point(${Uri.encodeComponent(name)})');
  }
}
