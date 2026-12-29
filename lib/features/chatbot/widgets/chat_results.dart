import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/restaurant_card.dart';
import '../../../data/models/chat_search.dart';
import '../../../data/models/restaurant.dart';
import '../../../data/models/restaurant_filter.dart';
import '../../budget/widgets/budget_plan_card.dart';
import '../../explore/explore_provider.dart';

/// The real meals or restaurants under an answer. These are the same cards as
/// on the budget page and in Explore, and a tap opens the restaurant.
class ChatResults extends ConsumerWidget {
  const ChatResults({super.key, required this.result});

  final ChatResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filters = result.filters;
    final filter = RestaurantFilter(
      query: filters.search,
      categories: {?filters.category},
    );
    Widget placeCard(Restaurant place) => RestaurantCard(
      restaurant: place,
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
            style: Theme.of(context).textTheme.titleMedium,
          ),
        for (final meal in result.meals)
          BudgetPlanCard(plan: meal, now: DateTime.now()),
        if (result.lowestPlan case final lowest?) placeCard(lowest.restaurant),
        for (final place in result.places) placeCard(place),
        if (result.places.isNotEmpty &&
            result.totalFound > result.places.length)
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
                          : {for (final place in result.places) place.area},
                    ),
                  );
              context.go(AppRoutes.explore);
            },
            child: Text('See all ${result.totalFound} in Explore'),
          ),
      ],
    );
  }
}
