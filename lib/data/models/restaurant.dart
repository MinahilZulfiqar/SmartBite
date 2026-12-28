/// One row from the restaurants table. More fields are added when a screen
/// needs them.
class Restaurant {
  const Restaurant({required this.id, required this.name, required this.area});

  /// Turns the data Supabase sends into a Restaurant.
  factory Restaurant.fromJson(Map<String, dynamic> json) => Restaurant(
    id: json['id'] as String,
    name: json['name'] as String,
    area: json['area'] as String,
  );

  final String id;
  final String name;
  final String area;
}
