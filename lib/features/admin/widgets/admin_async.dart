import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../data/repositories/admin_repository.dart';

/// Shows a loading circle, an error with "Try again", or the data.
class AdminAsync<T> extends StatelessWidget {
  const AdminAsync({
    super.key,
    required this.value,
    required this.errorTitle,
    required this.onRetry,
    required this.builder,
  });

  final AsyncValue<T> value;
  final String errorTitle;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) => value.when(
    // Old data stays visible while refreshing, and if it fails
    skipLoadingOnRefresh: value.hasValue,
    skipError: true,
    loading: () => const Padding(
      padding: EdgeInsets.all(AppSpacing.xl),
      child: Center(
        child: CircularProgressIndicator(semanticsLabel: 'Loading'),
      ),
    ),
    error: (error, stackTrace) => EmptyState(
      icon: Icons.cloud_off,
      title: errorTitle,
      message:
          'The admin area needs internet. Check your connection and try again.',
      action: OutlinedButton(
        onPressed: onRetry,
        child: const Text('Try again'),
      ),
    ),
    data: builder,
  );
}

/// Pull down to load the admin list again. [child] must be a list with
/// AlwaysScrollableScrollPhysics, so short lists can be pulled too.
class AdminRefresh extends ConsumerWidget {
  const AdminRefresh({super.key, required this.child});

  final Widget child;

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    try {
      ref.invalidate(adminRestaurantsProvider); // forget the old answer
      await ref.read(adminRestaurantsProvider.future); // load a new one
    } catch (_) {
      // The old data stays on screen, so say that it is not new.
      if (context.mounted && ref.read(adminRestaurantsProvider).hasValue) {
        showMessage(
          context,
          'Could not refresh. Showing the last loaded data.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      RefreshIndicator(onRefresh: () => _refresh(context, ref), child: child);
}

/// A short message at the bottom of the screen.
void showMessage(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar() // so many messages do not make a queue
      ..showSnackBar(SnackBar(content: Text(message)));
