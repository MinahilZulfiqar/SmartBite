/// One "Order Online" or "Book a Table" link. It opens outside the app.
class RestaurantLink {
  const RestaurantLink({
    required this.type,
    required this.label,
    required this.url,
  });

  factory RestaurantLink.fromJson(Map<String, dynamic> json) => RestaurantLink(
    type: LinkType.values.byName(json['link_type'] as String),
    label: json['label'] as String,
    url: json['url'] as String,
  );

  final LinkType type;
  final String label; // for example "Restaurant website"
  final String url;

  /// The database has no separate field for this, so the label must say it,
  /// for example "Restaurant website".
  bool get isWebsite => label.toLowerCase().contains('website');
}

/// The names match the values in the database.
enum LinkType { order, booking }
