import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

/// Minus and plus buttons for the number of people one portion is enough for.
/// With buttons, nobody can type a wrong value.
class ServesField extends StatelessWidget {
  const ServesField({
    super.key,
    required this.portionLabel,
    required this.serves,
    required this.onChanged,
  });

  static const _max = 50; // the database has the same limit

  final String portionLabel; // for example "Full"
  final int serves;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            'People served by $portionLabel',
            style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        IconButton(
          tooltip: 'Fewer people for $portionLabel',
          onPressed: serves > 1 ? () => onChanged(serves - 1) : null,
          icon: const Icon(Icons.remove_circle_outline),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Text('$serves', style: text.titleMedium),
        ),
        IconButton(
          tooltip: 'More people for $portionLabel',
          onPressed: serves < _max ? () => onChanged(serves + 1) : null,
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }
}
