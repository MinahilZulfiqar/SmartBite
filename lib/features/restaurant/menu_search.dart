import '../../data/models/menu.dart';
import '../../data/models/restaurant.dart';

/// The menu as it is shown on screen: section name, then dish name, then the
/// portions of that dish. So half and full karahi are one dish, not two.
typedef MenuSections = Map<String, Map<String, List<MenuItem>>>;

/// Puts the available dishes into sections. With a [query], only dishes that
/// have every word in their name, description or section are kept.
MenuSections menuSections(Restaurant restaurant, {String query = ''}) {
  final words = query.toLowerCase().split(' ').where((w) => w.isNotEmpty);
  final MenuSections sections = {};

  for (final menu in restaurant.menus) {
    for (final item in menu.items) {
      // Dishes without a section go under the name of their menu
      final section = item.section ?? menu.name;
      final text = '${item.name} ${item.description ?? ''} $section'
          .toLowerCase();
      if (!item.isAvailable || !words.every(text.contains)) continue;

      sections
          .putIfAbsent(section, () => {})
          .putIfAbsent(item.name, () => [])
          .add(item);
    }
  }

  // Half before full, in the order of the Portion list
  for (final dishes in sections.values) {
    for (final portions in dishes.values) {
      portions.sort((a, b) => a.portion.index.compareTo(b.portion.index));
    }
  }
  return sections;
}
