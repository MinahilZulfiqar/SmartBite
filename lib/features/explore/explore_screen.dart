import 'package:material_ui/material_ui.dart';

import '../../core/widgets/empty_state.dart';

/// Search and filter restaurants. Built on Day 2.
class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Explore restaurants')),
      body: const EmptyState(
        icon: Icons.search,
        title: 'No restaurants yet',
        message: 'Search and filters will appear here.',
      ),
    );
  }
}
