
import 'package:flutter/material.dart';
import '../theme_controller.dart';

class SettingsScreen extends StatelessWidget {
  final ThemeController themeController;

  const SettingsScreen({
    super.key,
    required this.themeController,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Appearance',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Choose how PhishGuard looks on your device.',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),

          Card(
            child: AnimatedBuilder(
              animation: themeController,
              builder: (context, child) {
                return Column(
                  children: [
                    RadioListTile<ThemeMode>(
                      value: ThemeMode.light,
                      groupValue: themeController.themeMode,
                      title: const Text('Light mode'),
                      secondary: const Icon(Icons.light_mode_outlined),
                      onChanged: (value) {
                        if (value != null) {
                          themeController.setTheme(value);
                        }
                      },
                    ),
                    const Divider(height: 1),
                    RadioListTile<ThemeMode>(
                      value: ThemeMode.dark,
                      groupValue: themeController.themeMode,
                      title: const Text('Dark mode'),
                      secondary: const Icon(Icons.dark_mode_outlined),
                      onChanged: (value) {
                        if (value != null) {
                          themeController.setTheme(value);
                        }
                      },
                    ),
                    const Divider(height: 1),
                    RadioListTile<ThemeMode>(
                      value: ThemeMode.system,
                      groupValue: themeController.themeMode,
                      title: const Text('System default'),
                      subtitle: const Text(
                        'Follow your device appearance settings',
                      ),
                      secondary: const Icon(Icons.settings_suggest_outlined),
                      onChanged: (value) {
                        if (value != null) {
                          themeController.setTheme(value);
                        }
                      },
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
