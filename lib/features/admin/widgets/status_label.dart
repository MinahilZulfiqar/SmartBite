import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/pill.dart';

/// "Published" or "Draft".
class StatusLabel extends StatelessWidget {
  const StatusLabel({super.key, required this.isPublished});

  final bool isPublished;

  @override
  Widget build(BuildContext context) => isPublished
      ? const Pill(
          icon: Icons.check,
          label: 'Published',
          color: AppColors.success,
          background: AppColors.successLight,
        )
      : const Pill(
          icon: Icons.schedule,
          label: 'Draft',
          color: AppColors.primary,
          background: AppColors.primaryLight,
        );
}
