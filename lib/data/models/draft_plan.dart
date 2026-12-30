import 'admin_menu.dart';
import 'menu.dart';
import 'menu_draft.dart';

/// Compares a draft with the menu that the restaurant already has, and works
/// out what will be added. It changes nothing itself.
class DraftPlan {
  DraftPlan(List<DraftDish> dishes, this.menu) {
    lines = [for (final dish in dishes) _compare(dish, dishes)];
  }

  final AdminMenu menu;

  /// One for each dish of the draft, in the same order.
  late final List<DraftLine> lines;

  Iterable<DraftLine> get chosen => lines.where((line) => line.isChosen);
  int get missing => chosen.where((line) => !line.isReady).length;
  int get newDishes => chosen.where((line) => line.onMenu == null).length;
  int get newPrices => chosen.where((line) => line.onMenu != null).length;

  /// The rows to save. Only use it when nothing is missing.
  List<({String? menuId, MenuItem item})> get rows => [
    for (final line in chosen) _row(line),
  ];

  DraftLine _compare(DraftDish dish, List<DraftDish> all) {
    final sameDish = _findDish(dish, all);
    return DraftLine(
      dish: dish,
      sameDish: sameDish,
      onMenu: sameDish?.items
          .where((item) => item.portion == dish.portion)
          .firstOrNull,
      isTwice: all.any(
        (other) =>
            other.id != dish.id &&
            other.isIncluded &&
            other.portion == dish.portion &&
            _isSame(other.name, dish.name) &&
            _isSame(other.section, dish.section),
      ),
    );
  }

  /// The dish with this name and section. A section can be written in another
  /// way on the printed menu, so a dish with only the same name also counts.
  /// But not when there are more of them, such as a "Single" burger and a
  /// "Single" coffee, because then we would have to guess.
  AdminDish? _findDish(DraftDish dish, List<DraftDish> all) {
    final sameName = [
      for (final other in menu.dishes)
        if (_isSame(other.name, dish.name)) other,
    ];
    final sameSection = sameName
        .where((other) => _isSame(other.section ?? '', dish.section))
        .firstOrNull;
    if (sameSection != null) return sameSection;
    final sections = {
      for (final other in all)
        if (_isSame(other.name, dish.name)) _clean(other.section),
    };
    return sameName.length == 1 && sections.length == 1 ? sameName.first : null;
  }

  ({String? menuId, MenuItem item}) _row(DraftLine line) {
    final dish = line.dish;
    final sameDish = line.sameDish;
    final old = line.onMenu;
    return (
      menuId: sameDish?.menuId ?? menu.menuId,
      item: MenuItem(
        id: old?.id ?? dish.id,
        // Another portion of a dish on the menu must have the same name and
        // section, or the app would show it as a second dish
        name: old?.name ?? sameDish?.name ?? dish.name,
        section: sameDish == null ? _sectionName(dish) : sameDish.section,
        description: old == null
            ? (dish.description.isEmpty
                  ? sameDish?.description
                  : dish.description)
            : old.description,
        course: old?.course ?? sameDish?.course ?? dish.course,
        serves: old?.serves ?? dish.serves,
        portion: dish.portion,
        price: dish.price!,
        // No check date, so a new price is Unverified
        imageUrl: old?.imageUrl ?? sameDish?.imageUrl,
        isAvailable: old?.isAvailable ?? true,
      ),
    );
  }

  /// Uses the spelling of a section that exists, so "bbq" joins "BBQ".
  String? _sectionName(DraftDish dish) {
    if (dish.section.isEmpty) return null;
    return menu.sections.firstWhere(
      (section) => _isSame(section, dish.section),
      orElse: () => dish.section,
    );
  }

  static String _clean(String text) => text.trim().toLowerCase();
  static bool _isSame(String a, String b) => _clean(a) == _clean(b);
}

/// One dish of the draft, and what the menu already has.
class DraftLine {
  const DraftLine({
    required this.dish,
    this.sameDish,
    this.onMenu,
    this.isTwice = false,
  });

  final DraftDish dish;
  final AdminDish? sameDish; // the dish on the menu, maybe in another portion
  final MenuItem? onMenu; // the same portion on the menu
  final bool isTwice; // another chosen dish in the draft is the same

  /// Nothing to do: the same dish with the same price is on the menu.
  bool get isDone => onMenu != null && onMenu!.price == dish.price;

  bool get isChosen => dish.isIncluded && !isDone;
  bool get needsPrice => dish.price == null;
  bool get needsCourse => dish.course == null && sameDish?.course == null;
  bool get isReady => !needsPrice && !needsCourse && !isTwice;
}
