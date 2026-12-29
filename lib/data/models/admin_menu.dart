import 'menu.dart';
import 'restaurant.dart';

/// All dishes of one restaurant for the admin, also the ones that are not
/// available.
class AdminMenu {
  const AdminMenu({
    required this.restaurantName,
    required this.category,
    this.menuIds = const [],
    this.dishes = const [],
  });

  factory AdminMenu.fromJson(Map<String, dynamic> json) {
    final menus = [
      for (final menu in json['menus'] as List)
        Menu.fromJson(menu as Map<String, dynamic>),
    ];
    // Portions with the same menu, section and name are one dish
    final dishes = <(String, String?, String), List<MenuItem>>{};
    for (final menu in menus) {
      for (final item in menu.items) {
        dishes
            .putIfAbsent((menu.id, item.section, item.name), () => [])
            .add(item);
      }
    }
    return AdminMenu(
      restaurantName: json['name'] as String,
      category: Category.fromCode(json['category'] as String),
      menuIds: [for (final menu in menus) menu.id],
      dishes: [
        for (final MapEntry(:key, :value) in dishes.entries)
          AdminDish(
            menuId: key.$1,
            items: value
              ..sort((a, b) => a.portion.index.compareTo(b.portion.index)),
          ),
      ],
    );
  }

  final String restaurantName;
  final Category category;

  /// Empty when the restaurant has no menu yet.
  final List<String> menuIds;
  final List<AdminDish> dishes;

  /// New dishes go into the first menu.
  String? get menuId => menuIds.firstOrNull;

  /// Every price, one for each portion.
  List<MenuItem> get items => [for (final dish in dishes) ...dish.items];

  /// The oldest check, because the menu is only as fresh as its oldest price.
  /// Null when a price was never checked, or changed after the check.
  DateTime? get checkedAt {
    final dates = [for (final item in items) ?item.priceVerifiedAt]..sort();
    return dates.length < items.length ? null : dates.firstOrNull;
  }

  /// The sections in the order of the menu.
  List<String> get sections =>
      {for (final dish in dishes) ?dish.section}.toList();
}

/// One dish with all its portions. In the database each portion is a row.
class AdminDish {
  const AdminDish({required this.menuId, required this.items});

  final String menuId;
  final List<MenuItem> items; // never empty, half before full

  String get id => items.first.id;
  String get name => items.first.name;
  String? get section => items.first.section;
  Course? get course => [for (final item in items) ?item.course].firstOrNull;
  String? get description =>
      [for (final item in items) ?item.description].firstOrNull;
  String? get imageUrl =>
      [for (final item in items) ?item.imageUrl].firstOrNull;
  bool get isAvailable => items.any((item) => item.isAvailable);
}
