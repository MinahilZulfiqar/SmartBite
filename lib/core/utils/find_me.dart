import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../data/models/map_point.dart';

/// Why we could not get the location, in words for the user.
class LocationProblem implements Exception {
  const LocationProblem(this.message, {this.isBlocked = false});

  final String message;

  /// The phone does not ask again. Only its settings can change that.
  final bool isBlocked;
}

/// Asks the phone where it is, once. The phone asks for permission by itself.
/// The location stays on the phone: we never save it or send it anywhere.
///
/// It is a provider, so tests can use a fake one.
final findMeProvider = Provider<Future<MapPoint> Function()>(
  (ref) => () async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationProblem(
        'Location is off. Turn it on in your phone and try again.',
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationProblem(
        'Without your location, we cannot show what is near you.',
      );
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationProblem(
        'SmartBite is not allowed to use your location.',
        isBlocked: true,
      );
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        // About 100 m. That is enough here, and faster than exact GPS.
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return MapPoint(position.latitude, position.longitude);
  },
);
