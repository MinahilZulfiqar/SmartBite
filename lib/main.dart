import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/home/home_screen.dart';

void main() {
  runApp(const SmartBiteApp());
}

/// The root of the app. It sets the theme and the first screen.
class SmartBiteApp extends StatelessWidget {
  const SmartBiteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartBite',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.user,
      home: const HomeScreen(),
    );
  }
}
