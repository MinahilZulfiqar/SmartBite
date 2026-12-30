import 'deal.dart';
import 'map_point.dart';
import 'menu.dart';
import 'opening_hours.dart';
import 'restaurant_link.dart';

/// A restaurant with its menus, deals and links. Having everything in one
/// object lets us search and compare on the phone, without asking Supabase.
class Restaurant {
  const Restaurant({
    required this.id,
    required this.name,
    required this.category,
    required this.area,
    this.cuisines = const [],
    this.description,
    this.address,
    this.phone,
    this.location,
    this.coverImageUrl,
    this.openingHours = const OpeningHours({}),
    this.availability = Availability.open,
    this.availabilityUpdatedAt,
    this.isSample = false,
    this.menus = const [],
    this.deals = const [],
    this.links = const [],
  });

  /// Turns the data Supabase sends into a Restaurant.
  factory Restaurant.fromJson(Map<String, dynamic> json) => Restaurant(
    id: json['id'] as String,
    name: json['name'] as String,
    category: Category.fromCode(json['category'] as String),
    area: json['area'] as String,
    cuisines: (json['cuisines'] as List).cast<String>(),
    description: json['description'] as String?,
    address: json['address'] as String?,
    phone: json['phone'] as String?,
    location: MapPoint.fromDatabase(json['location'] as String?),
    coverImageUrl: json['cover_image_url'] as String?,
    openingHours: OpeningHours.fromJson(
      json['opening_hours'] as Map<String, dynamic>,
    ),
    availability: Availability.fromCode(json['availability_status'] as String),
    availabilityUpdatedAt: DateTime.parse(
      json['availability_updated_at'] as String,
    ).toLocal(), // the database uses UTC
    isSample: json['is_sample'] as bool,
    menus: [
      for (final menu in json['menus'] as List)
        Menu.fromJson(menu as Map<String, dynamic>),
    ],
    deals: [
      for (final deal in json['deals'] as List)
        Deal.fromJson(deal as Map<String, dynamic>),
    ],
    links: [
      for (final link in json['restaurant_links'] as List)
        RestaurantLink.fromJson(link as Map<String, dynamic>),
    ],
  );

  final String id;
  final String name;
  final Category category;
  final String area; // for example "Gulberg"
  final List<String> cuisines; // for example Mughlai, BBQ
  final String? description;
  final String? address;
  final String? phone;
  final MapPoint? location; // empty = not on the map
  final String? coverImageUrl;
  final OpeningHours openingHours;

  /// Reported by an admin. When it is not open, the opening hours do not count.
  final Availability availability;
  final DateTime? availabilityUpdatedAt;
  final bool isSample; // true = made-up demo data
  final List<Menu> menus;

  /// All deals, including expired ones. Screens should use [activeDeals].
  final List<Deal> deals;
  final List<RestaurantLink> links;

  /// The restaurant's own website, or else a delivery app such as Foodpanda.
  /// Null when people cannot order online.
  RestaurantLink? get orderLink {
    final orderLinks = links.where((link) => link.type == LinkType.order);
    return orderLinks.where((link) => link.isWebsite).firstOrNull ??
        orderLinks.firstOrNull;
  }

  RestaurantLink? get bookingLink =>
      links.where((link) => link.type == LinkType.booking).firstOrNull;

  /// Every dish from every menu, in one list.
  List<MenuItem> get allItems => [for (final menu in menus) ...menu.items];

  /// Dishes that people can order now. Prices and their status use only these.
  Iterable<MenuItem> get availableItems =>
      allItems.where((dish) => dish.isAvailable);

  PriceStatus? priceStatusAt(DateTime now) =>
      menuPriceStatus(availableItems, now);

  /// Null when we do not know the opening hours.
  bool? isOpenAt(DateTime now) {
    if (availability != Availability.open) return false;
    return openingHours.isUnknown ? null : openingHours.isOpenAt(now);
  }

  /// Closed now, but only because of its opening hours. Not for a place that
  /// is temporarily or permanently closed.
  bool isClosedForNowAt(DateTime now) =>
      availability == Availability.open && isOpenAt(now) == false;

  List<Deal> activeDeals(DateTime now) =>
      deals.where((deal) => deal.isActiveOn(now)).toList();

  /// The cheapest available dish, for "From Rs. 350". Null without dishes.
  int? get lowestPrice => _sortedPrices.firstOrNull;

  int? get highestPrice => _sortedPrices.lastOrNull;

  /// The middle price when all available dishes are sorted by price. We do not
  /// use the cheapest one, because a Rs 90 naan would make every place look
  /// cheap. It is null when there are no dishes.
  int? get typicalPrice {
    final prices = _sortedPrices;
    return prices.isEmpty ? null : prices[prices.length ~/ 2];
  }

  List<int> get _sortedPrices =>
      [for (final dish in availableItems) dish.price]..sort();
}

/// Is the restaurant running at all? [code] is the value in the database,
/// [label] is what the user sees.
enum Availability {
  open('open', 'Open as usual'),
  temporarilyClosed('temporarily_closed', 'Temporarily closed'),
  permanentlyClosed('permanently_closed', 'Permanently closed');

  const Availability(this.code, this.label);

  static Availability fromCode(String code) =>
      values.firstWhere((availability) => availability.code == code);

  final String code;
  final String label;
}

/// The four browse categories. [code] is the value in the database, [label] is
/// what the user sees.
enum Category {
  desi('desi', 'Desi'),
  fastFood('fast_food', 'Fast Food'),
  continental('continental', 'Continental'),
  coffeeShop('coffee_shop', 'Coffee Shops');

  const Category(this.code, this.label);

  static Category fromCode(String code) =>
      values.firstWhere((category) => category.code == code);

  final String code;
  final String label;
}
