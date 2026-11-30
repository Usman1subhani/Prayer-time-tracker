import 'package:flutter/material.dart';

import 'core/app_settings.dart';
import 'core/app_theme.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/navigation/app_shell.dart';

class AzanApp extends StatelessWidget {
  const AzanApp({required this.settings, super.key});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) => MaterialApp(
        title: 'Subhani',
        debugShowCheckedModeBanner: false,
        themeMode: settings.themeMode,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        home: settings.onboardingCompleted
            ? AppShell(settings: settings)
            : OnboardingScreen(settings: settings),
      ),
    );
  }
}
