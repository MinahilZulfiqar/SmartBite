import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/open_outside.dart';
import '../../../data/models/restaurant.dart';

/// A small button that searches the restaurant on Google Maps, where people can
/// read reviews. We have no reviews of our own, and we never copy Google's.
class GoogleReviewsButton extends ConsumerWidget {
  const GoogleReviewsButton({super.key, required this.restaurant});

  final Restaurant restaurant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Google does not know our made-up restaurants
    if (restaurant.isSample) return const SizedBox.shrink();

    return TextButton.icon(
      onPressed: () => openOutside(
        context,
        ref,
        Uri.https('www.google.com', '/maps/search/', {
          'api': '1',
          'query': '${restaurant.name} ${restaurant.area} Lahore',
        }),
        errorMessage: 'Could not open Google Maps. Please try again.',
        offlineMessage:
            "You're offline. Connect to the internet to see reviews.",
      ),
      style: TextButton.styleFrom(
        // Starts at the same line as the text above it
        padding: const EdgeInsets.only(right: AppSpacing.sm),
        minimumSize: Size.zero,
        textStyle: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(fontWeight: FontWeight.w600),
      ),
      icon: const Icon(Icons.open_in_new, size: 16),
      label: const Text('See reviews on Google'),
    );
  }
}
