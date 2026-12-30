import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthChangeEvent;

import '../../data/repositories/auth_repository.dart';
import '../../features/admin/admin_dashboard_screen.dart';
import '../../features/admin/admin_gate.dart';
import '../../features/admin/admin_all_deals_screen.dart';
import '../../features/admin/admin_deals_screen.dart';
import '../../features/admin/admin_login_screen.dart';
import '../../features/admin/admin_menu_screen.dart';
import '../../features/admin/admin_restaurant_screen.dart';
import '../../features/admin/admin_restaurants_screen.dart';
import '../../features/admin/deal_form_screen.dart';
import '../../features/admin/draft_screen.dart';
import '../../features/admin/dish_form_screen.dart';
import '../../features/admin/restaurant_form_screen.dart';
import '../../features/admin/scan_menu_screen.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/new_password_screen.dart';
import '../../features/auth/sign_up_screen.dart';
import '../../features/budget/budget_screen.dart';
import '../../features/chatbot/chatbot_screen.dart';
import '../../features/compare/compare_screen.dart';
import '../../features/deals/deals_screen.dart';
import '../../features/explore/explore_screen.dart';
import '../../features/favourites/favourites_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/map/map_screen.dart'; // MAP PAGE
import '../../features/profile/profile_screen.dart';
import '../../features/restaurant/menu_screen.dart';
import '../../features/restaurant/restaurant_screen.dart';
import '../../offline/offline_banner.dart'; // OFFLINE
import '../widgets/main_shell.dart';

/// All page addresses in one place, so we never type them by hand.
class AppRoutes {
  static const home = '/home';
  static const explore = '/explore';
  static const compare = '/compare';
  static const assistant = '/assistant';
  static const profile = '/profile';
  static const deals = '/deals';
  static const budget = '/budget';
  static const favourites = '/favourites';
  static const map = '/map'; // MAP PAGE
  static const login = '/login';
  static const signUp = '/sign-up';
  static const forgotPassword = '/forgot-password';
  static const newPassword = '/new-password';
  static const adminLogin = '/login/admin';
  static const admin = '/admin'; // every admin page starts with this
  static const adminRestaurants = '/admin/restaurants';
  static const adminAllDeals = '/admin/deals';
  static const adminNewRestaurant = '/admin/restaurants/new';
  static String adminRestaurant(String id) => '/admin/restaurants/$id';
  static String adminEditRestaurant(String id) => '/admin/restaurants/$id/edit';
  static String adminMenu(String id) => '/admin/restaurants/$id/menu';
  static String adminNewDish(String id) => '/admin/restaurants/$id/menu/new';
  static String adminScanMenu(String id) => '/admin/restaurants/$id/menu/scan';
  static String adminDraft(String id, String draftId) =>
      '/admin/restaurants/$id/menu/drafts/$draftId';
  static String adminDish(String id, String dishId) =>
      '/admin/restaurants/$id/menu/$dishId';
  static String adminDeals(String id) => '/admin/restaurants/$id/deals';
  static String adminNewDeal(String id) => '/admin/restaurants/$id/deals/new';
  static String adminDeal(String id, String dealId) =>
      '/admin/restaurants/$id/deals/$dealId';
  static String restaurant(String id) => '/restaurant/$id';
  static String menu(String id) => '/restaurant/$id/menu';
}

/// Pages that make no sense for someone who is logged in.
const _guestPages = [
  AppRoutes.login,
  AppRoutes.signUp,
  AppRoutes.forgotPassword,
];

