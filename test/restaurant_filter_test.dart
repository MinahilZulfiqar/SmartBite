import 'package:flutter_test/flutter_test.dart';
import 'package:smartbite/data/models/deal.dart';
import 'package:smartbite/data/models/menu.dart';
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
  String status = 'open',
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
  'opening_hours': {
    // Saturday until 1 am, closed on Sunday
    'mon': {'open': '12:00', 'close': '23:30'},
    'sat': {'open': '12:00', 'close': '01:00'},
  },
  'availability_status': status,
  'availability_updated_at': '2026-12-28T11:55:00+00:00',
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
            'course': null,
            'serves': 2,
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

  test('Search looks in sections and descriptions of dishes on sale', () {
    MenuItem dish(
      String name, {
      String? section,
      String? about,
      bool isAvailable = true,
    }) => MenuItem(
      id: name,
      name: name,
      section: section,
      description: about,
      portion: Portion.full,
      price: 799,
      isAvailable: isAvailable,
    );
    final shack = Restaurant(
      id: 'shack',
      name: 'Grub Shack',
      category: Category.fastFood,
      area: 'Gulberg',
      menus: [
        Menu(
          id: 'm',
          name: 'Main menu',
          items: [
            dish('Lil Smokey', section: 'Smash burger'),
            dish('Grub Box 1', about: 'Wrap, fried onion and a drink'),
            dish('Pizza', isAvailable: false),
          ],
        ),
      ],
    );
    bool finds(String query) =>
        RestaurantFilter(query: query).apply([shack], now).isNotEmpty;

    for (final query in ['burger', 'Burgers', 'wraps', 'smash  gulberg']) {
      expect(finds(query), true, reason: query);
    }
    expect(finds('pizza'), false); // people cannot order it now
    expect(finds('sushi'), false);
    expect(finds('fries'), false); // not the same as fried
    expect(finds('s'), true); // still typing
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
    // Middle prices are 1250 and 1850, the cheapest dishes 90 and 550
    expect(find(const RestaurantFilter(priceRange: PriceRange.over1000)), [
      'Lahori Dera',
      'The Olive Plate',
    ]);
    expect(
      find(const RestaurantFilter(priceRange: PriceRange.under500)),
      isEmpty,
    );
  });

  test('Every price belongs to exactly one range', () {
    for (final price in [1, 499, 500, 1000, 1001, 5000]) {
      final matches = PriceRange.values.where((r) => r.contains(price));
      expect(matches.length, 1, reason: '$price');
    }
    expect(PriceRange.from500To1000.contains(500), isTrue);
    expect(PriceRange.from500To1000.contains(1000), isTrue);
  });

  test('Open now follows the hours, also after midnight', () {
    bool? openAt(int day, int hour, [int minute = 0]) =>
        dera.isOpenAt(DateTime(2027, 1, day, hour, minute));
    // 4 January 2027 is a Monday, so 9 is a Saturday and 10 a Sunday
    expect(openAt(4, 11, 59), isFalse);
    expect(openAt(4, 12), isTrue);
    expect(openAt(4, 23, 30), isFalse);
    expect(openAt(9, 23, 59), isTrue);
    expect(openAt(10, 0, 59), isTrue); // still open from Saturday
    expect(openAt(10, 1), isFalse);
    expect(openAt(10, 14), isFalse); // closed on Sunday
    expect(openAt(9, 0, 30), isFalse); // Friday has no hours
  });

  test('A temporarily closed or unknown place is not open', () {
    final closed = restaurant(
      name: 'Closed',
      category: 'desi',
      area: 'Gulberg',
      cuisines: [],
      dishes: {},
      status: 'temporarily_closed',
    );
    const unknown = Restaurant(
      id: 'u',
      name: 'Unknown',
      category: Category.desi,
      area: 'Gulberg',
    );
    final monday = DateTime(2027, 1, 4, 13);
    expect(closed.isOpenAt(monday), isFalse);
    expect(unknown.isOpenAt(monday), isNull);
    final open = const RestaurantFilter(onlyOpen: true)
        .apply([dera, closed, unknown], monday);
    expect(open.map((r) => r.name), ['Lahori Dera']);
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
    final changed = filter.copyWith(query: 'steak');
    expect(changed.areas, {'Gulberg'});
    expect(changed.onlyWithDeals, isTrue);
  });
}
