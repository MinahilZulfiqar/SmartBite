import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formats.dart';
import '../../core/widgets/choice_field.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/people_stepper.dart';
import '../../core/widgets/pull_to_refresh.dart';
import '../../core/widgets/restaurants_loader.dart';
import '../../data/models/budget_plan.dart';
import '../../data/models/restaurant.dart';
import '../../data/repositories/restaurant_repository.dart';
import 'widgets/budget_plan_card.dart';

/// Asks for a budget and the number of people, and shows a meal that fits at
/// each restaurant. The rules are in budget_plan.dart.
class BudgetScreen extends ConsumerStatefulWidget {
  const BudgetScreen({super.key});

  @override
  ConsumerState<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends ConsumerState<BudgetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _resultsKey = GlobalKey();
  final _budget = TextEditingController();
  int _people = 2;
  Category? _category; // null = all
  String? _area; // null = any

  // The results show after "Show meals". Then the other choices change them
  // right away, but typing a new budget hides them until the next tap.
  bool _showResults = false;

  @override
  void dispose() {
    _budget.dispose();
    super.dispose();
  }

  String? _checkBudget(String? value) {
    final budget = parsePrice(value ?? '');
    return budget == null || budget == 0
        ? 'Please enter a whole number, for example 3000'
        : null;
  }

  void _search() {
    if (_formKey.currentState!.validate()) _openResults();
  }

  void _openResults() {
    FocusScope.of(context).unfocus(); // hides the keyboard
    setState(() => _showResults = true);
    // The results are under the form, so scroll to them once they are built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_resultsKey.currentContext case final results?) {
        Scrollable.ensureVisible(
          results,
          duration: const Duration(milliseconds: 300),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final restaurants = ref.watch(publishedRestaurantsProvider).value ?? [];

    return Scaffold(
      appBar: AppBar(title: const Text('Budget suggestions')),
      body: PullToRefresh(
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (restaurants.isEmpty)
              // Shows loading, an error or "No restaurants yet" by itself
              SliverToBoxAdapter(
                child: RestaurantsLoader(
                  builder: (_) => const SizedBox.shrink(),
                ),
              )
            else ...[
              SliverPadding(
                padding: const EdgeInsets.all(AppSpacing.md),
                sliver: SliverToBoxAdapter(child: _buildForm(restaurants)),
              ),
              if (_showResults)
                SliverPadding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  sliver: _buildResults(restaurants),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildForm(List<Restaurant> restaurants) {
    final areas = {
      for (final restaurant in restaurants) restaurant.area,
    }.toList()..sort();

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          FieldLabel(
            label: 'Total budget (Rs.)',
            child: TextFormField(
              controller: _budget,
              validator: _checkBudget,
              // The error goes away as soon as the number is right
              autovalidateMode: AutovalidateMode.onUserInteractionIfError,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [LengthLimitingTextInputFormatter(9)],
              onFieldSubmitted: (_) => _search(),
              onTapOutside: (_) => FocusScope.of(context).unfocus(),
              onChanged: (_) {
                if (_showResults) setState(() => _showResults = false);
              },
              decoration: const InputDecoration(
                hintText: 'For example 3000',
                helperText: 'For everyone together',
              ),
            ),
          ),
          PeopleStepper(
            label: 'Number of people',
            people: _people,
            onChanged: (people) => setState(() => _people = people),
          ),
          ChoiceField<Category?>(
            label: 'Category (optional)',
            choices: {
              null: 'All',
              for (final category in Category.values) category: category.label,
            },
            selected: _category,
            onSelected: (category) => setState(() => _category = category),
          ),
          FieldLabel(
            label: 'Area (optional)',
            child: DropdownButtonFormField<String?>(
              // A new key starts the menu again when the areas change
              key: ValueKey(areas.join()),
              initialValue: areas.contains(_area) ? _area : null,
              isExpanded: true,
              items: [
                for (final area in [null, ...areas])
                  DropdownMenuItem(
                    value: area,
                    child: Text(area ?? 'Any area'),
                  ),
              ],
              onChanged: (area) => setState(() => _area = area),
            ),
          ),
          FilledButton(onPressed: _search, child: const Text('Show meals')),
        ],
      ),
    );
  }

  Widget _buildResults(List<Restaurant> restaurants) {
    final now = DateTime.now();
    final request = BudgetRequest(
      budget: parsePrice(_budget.text)!, // checked before
      people: _people,
      category: _category,
      area: _area,
    );
    final result = suggestMeals(restaurants, request, now);
    final plans = result.plans;

    if (plans.isEmpty) {
      return SliverToBoxAdapter(
        child: KeyedSubtree(
          key: _resultsKey,
          child: _buildNothingFits(request, result.lowestPlan),
        ),
      );
    }
    // Builds only the cards near the screen, like Explore
    return SliverList.separated(
      itemCount: plans.length + 1, // the first row is the title
      separatorBuilder: (context, index) =>
          const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) => index == 0
          ? _ResultsTitle(key: _resultsKey, request: request)
          : BudgetPlanCard(plan: plans[index - 1], now: now),
    );
  }

  Widget _buildNothingFits(BudgetRequest request, BudgetPlan? lowest) {
    final group = peopleText(request.people);

    if (lowest == null) {
      final hasChoices = _category != null || _area != null;
      return EmptyState(
        icon: Icons.storefront_outlined,
        title: 'No restaurant found',
        message: hasChoices
            ? 'Nothing matches this category and area.'
            : 'There is no meal to suggest right now. Please try again later.',
        action: hasChoices
            ? OutlinedButton(
                onPressed: () => setState(() => _category = _area = null),
                child: const Text('Search everywhere'),
              )
            : null,
      );
    }
    final price = formatRupees(lowest.total);
    final isClosed = lowest.restaurant.isClosedForNowAt(DateTime.now());
    return EmptyState(
      icon: Icons.account_balance_wallet_outlined,
      title: 'Nothing fits this budget',
      message:
          'The lowest budget that works for $group is $price, at '
          '${lowest.restaurant.name}'
          '${isClosed ? ', which is closed now' : ''}.',
      action: FilledButton(
        onPressed: () {
          _budget.text = '${lowest.total}';
          // No check here: the form may be scrolled away, and this is a number
          _openResults();
        },
        child: Text('Use $price'),
      ),
    );
  }
}

class _ResultsTitle extends StatelessWidget {
  const _ResultsTitle({super.key, required this.request});

  final BudgetRequest request;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        Text(
          'Meals for ${peopleText(request.people)} within '
          '${formatRupees(request.budget)}',
          style: text.titleLarge,
        ),
        Text(
          'One meal at each restaurant, open places first. When possible, we '
          'use up to about 80% of your budget, to leave money for tax and '
          'delivery. Deals are not counted.',
          style: text.bodySmall,
        ),
      ],
    );
  }
}
