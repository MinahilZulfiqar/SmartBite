import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/deal.dart';

/// Shows deal cards in three groups: active, later and ended. [cards] has one
/// card for each deal, in any order.
class DealGroups extends StatelessWidget {
  const DealGroups({super.key, required this.cards});

  final Map<Deal, Widget> cards;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    List<Deal> inState(DealState state) =>
        cards.keys.where((deal) => deal.stateOn(now) == state).toList();

    final groups = {
      // The deal that ends first is on top, because it needs renewing first
      'Active now': inState(DealState.active)
        ..sort((a, b) => a.endsOn.compareTo(b.endsOn)),
      'Starts later': inState(DealState.upcoming)
        ..sort((a, b) => a.startsOn.compareTo(b.startsOn)),
      'Ended, hidden in the app': inState(DealState.ended)
        ..sort((a, b) => b.endsOn.compareTo(a.endsOn)),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        for (final MapEntry(key: title, value: deals) in groups.entries)
          if (deals.isNotEmpty) ...[
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            for (final deal in deals) cards[deal]!,
          ],
      ],
    );
  }
}
