import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show
        AuthChangeEvent,
        AuthException,
        AuthRetryableFetchException,
        Supabase,
        SupabaseClient,
        UserAttributes;

import '../models/profile.dart';

/// The only place that talks to Supabase about accounts.
class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient _client;

  /// Links in Supabase emails open the app at this address. It must match
  /// AndroidManifest.xml and the Redirect URLs in the Supabase dashboard.
  /// On the web we leave it empty, so Supabase uses its own Site URL.
  static const _appLink = kIsWeb
      ? null
      : 'com.smartbitelahore.smartbite://auth';

  /// Tells us when someone logs in, logs out or opens a password reset link.
  Stream<AuthChangeEvent> get events =>
      _client.auth.onAuthStateChange.map((state) => state.event);

  /// Both are null for a guest. A guest is simply someone not logged in.
  String? get userId => _client.auth.currentSession?.user.id;
  String? get email => _client.auth.currentSession?.user.email;

  Future<void> logIn({required String email, required String password}) =>
      _client.auth.signInWithPassword(email: email, password: password);

  /// Returns true if the person must confirm their email before logging in.
  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      // Our database trigger copies this name into the profiles table.
      data: {'full_name': fullName},
      emailRedirectTo: _appLink,
    );
    return response.session == null;
  }

  Future<void> sendPasswordReset(String email) =>
      _client.auth.resetPasswordForEmail(email, redirectTo: _appLink);

  Future<void> changePassword(String newPassword) =>
      _client.auth.updateUser(UserAttributes(password: newPassword));

  Future<void> logOut() => _client.auth.signOut();

  Future<Profile> getProfile(String userId) async {
    final row = await _client
        .from('profiles')
        .select('full_name, role')
        .eq('id', userId)
        .single()
        .timeout(const Duration(seconds: 15));
    return Profile.fromJson(row);
  }
}

final authRepositoryProvider = Provider(
  (ref) => AuthRepository(Supabase.instance.client),
);

final authEventsProvider = StreamProvider<AuthChangeEvent>(
  (ref) => ref.watch(authRepositoryProvider).events,
  retry: (retryCount, error) => null,
);

/// The id of the logged-in user, or null for a guest.
final userIdProvider = Provider<String?>((ref) {
  // Watching the events makes this update after every login and logout.
  ref.watch(authEventsProvider);
  return ref.watch(authRepositoryProvider).userId;
});

/// The profile of the logged-in user, or null for a guest.
final profileProvider = FutureProvider<Profile?>((ref) async {
  final userId = ref.watch(userIdProvider);
  if (userId == null) return null;
  return ref.watch(authRepositoryProvider).getProfile(userId);
}, retry: (retryCount, error) => null);

/// Turns a Supabase error into a message people can understand.
String authErrorMessage(Object error) {
  if (error is AuthRetryableFetchException || error is! AuthException) {
    return 'Could not connect. You need internet for this. Check your '
        'connection and try again.';
  }
  return switch (error.code) {
    // We do not say which one is wrong, so nobody can test who has an account.
    'invalid_credentials' => 'The email or password is not correct.',
    'email_not_confirmed' =>
      'Please confirm your email first. Check your inbox for the link.',
    'user_already_exists' ||
    'email_exists' => 'This email already has an account. Please log in.',
    'weak_password' => 'Please choose a stronger password.',
    'same_password' => 'Please choose a password you have not used before.',
    'email_address_invalid' => 'Please enter a real email address.',
    'email_address_not_authorized' =>
      'Our email service cannot send to this address yet.',
    'over_email_send_rate_limit' ||
    'over_request_rate_limit' => 'Too many tries. Please wait and try again.',
    _ => 'Something went wrong. Please try again.',
  };
}
