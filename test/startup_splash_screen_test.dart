import 'package:azan_app/core/app_settings.dart';
import 'package:azan_app/features/onboarding/onboarding_screen.dart';
import 'package:azan_app/features/splash/startup_splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('shows the app splash before continuing to onboarding', (
    tester,
  ) async {
    final settings = await AppSettings.load();

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.light(),
        home: StartupSplashScreen(settings: settings),
      ),
    );
    await tester.pump();

    final logo = tester.widget<Image>(
      find.byKey(const ValueKey('splash-logo')),
    );
    expect(
      (logo.image as AssetImage).assetName,
      'lib/assets/Images/Azan&Dua_logo_light.png',
    );
    expect(find.text('AZAN PLUS DUA'), findsOneWidget);
    expect(find.text('Automated Azan & Sacred Hours'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  testWidgets('uses the dark splash logo in dark mode', (tester) async {
    final settings = await AppSettings.load();

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: StartupSplashScreen(settings: settings),
      ),
    );
    await tester.pump();

    final logo = tester.widget<Image>(
      find.byKey(const ValueKey('splash-logo')),
    );
    expect(
      (logo.image as AssetImage).assetName,
      'lib/assets/Images/subhani_logo_dark.png',
    );
  });
}
