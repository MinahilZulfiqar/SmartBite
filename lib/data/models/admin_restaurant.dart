import 'map_point.dart';
import 'opening_hours.dart';
import 'restaurant.dart';
import 'restaurant_link.dart';

/// A short version of a restaurant for the admin lists. Unlike the public one,
/// it can also be a draft.
class AdminRestaurant {
  const AdminRestaurant({
    required this.id,
    required this.name,
    required this.category,
    required this.area,
    required this.isPublished,
    this.coverImageUrl,
  });

  factory AdminRestaurant.fromJson(Map<String, dynamic> json) =>
      AdminRestaurant(
        id: json['id'] as String,
        name: json['name'] as String,
        category: Category.fromCode(json['category'] as String),
        area: json['area'] as String,
        isPublished: json['status'] == 'published',
        coverImageUrl: json['cover_image_url'] as String?,
      );

  final String id;
  final String name;
  final Category category;
  final String area;
  final bool isPublished;
  final String? coverImageUrl;
}

/// Everything the admin page of one restaurant shows.
class AdminRestaurantPage {
  const AdminRestaurantPage({
    required this.id,
    required this.details,
    required this.isPublished,
    this.coverImageUrl,
    this.links = const [],
    this.dishCount = 0,
    this.dealCount = 0,
  });

  factory AdminRestaurantPage.fromJson(
    Map<String, dynamic> json,
  ) => AdminRestaurantPage(
    id: json['id'] as String,
    details: RestaurantDetails.fromJson(json),
    isPublished: json['status'] == 'published',
    coverImageUrl: json['cover_image_url'] as String?,
    links: [
      for (final link in json['restaurant_links'] as List)
        RestaurantLink.fromJson(link as Map<String, dynamic>),
    ],
    // Half and full of the same dish count as one
    dishCount: {
      for (final menu in json['menus'] as List)
        for (final item in (menu as Map<String, dynamic>)['menu_items'] as List)
          (menu['id'], (item as Map<String, dynamic>)['section'], item['name']),
    }.length,
    dealCount: (json['deals'] as List).length,
  );

  final String id;
  final RestaurantDetails details;
  final bool isPublished;
  final String? coverImageUrl;
  final List<RestaurantLink> links;
  final int dishCount;
  final int dealCount;
}

/// The fields of the admin form. The photo and the status are saved
/// separately, so they are not here.
class RestaurantDetails {
  const RestaurantDetails({
    required this.name,
    required this.category,
    required this.area,
    this.cuisines = const [],
    this.description,
    this.address,
    this.phone,
    this.openingHours = const OpeningHours({}),
    this.availability = Availability.open,
    this.location,
  });

  factory RestaurantDetails.fromJson(Map<String, dynamic> json) =>
      RestaurantDetails(
        name: json['name'] as String,
        category: Category.fromCode(json['category'] as String),
        area: json['area'] as String,
        cuisines: (json['cuisines'] as List).cast<String>(),
        description: json['description'] as String?,
        address: json['address'] as String?,
        phone: json['phone'] as String?,
        openingHours: OpeningHours.fromJson(
          json['opening_hours'] as Map<String, dynamic>,
        ),
        availability: Availability.fromCode(
          json['availability_status'] as String,
        ),
        location: MapPoint.fromDatabase(json['location'] as String?),
      );

  final String name;
  final Category category;
  final String area;
  final List<String> cuisines;
  final String? description;
  final String? address;
  final String? phone;
  final OpeningHours openingHours;
  final Availability availability;
  final MapPoint? location;

  /// For saving. The status is left out on purpose: the database makes every
  /// new restaurant a draft, and editing must not publish anything.
  Map<String, dynamic> toJson() => {
    'name': name,
    'category': category.code,
    'area': area,
    'cuisines': cuisines,
    'description': description,
    'address': address,
    'phone': phone,
    'opening_hours': openingHours.toJson(),
    'availability_status': availability.code,
    'location': location?.toDatabase(),
  };
}