/// The router is a Riverpod provider so it can use the login state to send
/// people to the right page.
final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authRepositoryProvider);

  final router = GoRouter(
    // People who are already logged in go straight to Home.
    initialLocation: auth.userId == null ? AppRoutes.login : AppRoutes.home,
    // Runs before every page opens. Returning null means "carry on".
    redirect: (context, state) {
      final isLoggedIn = auth.userId != null;
      final page = state.matchedLocation;
      if (isLoggedIn && _guestPages.contains(page)) return AppRoutes.home;
      if (!isLoggedIn && page == AppRoutes.newPassword) return AppRoutes.login;
      // Here we only check the login. AdminGate checks the role.
      if (isLoggedIn && page == AppRoutes.adminLogin) return AppRoutes.admin;
      if (!isLoggedIn && page.startsWith(AppRoutes.admin)) {
        return AppRoutes.adminLogin;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
        routes: [
          // Inside login, so the phone's back button returns to the user login
          GoRoute(
            path: 'admin',
            builder: (context, state) => const AdminLoginScreen(),
          ),
        ],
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
      // These pages are outside the tabs, so they open full screen with a back
      // button.
      // OFFLINE: WithOfflineBanner only adds the banner. The tabs get theirs in
      // MainShell.
      GoRoute(
        path: AppRoutes.deals,
        builder: (context, state) =>
            const WithOfflineBanner(child: DealsScreen()),
      ),
      GoRoute(
        path: AppRoutes.budget,
        builder: (context, state) =>
            const WithOfflineBanner(child: BudgetScreen()),
      ),
      GoRoute(
        path: AppRoutes.favourites,
        builder: (context, state) =>
            const WithOfflineBanner(child: FavouritesScreen()),
      ),
      // MAP PAGE start
      GoRoute(
        path: AppRoutes.map,
        builder: (context, state) =>
            const WithOfflineBanner(child: MapScreen()),
      ),
      // MAP PAGE end
      GoRoute(
        path: AppRoutes.restaurant(':id'),
        builder: (context, state) => WithOfflineBanner(
          child: RestaurantScreen(restaurantId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: AppRoutes.menu(':id'),
        builder: (context, state) => WithOfflineBanner(
          child: MenuScreen(restaurantId: state.pathParameters['id']!),
        ),
      ),
      // Put every admin page in here, so AdminGate protects all of them.
      ShellRoute(
        builder: (context, state, child) => AdminGate(child: child),
        routes: [
          GoRoute(
            path: AppRoutes.admin,
            builder: (context, state) => const AdminDashboardScreen(),
          ),
          GoRoute(
            path: AppRoutes.adminRestaurants,
            builder: (context, state) => const AdminRestaurantsScreen(),
          ),
          GoRoute(
            path: AppRoutes.adminAllDeals,
            builder: (context, state) => const AdminAllDealsScreen(),
          ),
          // "new" must come before ":id", or it would be read as an id
          GoRoute(
            path: AppRoutes.adminNewRestaurant,
            builder: (context, state) => const RestaurantFormScreen(),
          ),
          GoRoute(
            path: AppRoutes.adminRestaurant(':id'),
            builder: (context, state) => AdminRestaurantScreen(
              restaurantId: state.pathParameters['id']!,
            ),
          ),
          GoRoute(
            path: AppRoutes.adminEditRestaurant(':id'),
            builder: (context, state) =>
                RestaurantFormScreen(restaurantId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: AppRoutes.adminDeals(':id'),
            builder: (context, state) =>
                AdminDealsScreen(restaurantId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: AppRoutes.adminNewDeal(':id'),
            builder: (context, state) =>
                DealFormScreen(restaurantId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: AppRoutes.adminDeal(':id', ':dealId'),
            builder: (context, state) => DealFormScreen(
              restaurantId: state.pathParameters['id']!,
              dealId: state.pathParameters['dealId'],
            ),
          ),
          GoRoute(
            path: AppRoutes.adminMenu(':id'),
            builder: (context, state) =>
                AdminMenuScreen(restaurantId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: AppRoutes.adminNewDish(':id'),
            builder: (context, state) =>
                DishFormScreen(restaurantId: state.pathParameters['id']!),
          ),
          // Like "new", this must come before ":dishId"
          GoRoute(
            path: AppRoutes.adminScanMenu(':id'),
            builder: (context, state) =>
                ScanMenuScreen(restaurantId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: AppRoutes.adminDraft(':id', ':draftId'),
            builder: (context, state) => DraftScreen(
              restaurantId: state.pathParameters['id']!,
              draftId: state.pathParameters['draftId']!,
            ),
          ),
          GoRoute(
            path: AppRoutes.adminDish(':id', ':dishId'),
            builder: (context, state) => DishFormScreen(
              restaurantId: state.pathParameters['id']!,
              dishId: state.pathParameters['dishId'],
            ),
          ),
        ],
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

  final events = auth.events.listen((event) {
    if (event == AuthChangeEvent.passwordRecovery) {
      // Someone opened the reset link from their email.
      router.go(AppRoutes.newPassword);
      return;
    }
    // A guest who tapped a heart has the login pages on top of the restaurant.
    // After the login we close them, so the person is back at the same place.
    while (auth.userId != null &&
        router.canPop() &&
        _guestPages.contains(router.state.matchedLocation)) {
      router.pop();
    }
    // Runs the redirect above again, for example after a login.
    router.refresh();
  }, onError: (Object error) {}); // SmartBiteApp shows a message for these

  ref.onDispose(() {
    events.cancel();
    router.dispose();
  });
  return router;
});
