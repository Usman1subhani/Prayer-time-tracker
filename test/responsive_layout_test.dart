import 'package:azan_app/core/app_settings.dart';
import 'package:azan_app/core/app_theme.dart';
import 'package:azan_app/features/home/home_screen.dart';
import 'package:azan_app/features/prayer_times/prayer_times_screen.dart';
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

  testWidgets('home layout fits narrow screens with larger text', (
    tester,
  ) async {
    final settings = await AppSettings.load();
    await settings.setLocation(
      name: 'New York',
      latitude: 40.7128,
      longitude: -74.006,
    );

    for (final width in [320.0, 360.0]) {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: Scaffold(
            body: HomeScreen(
              settings: settings,
              now: DateTime(2026, 6, 1, 12),
              onChangeLocation: () {},
              onShowPrayerTimes: () {},
              onOpenSettings: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('Time remaining'), findsOneWidget);
    }

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('prayer times fit narrow screens with larger text', (
    tester,
  ) async {
    final settings = await AppSettings.load();
    await settings.setLocation(
      name: 'New York',
      latitude: 40.7128,
      longitude: -74.006,
    );

    for (final width in [320.0, 360.0]) {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: Scaffold(
            body: PrayerTimesScreen(
              settings: settings,
              now: DateTime(2026, 6, 1, 12),
              onOpenSettings: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('Prayer Times'), findsOneWidget);
    }

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });
}
