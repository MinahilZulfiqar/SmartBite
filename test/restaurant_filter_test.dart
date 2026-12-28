import 'package:flutter_test/flutter_test.dart';
import 'package:smartbite/data/models/deal.dart';
import 'package:smartbite/data/models/restaurant.dart';
import 'package:smartbite/data/models/restaurant_filter.dart';

/// Same shape as the answer from Supabase, so this also tests fromJson.
Restaurant restaurant({
  required String name,
  required String category,
  required String area,
  required List<String> cuisines,
  required Map<String, int> dishes,
  String? dealEndsOn,
}) => Restaurant.fromJson({
  'id': name,
  'name': name,
  'description': null,
  'category': category,
  'cuisines': cuisines,
  'area': area,
  'address': null,
  'phone': null,
  'cover_image_url': null,
  'is_sample': true,
  'menus': [
    {
      'id': 'm',
      'name': 'Main menu',
      'menu_items': [
        for (final dish in dishes.entries)
          {
            'id': dish.key,
            'name': dish.key,
            'description': null,
            'section': null,
            'portion': 'serves_2',
            'price': dish.value,
            'price_verified_at': '2026-12-26T16:55:07.734619+00:00',
            'image_url': null,
            'is_available': true,
          },
      ],
    },
  ],
  'deals': [
    if (dealEndsOn != null)
      {
        'id': 'd',
        'title': 'Deal',
        'description': null,
        'discount_percent': null,
        'deal_type': 'bank_card',
        'bank_name': 'Sample Bank',
        'promo_code': null,
        'starts_on': '2026-12-01',
        'ends_on': dealEndsOn,
      },
  ],
  'restaurant_links': [
    {'link_type': 'order', 'label': 'Website', 'url': 'https://example.com'},
  ],
});

void main() {
  final now = DateTime(2026, 12, 29, 20); // 8 pm
  final dera = restaurant(
    name: 'Lahori Dera',
    category: 'desi',
    area: 'Fort Road',
    cuisines: ['Mughlai', 'BBQ'],
    dishes: {'Roghni Naan': 90, 'Chicken Karahi': 1250, 'Mutton Karahi': 2300},
    dealEndsOn: '2026-12-29', // last day is today
  );
  final olive = restaurant(
    name: 'The Olive Plate',
    category: 'continental',
    area: 'Gulberg',
    cuisines: ['Italian'],
    dishes: {'Garlic Bread': 550, 'Lasagne': 1850, 'Steak': 3290},
    dealEndsOn: '2026-12-28', // ended yesterday
  );

  List<String> find(RestaurantFilter filter) =>
      filter.apply([dera, olive], now).map((r) => r.name).toList();

  test('No filter shows everything', () {
    expect(find(const RestaurantFilter()), ['Lahori Dera', 'The Olive Plate']);
  });

  test('Search looks in names, dishes, areas, cuisines and categories', () {
    for (final query in ['dera', ' KARAHI ', 'fort road', 'bbq', 'desi']) {
      expect(find(RestaurantFilter(query: query)), [
        'Lahori Dera',
      ], reason: query);
    }
    expect(find(const RestaurantFilter(query: 'karahi fort')), ['Lahori Dera']);
    expect(find(const RestaurantFilter(query: 'karahi gulberg')), isEmpty);
  });

  test('Filters by category, area and cuisine', () {
    expect(find(const RestaurantFilter(categories: {Category.continental})), [
      'The Olive Plate',
    ]);
    expect(find(const RestaurantFilter(areas: {'Fort Road'})), ['Lahori Dera']);
    expect(find(const RestaurantFilter(cuisines: {'Italian', 'Thai'})), [
      'The Olive Plate',
    ]);
  });

  test('Price uses the middle dish price, not the cheapest', () {
    expect(find(const RestaurantFilter(maxPrice: 1250)), ['Lahori Dera']);
    expect(find(const RestaurantFilter(maxPrice: 1249)), isEmpty);
  });

  test('Only active deals count, and the last day is included', () {
    expect(find(const RestaurantFilter(onlyWithDeals: true)), ['Lahori Dera']);
  });

  test('Reads the deal type and bank', () {
    expect(dera.deals.single.type, DealType.bankCard);
    expect(dera.deals.single.bankName, 'Sample Bank');
  });

  test('New search text keeps the other filters', () {
    const filter = RestaurantFilter(areas: {'Gulberg'}, onlyWithDeals: true);
    final changed = filter.withQuery('steak');
    expect(changed.areas, {'Gulberg'});
    expect(changed.onlyWithDeals, isTrue);
  });
}
