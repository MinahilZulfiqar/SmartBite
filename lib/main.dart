import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthException, AuthRetryableFetchException, Supabase;

import 'core/constants/supabase_config.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/empty_state.dart';
import 'data/repositories/auth_repository.dart';
import 'offline/saved_favourites.dart'; // OFFLINE

Future<void> main() async {
  // Needed because we do some work before the first screen shows.
  WidgetsFlutterBinding.ensureInitialized();

  // No grey strip behind the time and battery icons
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
  );

  if (!SupabaseConfig.isReady) {
    runApp(const ConfigMissingApp());
    return;
  }

  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );

  // ProviderScope stores the state of all Riverpod providers.
  runApp(const ProviderScope(child: SmartBiteApp()));
}

/// Lets us show a message from outside a screen.
final _messengerKey = GlobalKey<ScaffoldMessengerState>();

/// The root of the app. It connects the theme and the router.
class SmartBiteApp extends ConsumerWidget {
  const SmartBiteApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // An email link can be too old or already used. Being offline can also give
    // an error here, but that needs no message because Supabase tries again.
    ref.listen(authEventsProvider, (previous, next) {
      final error = next.error;
      if (error is AuthException && error is! AuthRetryableFetchException) {
        _messengerKey.currentState?.showSnackBar(
          const SnackBar(
            content: Text(
              'That did not work. Please log in, or ask for a new email link.',
            ),
          ),
        );
      }
    });

    // OFFLINE start: after a logout, no favourites stay on the phone
    ref.listen(userIdProvider, (previous, userId) {
      if (userId == null) ref.read(savedFavouritesProvider).clear();
    });
    // OFFLINE end

    return MaterialApp.router(
      scaffoldMessengerKey: _messengerKey,
      title: 'SmartBite',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.user,
      routerConfig: ref.watch(routerProvider),
    );
  }
}

/// A help message for us, shown when the Supabase values are missing.
class ConfigMissingApp extends StatelessWidget {
  const ConfigMissingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.user,
      home: const Scaffold(
        body: EmptyState(
          icon: Icons.settings_outlined,
          title: 'Supabase is not set up',
          message:
              'Add the project URL and publishable key to the .env file, then '
              'run: flutter run --dart-define-from-file=.env',
        ),
      ),
    );
  }
}
