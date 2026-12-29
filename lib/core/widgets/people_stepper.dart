import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Minus and plus buttons for a number of people. With buttons, nobody can
/// type a wrong value.
class PeopleStepper extends StatelessWidget {
  const PeopleStepper({
    super.key,
    required this.label,
    required this.people,
    required this.onChanged,
    this.forWhat = '',
  });

  static const _max = 50; // the database has the same limit for dishes

  final String label;
  final int people;
  final ValueChanged<int> onChanged;

  /// Makes the button names different when a page has more than one of these,
  /// for example " for Full".
  final String forWhat;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        IconButton(
          tooltip: 'Fewer people$forWhat',
          onPressed: people > 1 ? () => onChanged(people - 1) : null,
          icon: const Icon(Icons.remove_circle_outline),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Text('$people', style: text.titleMedium),
        ),
        IconButton(
          tooltip: 'More people$forWhat',
          onPressed: people < _max ? () => onChanged(people + 1) : null,
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }
}
