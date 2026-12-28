import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import 'core/constants/supabase_config.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/empty_state.dart';

Future<void> main() async {
  // Needed because we do some work before the first screen shows.
  WidgetsFlutterBinding.ensureInitialized();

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

/// The root of the app. It connects the theme and the router.
class SmartBiteApp extends ConsumerWidget {
  const SmartBiteApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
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
