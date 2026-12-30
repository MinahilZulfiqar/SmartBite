import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formats.dart';
import '../../../data/models/restaurant.dart';
import 'directions_button.dart';

/// White card with hours, address, phone and reported availability.
class RestaurantInfo extends StatelessWidget {
  const RestaurantInfo({super.key, required this.restaurant});

  final Restaurant restaurant;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final address = restaurant.address;
    final phone = restaurant.phone;
    final location = restaurant.location;
    final updatedAt = restaurant.availabilityUpdatedAt;
    final isOpen = restaurant.isOpenAt(now);
    final runsNormally = restaurant.availability == Availability.open;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [
              // If the restaurant is closed for some time, its normal hours
              // would only confuse people
              if (runsNormally && isOpen != null)
                _InfoRow(
                  icon: Icons.schedule,
                  label: "Today's hours",
                  value: todaysHours(restaurant, now),
                  extra: openStatus(restaurant, now),
                  extraColor: isOpen ? AppColors.success : AppColors.danger,
                ),
              if (address != null)
                _InfoRow(
                  icon: Icons.map_outlined,
                  label: 'Address',
                  value: address,
                ),
              if (location != null)
                DirectionsButton(name: restaurant.name, location: location),
              if (phone != null)
                _InfoRow(
                  icon: Icons.phone_outlined,
                  label: 'Phone',
                  value: phone,
                ),
              _InfoRow(
                icon: runsNormally
                    ? Icons.storefront_outlined
                    : Icons.do_not_disturb_on_outlined,
                label: 'Reported availability',
                value: restaurant.availability.label,
                valueColor: runsNormally ? null : AppColors.danger,
                extra: updatedAt == null
                    ? null
                    : 'Last updated ${formatDateTime(updatedAt)}',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "12:00 PM – 11:30 PM", or "Closed today".
String todaysHours(Restaurant restaurant, DateTime now) {
  final hours = restaurant.openingHours.onDayOf(now);
  if (hours == null) return 'Closed today';
  if (hours.open == hours.close) return 'Open 24 hours';
  return '${formatMinutes(hours.open)} – ${formatMinutes(hours.close)}';
}

/// "Open now • closes 11:30 PM" or "Closed now • opens 12:00 PM".
String openStatus(Restaurant restaurant, DateTime now) {
  final running = restaurant.openingHours.openPeriodAt(now);
  if (running != null) {
    return running.open == running.close
        ? 'Open now'
        : 'Open now • closes ${formatMinutes(running.close)}';
  }
  final today = restaurant.openingHours.onDayOf(now);
  final opensLater = today != null && now.hour * 60 + now.minute < today.open;
  return opensLater
      ? 'Closed now • opens ${formatMinutes(today.open)}'
      : 'Closed now';
}

/// An icon, a small label, the value and sometimes one more line.
class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
    this.extra,
    this.extraColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  final String? extra;
  final Color? extraColor;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.md,
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: AppColors.primaryLight,
          child: Icon(icon, size: 20, color: AppColors.primary),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: text.bodySmall),
              Text(
                value,
                style: text.bodyMedium?.copyWith(
                  color: valueColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (extra != null)
                Text(
                  extra!,
                  style: text.bodySmall?.copyWith(
                    color: extraColor,
                    fontWeight: extraColor == null ? null : FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
