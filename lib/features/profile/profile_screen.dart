import 'package:material_ui/material_ui.dart';

import '../../core/widgets/empty_state.dart';

/// Account, favourites and preferences. Login is added next.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: const EmptyState(
        icon: Icons.person_outline,
        title: 'You are browsing as a guest',
        message: 'Login and sign up will appear here.',
      ),
    );
  }
}
