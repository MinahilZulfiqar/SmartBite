import 'dart:typed_data';

import 'package:geolocator/geolocator.dart' show Geolocator;

/// A place on the map. The database column is called "location".
class MapPoint {
  const MapPoint(this.latitude, this.longitude);

  final double latitude; // north-south, about 31.5 in Lahore
  final double longitude; // east-west, about 74.3 in Lahore

  /// Reads "31.5110, 74.3510", the way Google Maps copies it.
  /// Null when it is not two numbers.
  static MapPoint? parse(String text) {
    final parts = text.split(',');
    if (parts.length != 2) return null;
    final latitude = double.tryParse(parts[0].trim());
    final longitude = double.tryParse(parts[1].trim());
    if (latitude == null || longitude == null) return null;
    return MapPoint(latitude, longitude);
  }

  /// The database sends a point as hexadecimal text (PostGIS calls it EWKB).
  /// It is 1 byte for the byte order, 4 for the type, 4 for the map system,
  /// then 8 for the longitude and 8 for the latitude.
  static MapPoint? fromDatabase(String? hex) {
    if (hex == null || hex.length != 50) return null;
    final bytes = Uint8List.fromList([
      for (var i = 0; i < hex.length; i += 2)
        int.parse(hex.substring(i, i + 2), radix: 16),
    ]);
    final data = ByteData.sublistView(bytes);
    final order = bytes[0] == 1 ? Endian.little : Endian.big;
    return MapPoint(data.getFloat64(17, order), data.getFloat64(9, order));
  }

  /// In a straight line, so the road is longer. Calculated on the phone.
  double kmTo(MapPoint other) =>
      Geolocator.distanceBetween(
        latitude,
        longitude,
        other.latitude,
        other.longitude,
      ) /
      1000;

  /// Longitude comes first in the database.
  String toDatabase() => 'POINT($longitude $latitude)';

  /// A box around Lahore. It catches typing mistakes and swapped numbers.
  bool get isInLahore =>
      latitude > 31.1 &&
      latitude < 31.8 &&
      longitude > 73.9 &&
      longitude < 74.8;

  @override
  String toString() => '$latitude, $longitude';
}
