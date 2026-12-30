import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/restaurant.dart';
import 'google_reviews_button.dart';

/// Name, cuisines, area and the link to Google reviews.
class RestaurantTitle extends StatelessWidget {
  const RestaurantTitle({super.key, required this.restaurant});

  final Restaurant restaurant;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        Text(restaurant.name, style: text.headlineMedium),
        if (restaurant.cuisines.isNotEmpty)
          Text(
            restaurant.cuisines.join(' • '),
            style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
          ),
        Row(
          children: [
            const Icon(
              Icons.location_on_outlined,
              size: 18,
              color: AppColors.primary,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(child: Text(restaurant.area, style: text.bodyMedium)),
          ],
        ),
        GoogleReviewsButton(restaurant: restaurant),
      ],
    );
  }
}
