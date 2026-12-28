import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/restaurant.dart';
import '../../../data/models/restaurant_filter.dart';

/// Opens the filter sheet. Returns the new filter, or null if it was closed
/// without pressing "Show results".
Future<RestaurantFilter?> showFilterSheet(
  BuildContext context, {
  required RestaurantFilter filter,
  required List<Restaurant> restaurants,
}) => showModalBottomSheet<RestaurantFilter>(
  context: context,
  useRootNavigator: true, // also covers the bottom tabs
  useSafeArea: true,
  isScrollControlled: true, // lets the sheet be taller than half the screen
  showDragHandle: true,
  builder: (context) => _FilterSheet(filter: filter, restaurants: restaurants),
);

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.filter, required this.restaurants});

  final RestaurantFilter filter;
  final List<Restaurant> restaurants;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  // A copy, so closing the sheet without "Show results" changes nothing
  late RestaurantFilter _draft = widget.filter;

  /// Adds the value, or takes it out if it is already there.
  Set<String> _toggle(Set<String> values, String value) =>
      values.contains(value) ? values.difference({value}) : {...values, value};

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // Only choices that exist in our data, so no choice is always empty
    final cuisines = {
      for (final restaurant in widget.restaurants) ...restaurant.cuisines,
    }.toList()..sort();
    final areas = {
      for (final restaurant in widget.restaurants) restaurant.area,
    }.toList()..sort();
    final results = _draft.apply(widget.restaurants, DateTime.now()).length;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.md,
            right: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text('Filter restaurants', style: text.titleLarge),
              ),
              IconButton(
                tooltip: 'Close filters',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
        // Only this part scrolls, so the buttons always stay visible
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Group(
                  title: 'Typical dish price',
                  note:
                      "The middle price on a restaurant's menu, not the price "
                      'per person.',
                  chips: [
                    // null stands for "Any price"
                    for (final PriceRange? range in [
                      null,
                      ...PriceRange.values,
                    ])
                      ChoiceChip(
                        label: Text(range?.label ?? 'Any price'),
                        selected: _draft.priceRange == range,
                        onSelected: (_) => setState(
                          () => _draft = _draft.withPriceRange(range),
                        ),
                      ),
                  ],
                ),
                _Group(
                  title: 'Cuisine',
                  chips: [
                    for (final cuisine in cuisines)
                      FilterChip(
                        label: Text(cuisine),
                        selected: _draft.cuisines.contains(cuisine),
                        onSelected: (_) => setState(
                          () => _draft = _draft.copyWith(
                            cuisines: _toggle(_draft.cuisines, cuisine),
                          ),
                        ),
                      ),
                  ],
                ),
                _Group(
                  title: 'Area',
                  chips: [
                    for (final area in areas)
                      FilterChip(
                        label: Text(area),
                        selected: _draft.areas.contains(area),
                        onSelected: (_) => setState(
                          () => _draft = _draft.copyWith(
                            areas: _toggle(_draft.areas, area),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              spacing: AppSpacing.md,
              children: [
                Expanded(
                  child: FilledButton.tonal(
                    // Clears this sheet only. The chips on Explore stay.
                    onPressed: () => setState(
                      () => _draft = _draft
                          .copyWith(cuisines: {}, areas: {})
                          .withPriceRange(null),
                    ),
                    child: const Text('Clear all'),
                  ),
                ),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, _draft),
                    child: Text(
                      'Show results ($results)',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A title with its choices. The chips move to a new line when they do not fit.
class _Group extends StatelessWidget {
  const _Group({required this.title, required this.chips, this.note});

  final String title;
  final String? note;
  final List<Widget> chips;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: text.titleMedium),
          if (note != null) Text(note!, style: text.bodySmall),
          const SizedBox(height: AppSpacing.xs),
          Wrap(spacing: AppSpacing.sm, children: chips),
        ],
      ),
    );
  }
}
