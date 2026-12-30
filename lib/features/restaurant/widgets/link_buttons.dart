import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/open_outside.dart';
import '../../../data/models/restaurant.dart';

/// "Order Online" and "Book a Table". Both open outside the app. A restaurant
/// with only a phone number gets "Call to Book" instead.
class LinkButtons extends ConsumerWidget {
  const LinkButtons({super.key, required this.restaurant});

  final Restaurant restaurant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = restaurant.orderLink;
    final booking = restaurant.bookingLink;
    final phone = restaurant.phone;

    Future<void> open(
      String link,
      String errorMessage, {
      String? offlineMessage,
    }) => openOutside(
      context,
      ref,
      Uri.tryParse(link),
      errorMessage: errorMessage,
      offlineMessage: offlineMessage,
    );

    final buttons = [
      if (order != null)
        _LinkButton(
          icon: Icons.shopping_bag_outlined,
          label: 'Order Online',
          onPressed: () => open(
            order.url,
            'Could not open the order page. Please try again.',
            offlineMessage:
                "You're offline. Connect to the internet to order online.",
          ),
        ),
      if (booking != null)
        _LinkButton(
          icon: Icons.event_seat_outlined,
          label: 'Book a Table',
          onPressed: () => open(
            booking.url,
            'Could not open the booking page. Please try again.',
            offlineMessage:
                "You're offline. Connect to the internet to book a table.",
          ),
        ),
      if (order == null && booking == null && phone != null)
        _LinkButton(
          icon: Icons.phone_outlined,
          label: 'Call to Book',
          // The dialler does not need the spaces in the number
          onPressed: () => open(
            'tel:${phone.replaceAll(' ', '')}',
            'Could not open the dialler. Please call $phone.',
          ),
        ),
    ];
    if (buttons.isEmpty) return const SizedBox.shrink();

    // With very large text, two buttons do not fit next to each other
    final isLargeText = MediaQuery.textScalerOf(context).scale(16) > 22;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: isLargeText
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: buttons,
            )
          : Row(
              spacing: AppSpacing.sm,
              children: [for (final button in buttons) Expanded(child: button)],
            ),
    );
  }
}

/// Light purple, so "View full menu" stays the main button of the page.
class _LinkButton extends StatelessWidget {
  const _LinkButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primaryLight,
        foregroundColor: AppColors.primary,
        // Less empty space at the sides, so the text fits on small phones
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      ),
      icon: Icon(icon, size: 20),
      label: Text(label, textAlign: TextAlign.center),
    );
  }
}
