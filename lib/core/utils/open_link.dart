import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens a website, or the dialler for a "tel:" link, outside the app. Gives
/// false when it did not work, so the screen can show a message.
///
/// It is a provider, so tests can use a fake one that opens nothing.
final openLinkProvider = Provider<Future<bool> Function(Uri link)>(
  (ref) => (link) async {
    try {
      return await launchUrl(link, mode: LaunchMode.externalApplication);
    } catch (error) {
      debugPrint('Could not open the link: $error');
      return false;
    }
  },
);
