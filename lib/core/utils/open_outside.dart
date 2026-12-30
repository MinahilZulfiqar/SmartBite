import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'internet.dart';
import 'open_link.dart';

/// Opens [link] outside the app, and shows a message when that does not work.
/// With an [offlineMessage] it checks the internet first. A phone call or a map
/// app works without internet, so those leave it empty.
Future<void> openOutside(
  BuildContext context,
  WidgetRef ref,
  Uri? link, {
  required String errorMessage,
  String? offlineMessage,
}) async {
  // Taken before waiting, because the page may be closed afterwards
  final messenger = ScaffoldMessenger.of(context);
  void showError(String message) => messenger
    ..hideCurrentSnackBar() // so many taps do not make a queue
    ..showSnackBar(SnackBar(content: Text(message)));

  final openLink = ref.read(openLinkProvider);
  if (offlineMessage != null && !await ref.read(hasInternetProvider)()) {
    return showError(offlineMessage);
  }
  final opened = link != null && await openLink(link);
  if (!opened) showError(errorMessage);
}
