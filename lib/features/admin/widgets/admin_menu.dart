import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../auth/log_out.dart';

/// The menu button at the top of the dashboard. New admin pages are added
/// here when we build them.
class AdminMenu extends ConsumerWidget {
  const AdminMenu({super.key});

  Future<void> _logOut(BuildContext context, WidgetRef ref) async {
    // Get the router first, because this page may be gone after the log out
    final router = GoRouter.of(context);
    await logOut(ref.read(authRepositoryProvider));
    router.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<void>(
      icon: const Icon(Icons.menu),
      tooltip: 'Admin menu',
      itemBuilder: (_) => [
        PopupMenuItem(
          onTap: () => context.push(AppRoutes.adminRestaurants),
          child: const _Item(Icons.storefront_outlined, 'Restaurants'),
        ),
        PopupMenuItem(
          onTap: () => context.push(AppRoutes.adminAllDeals),
          child: const _Item(Icons.local_offer_outlined, 'All deals'),
        ),
        PopupMenuItem(
          onTap: () => context.go(AppRoutes.home),
          child: const _Item(Icons.home_outlined, 'Back to the app'),
        ),
        PopupMenuItem(
          onTap: () => _logOut(context, ref),
          child: const _Item(Icons.logout, 'Log out'),
        ),
      ],
    );
  }
}

class _Item extends StatelessWidget {
  const _Item(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 12,
    children: [
      // Without a colour it would be white, like the icons in the navy bar
      Icon(icon, color: AppColors.textDark),
      Text(label),
    ],
  );
}
