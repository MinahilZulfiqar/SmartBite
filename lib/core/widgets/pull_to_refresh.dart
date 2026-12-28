import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/repositories/restaurant_repository.dart';

/// Pull down to load the restaurants again. [child] must be a list that
/// scrolls, with AlwaysScrollableScrollPhysics so short lists can be pulled.
class PullToRefresh extends ConsumerWidget {
  const PullToRefresh({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      // Keeps the loading circle below the phone's time and battery icons
      edgeOffset: MediaQuery.paddingOf(context).top,
      onRefresh: () => _refresh(context, ref),
      child: child,
    );
  }

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    try {
      ref.invalidate(publishedRestaurantsProvider); // forget the old answer
      await ref.read(publishedRestaurantsProvider.future); // load a new one
    } catch (_) {
      // With an old list we keep showing it, so tell the user it is not new.
      // Without one, the screen already shows the error.
      if (context.mounted && ref.read(publishedRestaurantsProvider).hasValue) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not refresh. Showing the last loaded list.'),
          ),
        );
      }
    }
  }
}
