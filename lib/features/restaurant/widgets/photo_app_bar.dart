import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/favourite_button.dart';
import '../../../core/widgets/restaurant_photo.dart';
import '../../../data/models/restaurant.dart';

/// The photo at the top. It gets smaller while scrolling, but the back button
/// always stays, and nothing slides under the phone's time and battery icons.
class PhotoAppBar extends StatelessWidget {
  const PhotoAppBar({super.key, required this.restaurant});

  final Restaurant restaurant;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = restaurant.coverImageUrl != null;

    return SliverAppBar(
      pinned: true,
      // A placeholder does not need as much space as a real photo
      expandedHeight: hasPhoto ? 260 : 180,
      leading: Center(
        child: BackButton(
          // White circle, so the arrow is easy to see on any photo
          style: IconButton.styleFrom(backgroundColor: AppColors.surface),
        ),
      ),
      actions: [
        FavouriteButton(restaurant: restaurant),
        const SizedBox(width: AppSpacing.sm),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            RestaurantPhoto(
              category: restaurant.category,
              url: restaurant.coverImageUrl,
            ),
            // Light fade, so the dark time and battery icons stay readable
            if (hasPhoto)
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.center,
                    colors: [Colors.white70, Colors.transparent],
                  ),
                ),
              ),
          ],
        ),
      ),
      // Rounded top of the page, on top of the photo
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(AppRadius.large),
        child: Container(
          height: AppRadius.large,
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.large),
            ),
          ),
        ),
      ),
    );
  }
}
