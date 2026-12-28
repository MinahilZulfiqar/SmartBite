import 'package:material_ui/material_ui.dart';

import '../../data/models/restaurant.dart';
import '../theme/app_theme.dart';
import 'category_icon.dart';

/// The cover photo. Without a photo, while it loads, or if it cannot load, we
/// show a light purple box with the category icon.
class RestaurantPhoto extends StatelessWidget {
  const RestaurantPhoto({super.key, required this.restaurant, this.height});

  final Restaurant restaurant;
  final double? height; // empty = fill the space it gets

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: AppColors.primaryLight,
      child: Center(
        child: Icon(
          categoryIcon(restaurant.category),
          size: 48,
          color: AppColors.primary,
        ),
      ),
    );
    final url = restaurant.coverImageUrl;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: url == null
          ? placeholder
          : Image.network(
              url,
              fit: BoxFit.cover,
              excludeFromSemantics: true, // the name is already on the card
              loadingBuilder: (context, image, progress) =>
                  progress == null ? image : placeholder,
              errorBuilder: (context, error, stackTrace) => placeholder,
            ),
    );
  }
}
