import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Loads the data of a provider again when people come back to the app, for
/// example after using another app. Opening a closed app loads it anyway.
void reloadOnReopen(Ref ref) {
  // onRestart and not onResume, because onResume also runs after small things
  // such as closing the notification panel
  final listener = AppLifecycleListener(onRestart: ref.invalidateSelf);
  ref.onDispose(listener.dispose);
}
