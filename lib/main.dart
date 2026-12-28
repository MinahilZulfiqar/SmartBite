import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

void main() {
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
