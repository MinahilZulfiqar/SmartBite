import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formats.dart';
import '../../../data/models/admin_restaurant.dart';
import '../../../data/models/opening_hours.dart';

/// All details of a restaurant. Empty ones say "Not added", so it is easy to
/// see what is still missing.
class DetailsCard extends StatelessWidget {
  const DetailsCard({super.key, required this.details, required this.onEdit});

  final RestaurantDetails details;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final rows = [
      ('Description', details.description),
      ('Cuisines', details.cuisines.join(', ')),
      ('Address', details.address),
      ('Phone', details.phone),
      ('Availability', details.availability.label),
      ('Opening hours', hoursSummary(details.openingHours)),
      ('Map coordinates', details.location?.toString()),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            Text('Details', style: text.titleLarge),
            for (final (label, value) in rows)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: text.bodySmall),
                  if (value == null || value.isEmpty)
                    Text(
                      'Not added',
                      style: text.bodyMedium?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    )
                  else
                    Text(value, style: text.bodyMedium),
                ],
              ),
            OutlinedButton.icon(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit details'),
            ),
          ],
        ),
      ),
    );
  }
}

const weekdays = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', //
  'Friday', 'Saturday', 'Sunday',
];

/// "Every day: 12:00 PM – 11:30 PM", or one line for each day.
/// Null when nobody has added the hours.
String? hoursSummary(OpeningHours openingHours) {
  final days = openingHours.days;
  if (days.isEmpty) return null;
  if (days.length == 7 && days.values.toSet().length == 1) {
    return 'Every day: ${_hoursText(days[1])}';
  }
  return [
    for (final (index, name) in weekdays.indexed)
      '$name: ${_hoursText(days[index + 1])}',
  ].join('\n');
}

String _hoursText(DayHours? hours) {
  if (hours == null) return 'Closed';
  if (hours.open == hours.close) return 'Open 24 hours';
  return '${formatMinutes(hours.open)} – ${formatMinutes(hours.close)}';
}
