import 'package:uuid/uuid.dart';

import 'menu.dart';

/// The dishes that the AI found on a photo of a printed menu. An admin checks
/// and corrects them. Nobody else can see a draft.
class MenuDraft {
  const MenuDraft({
    required this.id,
    required this.photoPath,
    required this.createdAt,
    required this.dishes,
  });

  factory MenuDraft.fromJson(Map<String, dynamic> json) => MenuDraft(
    id: json['id'] as String,
    photoPath: json['image_path'] as String,
    createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
    dishes: [
      for (final dish in json['draft_items'] as List)
        DraftDish.fromJson(dish as Map<String, dynamic>),
    ],
  );

  final String id;
  final String photoPath; // in the private bucket "menu-scans"
  final DateTime createdAt;
  final List<DraftDish> dishes;
}

/// Section name, then its dishes, in the order of the printed menu. The empty
/// name is for dishes without a section.
Map<String, List<DraftDish>> draftSections(List<DraftDish> dishes) {
  final sections = <String, List<DraftDish>>{};
  for (final dish in dishes) {
    sections.putIfAbsent(dish.section, () => []).add(dish);
  }
  return sections;
}

/// One dish in one portion. Unlike a MenuItem, it can have gaps, because the
/// AI must not guess what it cannot read.
class DraftDish {
  const DraftDish({
    required this.id,
    required this.name,
    this.section = '',
    this.description = '',
    this.portion = Portion.full,
    this.price,
    this.course,
    this.serves = 1,
    this.isIncluded = true,
  });

  /// The AI gives only the first five values. The others are missing until an
  /// admin changes something in the draft.
  factory DraftDish.fromJson(Map<String, dynamic> json) {
    final portion = Portion.values.firstWhere(
      (portion) => portion.code == json['portion'],
      orElse: () => Portion.full, // the menu does not say it
    );
    return DraftDish(
      id: json['id'] as String? ?? const Uuid().v4(),
      name: json['name'] as String,
      section: json['section'] as String,
      description: json['description'] as String,
      portion: portion,
      price: json['price'] as int?,
      course: Course.fromCode(json['course'] as String?),
      serves: json['serves'] as int? ?? (portion == Portion.serves2 ? 2 : 1),
      isIncluded: json['is_included'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'section': section,
    'description': description,
    'portion': portion.code,
    'price': price,
    'course': course?.code,
    'serves': serves,
    'is_included': isIncluded,
  };

  final String id;
  final String name;
  final String section;
  final String description;
  final Portion portion;
  final int? price; // empty = could not be read
  final Course?
  course; // empty = not chosen yet, a printed menu does not say it
  final int serves;
  final bool isIncluded; // false = do not add it to the menu

  /// True when nothing is missing any more.
  bool get isReady => price != null && course != null;

  DraftDish withCourse(Course course) => _copy(course: course);
  DraftDish withIncluded(bool isIncluded) => _copy(isIncluded: isIncluded);

  DraftDish _copy({Course? course, bool? isIncluded}) => DraftDish(
    id: id,
    name: name,
    section: section,
    description: description,
    portion: portion,
    price: price,
    course: course ?? this.course,
    serves: serves,
    isIncluded: isIncluded ?? this.isIncluded,
  );
}
