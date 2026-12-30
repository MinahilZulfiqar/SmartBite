import 'package:material_ui/material_ui.dart';

import '../../data/models/restaurant.dart' show Category;
import '../theme/app_theme.dart';
import 'category_icon.dart';
import 'saved_photo.dart';

/// The cover photo. Without a photo, while it loads, or if it cannot load, we
/// show a light purple box with the category icon.
class RestaurantPhoto extends StatelessWidget {
  const RestaurantPhoto({
    super.key,
    required this.category,
    required this.url,
    this.height,
    this.iconSize = 48,
  });

  final Category category;
  final String? url; // null = no photo yet
  final double? height; // empty = fill the space it gets
  final double iconSize; // the category icon, when there is no photo

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: AppColors.primaryLight,
      child: Center(
        child: Icon(
          categoryIcon(category),
          size: iconSize,
          color: AppColors.primary,
        ),
      ),
    );
    final url = this.url;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: url == null
          ? placeholder
          // No label, because the name is already on the card
          : SavedPhoto(url: url, fit: BoxFit.cover, placeholder: placeholder),
    );
  }
}
