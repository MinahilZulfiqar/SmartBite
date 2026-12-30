import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/supabase_config.dart';

/// Checks if there is internet. We need it before opening a link: without
/// internet the browser still opens, so we would not notice the problem.
///
/// It looks up the address of our own Supabase server, which fails at once
/// when the phone is offline. It is a provider, so tests can use a fake one.
final hasInternetProvider = Provider<Future<bool> Function()>(
  (ref) => () async {
    if (kIsWeb) return true; // Chrome does not allow this check
    try {
      await InternetAddress.lookup(Uri.parse(SupabaseConfig.url).host)
          .timeout(const Duration(seconds: 3));
      return true;
    } on TimeoutException {
      return true; // slow internet: let the browser try
    } on SocketException {
      return false;
    }
  },
);
