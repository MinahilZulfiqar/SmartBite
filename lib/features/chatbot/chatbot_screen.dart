import 'package:material_ui/material_ui.dart';

import '../../core/widgets/empty_state.dart';

/// The AI Assistant tab. Built on Day 6.
class ChatbotScreen extends StatelessWidget {
  const ChatbotScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SmartBite AI')),
      body: const EmptyState(
        icon: Icons.auto_awesome_outlined,
        title: 'The assistant is coming soon',
        message: 'You will be able to ask for food by taste, budget or area.',
      ),
    );
  }
}
