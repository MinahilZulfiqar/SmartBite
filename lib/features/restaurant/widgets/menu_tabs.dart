import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

/// "All" and one tab for each menu section, in a row that scrolls sideways.
class MenuTabs extends StatelessWidget {
  const MenuTabs({
    super.key,
    required this.sections,
    required this.openSection,
    required this.onOpen,
  });

  final List<String> sections;
  final String? openSection; // null means "All"
  final ValueChanged<String?> onOpen;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      // Not see-through, because the dishes scroll under it
      color: AppColors.background,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          spacing: AppSpacing.sm,
          children: [
            for (final section in [null, ...sections])
              ChoiceChip(
                label: Text(section ?? 'All'),
                selected: section == openSection,
                onSelected: (_) => onOpen(section),
              ),
          ],
        ),
      ),
    );
  }
}
