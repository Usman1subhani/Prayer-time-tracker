import 'package:azan_app/core/app_settings.dart';
import 'package:azan_app/features/home/home_screen.dart';
import 'package:azan_app/features/prayer_times/prayer_calculator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('Hijri date advances at the saved location Maghrib', (
    tester,
  ) async {
    final settings = await AppSettings.load();
    const latitude = 21.4225;
    const longitude = 39.8262;
    await settings.setLocation(
      name: 'Makkah',
      latitude: latitude,
      longitude: longitude,
    );
    final schedule = PrayerCalculator.calculate(
      latitude: latitude,
      longitude: longitude,
      date: DateTime.utc(2026, 12, 11),
      method: settings.calculationMethod,
      hanafiAsr: settings.hanafiAsr,
      adjustments: settings.adjustments,
    );
    final maghrib = schedule.calculatedPrayers
        .firstWhere((prayer) => prayer.name == 'Maghrib')
        .time;
    final beforeMaghrib = DateTime.fromMillisecondsSinceEpoch(
      maghrib.millisecondsSinceEpoch - 1000,
    );
    final afterMaghrib = DateTime.fromMillisecondsSinceEpoch(
      maghrib.millisecondsSinceEpoch + 1000,
    );
    final expectedBefore = HijriCalendar.fromDate(
      DateTime(maghrib.year, maghrib.month, maghrib.day),
    ).toFormat('dd MMMM yyyy');
    final expectedAfter = HijriCalendar.fromDate(
      DateTime(maghrib.year, maghrib.month, maghrib.day + 1),
    ).toFormat('dd MMMM yyyy');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeScreen(
            settings: settings,
            now: beforeMaghrib,
            onChangeLocation: () {},
            onShowPrayerTimes: () {},
            onOpenSettings: () {},
          ),
        ),
      ),
    );

    expect(find.text(expectedBefore), findsOneWidget);
    expect(find.text('Begins at local Maghrib'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeScreen(
            settings: settings,
            now: afterMaghrib,
            onChangeLocation: () {},
            onShowPrayerTimes: () {},
            onOpenSettings: () {},
          ),
        ),
      ),
    );

    expect(find.text(expectedAfter), findsOneWidget);
  });
}
