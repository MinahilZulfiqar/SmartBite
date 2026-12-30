import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formats.dart';
import '../../../core/widgets/restaurant_card.dart';
import '../../../data/models/chat_search.dart';
import '../../../data/models/restaurant.dart';
import '../../../data/models/restaurant_filter.dart';
import '../../budget/widgets/budget_plan_card.dart';
import '../../explore/explore_provider.dart';
import 'dish_list_card.dart';

/// The real meals or restaurants under an answer. These are the same cards as
/// on the budget page and in Explore, and a tap opens the restaurant.
class ChatResults extends ConsumerWidget {
  const ChatResults({super.key, required this.result});

  final ChatResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final filters = result.filters;
    // The places on the cards, for the button to Explore
    final shown = [
      ...result.places,
      for (final match in result.dishes) match.restaurant,
    ];
    final filter = RestaurantFilter(
      query: filters.search,
      categories: {?filters.category},
    );
    Widget placeCard(Restaurant place) => RestaurantCard(
      restaurant: place,
      showNextOpening: true,
      matchingDishes: filters.search.isEmpty
          ? const []
          : filter.matchingDishes(place),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        // The app says this itself, because the AI sometimes forgets it
        if (result.isOtherArea)
          Text(
            'Nothing found in ${filters.area}. Showing other areas.',
            style: text.titleMedium,
          ),
        // What the app understood, so people notice when a number is wrong
        if (result.meals.firstOrNull?.request case final request?) ...[
          Text(
            'For ${peopleText(request.people)} within '
            '${formatRupees(request.budget)}',
            style: text.titleMedium,
          ),
          if (filters.people == 0)
            Text(
              'More people? Tell me how many, such as "for 4 people".',
              style: text.bodySmall,
            ),
        ],
        for (final match in result.dishes)
          DishListCard(match: match, now: DateTime.now()),
        if (result.dishes.isNotEmpty)
          Text(
            'For a whole meal, tell me how many people, such as "for 4 '
            'people".',
            style: text.bodySmall,
          ),
        for (final meal in result.meals)
          BudgetPlanCard(plan: meal, now: DateTime.now()),
        if (result.lowestPlan case final lowest?) ...[
          Text(
            'Lowest budget for ${peopleText(lowest.request.people)}: '
            '${formatRupees(lowest.total)}',
            style: text.titleMedium,
          ),
          placeCard(lowest.restaurant),
        ],
        for (final place in result.places) placeCard(place),
        if (shown.isNotEmpty && result.totalFound > shown.length)
          OutlinedButton(
            onPressed: () {
              ref
                  .read(exploreFilterProvider.notifier)
                  .use(
                    filter.copyWith(
                      // The area in the message may be only "DHA", but Explore
                      // needs the full name
                      areas: filters.area.isEmpty || result.isOtherArea
                          ? {}
                          : {for (final place in shown) place.area},
                    ),
                  );
              // DISH SEARCH: the next line
              ref.read(showDishesProvider.notifier).show(false);
              context.go(AppRoutes.explore);
            },
            child: Text('See all ${result.totalFound} in Explore'),
          ),
      ],
    );
  }
}
