import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Title above a part of a screen, with an optional link such as "View all".
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.linkText, this.onLinkTap});

  final String title;
  final String? linkText;
  final VoidCallback? onLinkTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: ConstrainedBox(
        // Same height with and without a link
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
            if (linkText != null)
              TextButton(onPressed: onLinkTap, child: Text(linkText!)),
          ],
        ),
      ),
    );
  }
}
