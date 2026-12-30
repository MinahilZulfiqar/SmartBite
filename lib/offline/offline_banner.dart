import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formats.dart';
import '../data/repositories/restaurant_repository.dart';
import 'saved_restaurants.dart';

/// Puts a small banner under a page when the last load failed, with the age of
/// the data that people see. It goes away after a successful load.
class WithOfflineBanner extends ConsumerWidget {
  const WithOfflineBanner({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restaurants = ref.watch(publishedRestaurantsProvider);
    final time = ref.watch(dataTimeProvider);
    // Without any data, the page itself already shows an error
    final isOld = restaurants.hasError && restaurants.hasValue && time != null;
    // No banner above the keyboard, because there is little space left
    final isTyping = MediaQuery.viewInsetsOf(context).bottom > 0;
    final showBanner = isOld && !isTyping;

    return Column(
      children: [
        Expanded(
          // The banner already keeps free the space at the bottom of the phone
          child: MediaQuery.removePadding(
            context: context,
            removeBottom: showBanner,
            child: child,
          ),
        ),
        if (showBanner) _Banner(time: time),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.time});

  final DateTime time;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.warningLight,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              const Icon(Icons.cloud_off, size: 18, color: AppColors.warning),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  "You're offline. Prices last updated "
                  '${daysAgo(time, DateTime.now())}.',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.warning,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
