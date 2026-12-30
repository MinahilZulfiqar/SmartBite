import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/restaurant.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/favourites_repository.dart';
import '../router/app_router.dart';
import '../theme/app_theme.dart';

/// The heart on restaurant cards and on the restaurant page. It is red when the
/// restaurant is a favourite. Guests are asked to log in.
class FavouriteButton extends ConsumerWidget {
  const FavouriteButton({super.key, required this.restaurant});

  final Restaurant restaurant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favourites = ref.watch(favouritesProvider).value ?? {};
    final isFavourite = favourites.contains(restaurant.id);

    Future<void> onTap() async {
      if (ref.read(userIdProvider) == null) {
        final wantsLogin = await _askToLogIn(context);
        // On top of this page, so people come back here after the login
        if (wantsLogin && context.mounted) context.push(AppRoutes.login);
        return;
      }
      // Taken before waiting, because the page may be closed afterwards
      final messenger = ScaffoldMessenger.of(context);
      try {
        await ref
            .read(favouritesProvider.notifier)
            .change(restaurant.id, isFavourite: !isFavourite);
      } catch (_) {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                isFavourite
                    ? 'Could not remove ${restaurant.name}. Check your '
                          'internet and try again.'
                    : 'Could not save ${restaurant.name}. Check your '
                          'internet and try again.',
              ),
            ),
          );
      }
    }

    return IconButton(
      // Screen readers say it too, so it has the name of the restaurant
      tooltip: isFavourite
          ? 'Remove ${restaurant.name} from favourites'
          : 'Add ${restaurant.name} to favourites',
      onPressed: onTap,
      // White circle, so the heart is easy to see on any photo
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surface,
        minimumSize: const Size.square(36),
        padding: EdgeInsets.zero,
      ),
      icon: Icon(
        isFavourite ? Icons.favorite : Icons.favorite_border,
        size: 20,
        color: isFavourite ? AppColors.danger : AppColors.textMuted,
      ),
    );
  }
}

Future<bool> _askToLogIn(BuildContext context) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Log in to save favourites'),
      content: const Text('You will come back to this page after the login.'),
      scrollable: true, // for large text on small phones
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Not now'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Log in'),
        ),
      ],
    ),
  );
  return answer ?? false;
}
