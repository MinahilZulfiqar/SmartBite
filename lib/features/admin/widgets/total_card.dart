import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

/// One big number on the dashboard, such as "Published 4".
class TotalCard extends StatelessWidget {
  const TotalCard({
    super.key,
    required this.icon,
    required this.color,
    required this.background,
    required this.label,
    required this.total,
    required this.note,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final String label;
  final int total;
  final String note;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    // Screen readers read the card as one sentence
    return MergeSemantics(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            spacing: AppSpacing.md,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(AppRadius.small),
                ),
                child: Icon(icon, color: color),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: text.bodyMedium),
                    Text('$total', style: text.headlineMedium),
                    Text(note, style: text.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
