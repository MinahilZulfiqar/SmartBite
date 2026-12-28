import 'package:material_ui/material_ui.dart';

import '../../core/widgets/empty_state.dart';

/// Compare two or more restaurants. Built on Day 5.
class CompareScreen extends StatelessWidget {
  const CompareScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Compare restaurants')),
      body: const EmptyState(
        icon: Icons.swap_vert,
        title: 'Nothing to compare yet',
        message: 'The restaurants you choose will appear here side by side.',
      ),
    );
  }
}
