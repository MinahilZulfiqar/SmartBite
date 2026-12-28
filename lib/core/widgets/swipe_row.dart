import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Cards side by side that you swipe left and right. The row is as tall as its
/// tallest card, so large text makes it taller instead of being cut off.
class SwipeRow extends StatelessWidget {
  const SwipeRow({super.key, required this.cardWidth, required this.cards});

  final double cardWidth;
  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md,
          children: [
            for (final card in cards) SizedBox(width: cardWidth, child: card),
          ],
        ),
      ),
    );
  }
}
