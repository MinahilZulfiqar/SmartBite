import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthChangeEvent;

import '../../data/repositories/auth_repository.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/new_password_screen.dart';
import '../../features/auth/sign_up_screen.dart';
import '../../features/chatbot/chatbot_screen.dart';
import '../../features/compare/compare_screen.dart';
import '../../features/deals/deals_screen.dart';
import '../../features/explore/explore_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/restaurant/menu_screen.dart';
import '../../features/restaurant/restaurant_screen.dart';
import '../widgets/main_shell.dart';

/// All page addresses in one place, so we never type them by hand.
class AppRoutes {
  static const home = '/home';
  static const explore = '/explore';
  static const compare = '/compare';
  static const assistant = '/assistant';
  static const profile = '/profile';
  static const deals = '/deals';
  static const login = '/login';
  static const signUp = '/sign-up';
  static const forgotPassword = '/forgot-password';
  static const newPassword = '/new-password';
  static String restaurant(String id) => '/restaurant/$id';
  static String menu(String id) => '/restaurant/$id/menu';
}

/// The router is a Riverpod provider so it can use the login state to send
/// people to the right page.
final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authRepositoryProvider);

  final router = GoRouter(
    // People who are already logged in go straight to Home.
    initialLocation: auth.userId == null ? AppRoutes.login : AppRoutes.home,
    // Runs before every page opens. Returning null means "carry on".
    redirect: (context, state) {
      const guestPages = [
        AppRoutes.login,
        AppRoutes.signUp,
        AppRoutes.forgotPassword,
      ];
      final isLoggedIn = auth.userId != null;
      final page = state.matchedLocation;
      if (isLoggedIn && guestPages.contains(page)) return AppRoutes.home;
      if (!isLoggedIn && page == AppRoutes.newPassword) return AppRoutes.login;
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.signUp,
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.newPassword,
        builder: (context, state) => const NewPasswordScreen(),
      ),
      // These three are outside the tabs, so they open full screen with a back
      // button.
      GoRoute(
        path: AppRoutes.deals,
        builder: (context, state) => const DealsScreen(),
      ),
      GoRoute(
        path: AppRoutes.restaurant(':id'),
        builder: (context, state) =>
            RestaurantScreen(restaurantId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.menu(':id'),
        builder: (context, state) =>
            MenuScreen(restaurantId: state.pathParameters['id']!),
      ),
      // Each branch is one bottom tab. "indexedStack" keeps every tab alive,
      // so a tab remembers its scroll position when you come back to it.
      // The order here must match the order of the tabs in MainShell.
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => MainShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.explore,
                builder: (context, state) => const ExploreScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.compare,
                builder: (context, state) => const CompareScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.assistant,
                builder: (context, state) => const ChatbotScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  final events = auth.events.listen(
    (event) => event == AuthChangeEvent.passwordRecovery
        // Someone opened the reset link from their email.
        ? router.go(AppRoutes.newPassword)
        // Runs the redirect above again, for example after a login.
        : router.refresh(),
    onError: (Object error) {}, // SmartBiteApp shows a message for these
  );

  ref.onDispose(() {
    events.cancel();
    router.dispose();
  });
  return router;
});
