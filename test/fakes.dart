import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartbite/core/utils/open_link.dart';
import 'package:smartbite/data/models/profile.dart';
import 'package:smartbite/data/models/restaurant.dart';
import 'package:smartbite/data/repositories/auth_repository.dart';
import 'package:smartbite/data/repositories/restaurant_repository.dart';
import 'package:smartbite/main.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthChangeEvent;

// These stand in for Supabase, so tests need no internet or keys.

class FakeRestaurantRepository implements RestaurantRepository {
  FakeRestaurantRepository(this.load);

  Future<List<Restaurant>> Function() load;

  @override
  Future<List<Restaurant>> getPublishedRestaurants() => load();
}

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({bool loggedIn = false}) : userId = loggedIn ? '1' : null;

  final controller = StreamController<AuthChangeEvent>.broadcast();

  /// If set, the next actions fail with this error.
  Object? error;

  /// What the screens asked for, in order.
  final calls = <String>[];

  @override
  String? userId;

  @override
  String? get email => userId == null ? null : 'ayesha@example.com';

  @override
  Stream<AuthChangeEvent> get events => controller.stream;

  void _record(String call) {
    calls.add(call);
    if (error != null) throw error!;
  }

  void openResetLink() {
    userId = '1';
    controller.add(AuthChangeEvent.passwordRecovery);
  }

  @override
  Future<void> logIn({required String email, required String password}) async {
    _record('logIn $email $password');
    userId = '1';
    controller.add(AuthChangeEvent.signedIn);
  }

  @override
  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _record('signUp $fullName $email $password');
    return true;
  }

  @override
  Future<void> sendPasswordReset(String email) async => _record('reset $email');

  @override
  Future<void> changePassword(String newPassword) async =>
      _record('change $newPassword');

  @override
  Future<void> logOut() async {
    userId = null;
    controller.add(AuthChangeEvent.signedOut);
    _record('logOut');
  }

  @override
  Future<Profile> getProfile(String userId) async =>
      const Profile(fullName: 'Ayesha Khan');
}

/// The whole app with fake data. By default: logged in, no restaurants.
Widget testApp({
  FakeRestaurantRepository? restaurants,
  FakeAuthRepository? auth,
  Future<bool> Function(Uri link)? openLink,
}) => ProviderScope(
  overrides: [
    restaurantRepositoryProvider.overrideWithValue(
      restaurants ?? FakeRestaurantRepository(() async => []),
    ),
    authRepositoryProvider.overrideWithValue(
      auth ?? FakeAuthRepository(loggedIn: true),
    ),
    // Tests never open a real browser or dialler
    openLinkProvider.overrideWithValue(openLink ?? (_) async => true),
  ],
  child: const SmartBiteApp(),
);
