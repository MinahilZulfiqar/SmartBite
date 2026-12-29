import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

/// "Published" or "Draft". Icon and text, so the status does not depend on
/// colour alone.
class StatusLabel extends StatelessWidget {
  const StatusLabel({super.key, required this.isPublished});

  final bool isPublished;

  @override
  Widget build(BuildContext context) {
    final color = isPublished ? AppColors.success : AppColors.primary;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: isPublished ? AppColors.successLight : AppColors.primaryLight,
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.xs,
        children: [
          Icon(
            isPublished ? Icons.check : Icons.schedule,
            size: 14,
            color: color,
          ),
          // Flexible lets very large text break onto a new line
          Flexible(
            child: Text(
              isPublished ? 'Published' : 'Draft',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
