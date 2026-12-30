import 'menu.dart';

/// The dishes that the AI found on a photo of a printed menu. It is saved for
/// an admin to check. Nobody sees it in the app.
class MenuDraft {
  const MenuDraft({required this.id, required this.dishes});

  factory MenuDraft.fromJson(Map<String, dynamic> json) => MenuDraft(
    id: json['id'] as String,
    dishes: [
      for (final dish in json['dishes'] as List)
        DraftDish.fromJson(dish as Map<String, dynamic>),
    ],
  );

  final String id;
  final List<DraftDish> dishes;

  /// Section name, then its dishes, in the order of the printed menu. The
  /// empty name is for dishes without a section.
  Map<String, List<DraftDish>> get sections {
    final sections = <String, List<DraftDish>>{};
    for (final dish in dishes) {
      sections.putIfAbsent(dish.section, () => []).add(dish);
    }
    return sections;
  }
}

/// One dish in one portion. Unlike a MenuItem, it can have gaps, because the
/// AI must not guess what it cannot read.
class DraftDish {
  const DraftDish({
    required this.name,
    this.section = '',
    this.description = '',
    this.portion,
    this.price,
  });

  factory DraftDish.fromJson(Map<String, dynamic> json) => DraftDish(
    name: json['name'] as String,
    section: json['section'] as String,
    description: json['description'] as String,
    portion: Portion.values
        .where((portion) => portion.code == json['portion'])
        .firstOrNull,
    price: json['price'] as int?,
  );

  final String name;
  final String section;
  final String description;
  final Portion? portion; // empty = the menu does not say it
  final int? price; // empty = could not be read
}
