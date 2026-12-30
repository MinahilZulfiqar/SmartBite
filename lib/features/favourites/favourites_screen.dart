import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/restaurant_card.dart';
import '../../core/widgets/restaurants_loader.dart';
import '../../data/repositories/favourites_repository.dart';

/// The restaurants with a red heart, the newest first. Opens from Profile.
class FavouritesScreen extends ConsumerWidget {
  const FavouritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favourites = ref.watch(favouritesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Favourites')),
      body: favourites.when(
        // Keep the list on the screen while it loads again, or if that fails
        skipLoadingOnReload: true,
        skipError: true,
        loading: () => const Center(
          child: CircularProgressIndicator(
            semanticsLabel: 'Loading favourites',
          ),
        ),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off,
          title: 'Could not load your favourites',
          message: 'Check your internet connection and try again.',
          action: OutlinedButton(
            onPressed: () => ref.invalidate(favouritesProvider),
            child: const Text('Try again'),
          ),
        ),
        data: (ids) => RestaurantsLoader(
          builder: (restaurants) {
            // A restaurant that is not published any more is not in the list
            final found = [
              for (final id in ids) ...restaurants.where((r) => r.id == id),
            ];
            if (found.isEmpty) {
              return const EmptyState(
                icon: Icons.favorite_border,
                title: 'No favourites yet',
                message: 'Tap the heart on a restaurant to save it here.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: found.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, index) =>
                  RestaurantCard(restaurant: found[index]),
            );
          },
        ),
      ),
    );
  }
}
