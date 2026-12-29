import 'package:flutter/foundation.dart';

import '../../data/repositories/auth_repository.dart';

/// Used by Profile and the admin menu.
Future<void> logOut(AuthRepository auth) async {
  try {
    await auth.logOut();
  } catch (error) {
    // The phone is logged out even if Supabase could not be reached, so
    // there is nothing for the person to fix.
    debugPrint('Log out: $error');
  }
}
