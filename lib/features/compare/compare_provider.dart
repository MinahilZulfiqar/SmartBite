import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/restaurant.dart';
import '../../data/repositories/restaurant_repository.dart';

/// More columns would make the text too small on a phone.
const maxCompared = 2;

/// Remembers the ids of the chosen restaurants while the app is open.
class CompareNotifier extends Notifier<List<String>> {
  @override
  List<String> build() => [];

  /// Returns false when there is no free place.
  bool add(String id) {
    // Starts from what people see, so a restaurant that was unpublished in
    // the meantime does not take up a place.
    final restaurants = ref.read(publishedRestaurantsProvider).value ?? [];
    final shown = state
        .where((chosen) => restaurants.any((r) => r.id == chosen))
        .toList();
    if (shown.contains(id)) return true;
    if (shown.length >= maxCompared) return false;
    state = [...shown, id];
    return true;
  }

  void remove(String id) => state = [
    for (final other in state)
      if (other != id) other,
  ];

  void clear() => state = [];
}

final compareProvider = NotifierProvider<CompareNotifier, List<String>>(
  CompareNotifier.new,
);

/// The chosen restaurants, in the order they were chosen. They come from the
/// loaded list, so a refresh also updates them.
final comparedRestaurantsProvider = Provider<List<Restaurant>>((ref) {
  final ids = ref.watch(compareProvider);
  final restaurants = ref.watch(publishedRestaurantsProvider).value ?? [];
  return [for (final id in ids) ...restaurants.where((r) => r.id == id)];
});
