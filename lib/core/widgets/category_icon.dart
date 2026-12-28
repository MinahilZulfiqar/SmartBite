import 'package:material_ui/material_ui.dart';

import '../../data/models/restaurant.dart';

/// One icon per category, so it is the same on every screen.
IconData categoryIcon(Category category) => switch (category) {
  Category.desi => Icons.rice_bowl_outlined,
  Category.fastFood => Icons.lunch_dining_outlined,
  Category.continental => Icons.dinner_dining_outlined,
  Category.coffeeShop => Icons.coffee_outlined,
};
