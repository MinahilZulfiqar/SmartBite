import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formats.dart';
import '../../../core/widgets/pill.dart';
import '../../../data/models/deal.dart';
import '../../../data/models/restaurant.dart';
import '../../restaurant/widgets/price_status_badge.dart';

/// The facts of the chosen restaurants, one row for each fact. The label is
/// above the values, so the values have more space.
class CompareTable extends StatelessWidget {
  const CompareTable({super.key, required this.restaurants});

  final List<Restaurant> restaurants;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final cheapest = cheapestOf(restaurants);

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: Column(
          children: [
            _row(
              'Typical dish',
              (r) => _TypicalPrice(
                price: r.typicalPrice,
                isLowest: r.id == cheapest?.id,
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            _row('Price range', (r) => Text(priceRangeText(r))),
            const Divider(height: 1, color: AppColors.border),
            _row(
              'Price status',
              (r) => r.availableItems.isEmpty
                  ? const Text('No prices yet')
                  : PriceStatusBadge(items: r.availableItems, isShort: true),
            ),
            const Divider(height: 1, color: AppColors.border),
            _row('Active deals', (r) => _Deals(deals: r.activeDeals(now))),
            const Divider(height: 1, color: AppColors.border),
            _row('Opening status', (r) => _OpenStatus(restaurant: r, now: now)),
            const Divider(height: 1, color: AppColors.border),
            _row('Area', (r) => Text(r.area)),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, Widget Function(Restaurant) value) =>
      _CompareRow(label: label, values: restaurants.map(value).toList());
}

/// The restaurant with the lowest typical price. Null if a price is missing or
/// both are the same, because then no place is cheaper.
Restaurant? cheapestOf(List<Restaurant> restaurants) {
  if (restaurants.length < 2) return null;
  if (restaurants.any((r) => r.typicalPrice == null)) return null;
  final sorted = [...restaurants]
    ..sort((a, b) => a.typicalPrice!.compareTo(b.typicalPrice!));
  return sorted[0].typicalPrice == sorted[1].typicalPrice ? null : sorted[0];
}

/// "Rs. 130 to 2,500", or one price if all dishes cost the same.
String priceRangeText(Restaurant restaurant) {
  final lowest = restaurant.lowestPrice;
  final highest = restaurant.highestPrice;
  if (lowest == null || highest == null) return 'No prices yet';
  if (lowest == highest) return formatRupees(lowest);
  return '${formatRupees(lowest)} to '
      '${formatRupees(highest).replaceFirst('Rs. ', '')}';
}

class _CompareRow extends StatelessWidget {
  const _CompareRow({required this.label, required this.values});

  final String label;
  final List<Widget> values; // one for each restaurant

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return MergeSemantics(
      // Screen readers read the label together with its values
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.xs,
          children: [
            Text(label, style: text.bodySmall),
            DefaultTextStyle.merge(
              style: text.bodyMedium,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.md,
                children: [
                  for (final value in values)
                    Expanded(
                      child: Align(alignment: Alignment.topLeft, child: value),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypicalPrice extends StatelessWidget {
  const _TypicalPrice({required this.price, required this.isLowest});

  final int? price;
  final bool isLowest;

  @override
  Widget build(BuildContext context) {
    final price = this.price;
    if (price == null) return const Text('No prices yet');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        Text(
          formatRupees(price),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (isLowest)
          const Pill(
            icon: Icons.south,
            label: 'Lowest price',
            color: AppColors.success,
            background: AppColors.successLight,
          ),
      ],
    );
  }
}

/// At most two deals, so one restaurant does not make the row very long.
class _Deals extends StatelessWidget {
  const _Deals({required this.deals});

  final List<Deal> deals;

  static const _shown = 2;

  @override
  Widget build(BuildContext context) {
    if (deals.isEmpty) return const Text('No deals');
    final small = Theme.of(context).textTheme.bodySmall;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        for (final deal in deals.take(_shown)) ...[
          Text(deal.title),
          if (dealDetail(deal) case final detail?) Text(detail, style: small),
        ],
        if (deals.length > _shown)
          Text('+${deals.length - _shown} more', style: small),
      ],
    );
  }
}

/// "15% off • HBL card". Says who can use the deal, so it is a fair match.
String? dealDetail(Deal deal) {
  final parts = [
    if (deal.discountPercent != null) '${deal.discountPercent}% off',
    if (deal.type == DealType.bankCard) '${deal.bankName ?? 'Bank'} card',
    if (deal.type == DealType.sbSpecial) 'with code',
  ];
  return parts.isEmpty ? null : parts.join(' • ');
}

class _OpenStatus extends StatelessWidget {
  const _OpenStatus({required this.restaurant, required this.now});

  final Restaurant restaurant;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final isOpen = restaurant.isOpenAt(now);
    if (isOpen == null) return const Text('Hours not known');

    return Text(
      // "Temporarily closed" says more than "Closed now"
      restaurant.availability != Availability.open
          ? restaurant.availability.label
          : isOpen
          ? 'Open now'
          : 'Closed now',
      style: TextStyle(
        color: isOpen ? AppColors.success : AppColors.danger,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
