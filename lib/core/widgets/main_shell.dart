import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../offline/offline_banner.dart'; // OFFLINE
import '../theme/app_theme.dart';

/// The frame around the five main screens: the open screen plus bottom tabs.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.shell});

  /// Given by go_router. It knows which tab is open and can switch tabs.
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // OFFLINE: without the banner this is "body: shell"
      body: WithOfflineBanner(child: shell),
      bottomNavigationBar: DecoratedBox(
        // Thin line above the tabs, like the mockups
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: (index) => shell.goBranch(
            index,
            // Tapping the open tab again goes back to its first page.
            initialLocation: index == shell.currentIndex,
          ),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              label: 'Home',
            ),
            NavigationDestination(icon: Icon(Icons.search), label: 'Explore'),
            NavigationDestination(
              icon: Icon(Icons.swap_vert),
              label: 'Compare',
            ),
            NavigationDestination(
              icon: Icon(Icons.auto_awesome_outlined),
              label: 'AI Assistant',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
