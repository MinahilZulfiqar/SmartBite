/// A group of dishes, for example "Main menu" or "Breakfast".
class Menu {
  const Menu({required this.id, required this.name, required this.items});

  factory Menu.fromJson(Map<String, dynamic> json) => Menu(
    id: json['id'] as String,
    name: json['name'] as String,
    items: [
      for (final item in json['menu_items'] as List)
        MenuItem.fromJson(item as Map<String, dynamic>),
    ],
  );

  final String id;
  final String name;
  final List<MenuItem> items;
}

/// One dish in one portion. Half and full are two separate items.
class MenuItem {
  const MenuItem({
    required this.id,
    required this.name,
    required this.portion,
    required this.price,
    this.description,
    this.section,
    this.course,
    this.serves = 1,
    this.priceVerifiedAt,
    this.imageUrl,
    this.isAvailable = true,
  });

  factory MenuItem.fromJson(Map<String, dynamic> json) {
    final verifiedAt = json['price_verified_at'] as String?;
    return MenuItem(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      section: json['section'] as String?,
      course: Course.fromCode(json['course'] as String?),
      serves: json['serves'] as int,
      portion: Portion.fromCode(json['portion'] as String),
      price: json['price'] as int,
      priceVerifiedAt: verifiedAt == null
          ? null
          : DateTime.parse(verifiedAt).toLocal(),
      imageUrl: json['image_url'] as String?,
      isAvailable: json['is_available'] as bool,
    );
  }

  /// For saving. A row in the database also needs to know its menu.
  Map<String, dynamic> toJson({required String menuId}) => {
    'id': id,
    'menu_id': menuId,
    'name': name,
    'description': description,
    'section': section,
    'course': course?.code,
    'serves': serves,
    'portion': portion.code,
    'price': price,
    'price_verified_at': priceVerifiedAt?.toUtc().toIso8601String(),
    'image_url': imageUrl,
    'is_available': isAvailable,
  };

  final String id;
  final String name;
  final String? description;
  final String? section; // heading inside the menu, for example "BBQ"
  final Course? course; // empty = not chosen yet
  final int serves; // people that this portion is enough for
  final Portion portion;
  final int price; // whole rupees (PKR)
  final DateTime? priceVerifiedAt; // empty = never checked
  final String? imageUrl;
  final bool isAvailable;

  /// We work this out on the phone, because it changes as days pass.
  PriceStatus priceStatusAt(DateTime now) {
    final verifiedAt = priceVerifiedAt;
    if (verifiedAt == null) return PriceStatus.unverified;
    if (verifiedAt.isBefore(_monthsBefore(now, 4))) {
      return PriceStatus.unverified;
    }
    if (verifiedAt.isBefore(_monthsBefore(now, 3))) return PriceStatus.due;
    return PriceStatus.verified;
  }

  // Dart also understands month 0 and -1, as December and November of last year
  static DateTime _monthsBefore(DateTime now, int months) =>
      DateTime(now.year, now.month - months, now.day, now.hour, now.minute);
}

/// Verified = checked in the last 3 months, due = checked 3 to 4 months ago,
/// unverified = checked more than 4 months ago, or never.
enum PriceStatus { verified, due, unverified }

/// One price status for a whole menu, or null without dishes. It is verified
/// only when every price is, and unverified only when every price is.
/// Everything in between is due.
PriceStatus? menuPriceStatus(Iterable<MenuItem> items, DateTime now) {
  final statuses = {for (final item in items) item.priceStatusAt(now)};
  if (statuses.isEmpty) return null;
  return statuses.length == 1 ? statuses.first : PriceStatus.due;
}

/// What kind of dish it is. A section is free text ("Lahori Specials"), so the
/// app cannot use it to know if something is a main dish or a drink.
enum Course {
  main('main', 'Main'),
  side('side', 'Side'),
  drink('drink', 'Drink'),
  dessert('dessert', 'Dessert');

  const Course(this.code, this.label);

  static Course? fromCode(String? code) =>
      values.where((course) => course.code == code).firstOrNull;

  final String code;
  final String label;
}

/// [code] is the value in the database, [label] is what the user sees.
enum Portion {
  half('half', 'Half'),
  full('full', 'Full'),
  perKg('per_kg', 'Per kg'),
  serves2('serves_2', 'Serves 2'),
  // Sizes for coffee and drinks. The menu shows portions in this order.
  small('small', 'Small'),
  medium('medium', 'Medium'),
  large('large', 'Large');

  const Portion(this.code, this.label);

  static Portion fromCode(String code) =>
      values.firstWhere((portion) => portion.code == code);

  final String code;
  final String label;
}
