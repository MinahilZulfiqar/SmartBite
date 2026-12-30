import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/restaurant_photo.dart';
import '../../../data/models/restaurant.dart';

/// A pin with the restaurant's round photo in it, and its name above. Without a
/// photo it shows the category icon. The selected pin is red.
class RestaurantPin extends StatelessWidget {
  const RestaurantPin({
    super.key,
    required this.restaurant,
    required this.isSelected,
    required this.onTap,
  });

  final Restaurant restaurant;
  final bool isSelected;
  final VoidCallback onTap;

  /// The space for one pin with its name. The map needs a fixed size.
  static const size = Size(120, 100);

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? AppColors.danger : AppColors.primary;

    return Semantics(
      // Screen readers read the whole name, also when it is cut off
      label: restaurant.name,
      button: true,
      selected: isSelected,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _Name(name: restaurant.name, color: color),
            // The pin icon is 72 wide, but it is empty at the sides and at the
            // bottom. This box is only the visible part, so its bottom is
            // exactly the tip of the pin.
            SizedBox(
              width: 42,
              height: 66,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: -15,
                    child: Icon(Icons.location_pin, size: 72, color: color),
                  ),
                  Positioned(
                    left: 3,
                    top: 9,
                    width: 36,
                    height: 36,
                    child: ClipOval(
                      child: RestaurantPhoto(
                        category: restaurant.category,
                        url: restaurant.coverImageUrl,
                        iconSize: 22,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One line in a small white box, so it is easy to read on every map colour.
class _Name extends StatelessWidget {
  const _Name({required this.name, required this.color});

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Text(
        name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        // Very large text would cover the map. The card shows the name too.
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
