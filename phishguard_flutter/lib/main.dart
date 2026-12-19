
import 'package:flutter/material.dart';

import 'client.dart';
import 'screens/home_screen.dart';
import 'screens/sign_in_screen.dart';
import 'theme_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await initializeClient();

  final themeController = ThemeController();
  await themeController.loadTheme();

  runApp(PhishGuardApp(themeController: themeController));
}

class PhishGuardApp extends StatelessWidget {
  final ThemeController themeController;

  const PhishGuardApp({
    super.key,
    required this.themeController,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: themeController,
      builder: (context, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'PhishGuard',

          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.light,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF087E72),
              brightness: Brightness.light,
            ),
            scaffoldBackgroundColor: const Color(0xFFF7F9F8),
          ),

          darkTheme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF14B8A6),
              brightness: Brightness.dark,
            ),
            scaffoldBackgroundColor: const Color(0xFF121A21),
          ),

          themeMode: themeController.themeMode,

          home: SignInScreen(
            child: HomeScreen(
              themeController: themeController,
            ),
          ),
        );
      },
    );
  }
}
