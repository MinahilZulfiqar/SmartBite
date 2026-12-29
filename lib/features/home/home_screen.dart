import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/pull_to_refresh.dart';
import '../../core/widgets/restaurants_loader.dart';
import '../../core/widgets/section_title.dart';
import 'widgets/assistant_banner.dart';
import 'widgets/budget_card.dart';
import 'widgets/category_tiles.dart';
import 'widgets/deals_section.dart';
import 'widgets/home_header.dart';
import 'widgets/home_search_bar.dart';
import 'widgets/popular_section.dart';

/// The first screen. Each part is its own small widget in the widgets folder.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const sidePadding = EdgeInsets.symmetric(horizontal: AppSpacing.md);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Dark time and battery icons, because the background is light
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        // SafeArea is outside the list, so nothing slides under those icons
        body: SafeArea(
          child: PullToRefresh(
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              children: [
                const Padding(padding: sidePadding, child: HomeHeader()),
                const SizedBox(height: AppSpacing.md),
                const Padding(padding: sidePadding, child: HomeSearchBar()),
                const SizedBox(height: AppSpacing.md),
                const Padding(padding: sidePadding, child: AssistantBanner()),
                const SizedBox(height: AppSpacing.md),
                const Padding(padding: sidePadding, child: BudgetCard()),
                const SizedBox(height: AppSpacing.md),
                const SectionTitle('Explore cuisines'),
                const Padding(padding: sidePadding, child: CategoryTiles()),
                const SizedBox(height: AppSpacing.md),
                // Only these two need data. The parts above always show.
                RestaurantsLoader(
                  builder: (restaurants) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DealsSection(restaurants: restaurants),
                      PopularSection(restaurants: restaurants),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
