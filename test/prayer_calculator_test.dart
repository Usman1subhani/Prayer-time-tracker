import 'package:azan_app/features/prayer_times/prayer_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('calculates five daily prayers', () {
    final schedule = PrayerCalculator.calculate(
      latitude: 33.6844,
      longitude: 73.0479,
      date: DateTime(2026, 1, 15),
      method: 'karachi',
      hanafiAsr: true,
      adjustments: {'Fajr': 0, 'Dhuhr': 0, 'Asr': 0, 'Maghrib': 0, 'Isha': 0},
    );

    expect(schedule.prayers, hasLength(5));
    expect(schedule.prayers.map((prayer) => prayer.name), [
      'Fajr',
      'Dhuhr',
      'Asr',
      'Maghrib',
      'Isha',
    ]);
    expect(schedule.location.name, 'Asia/Karachi');
    expect(schedule.sunrise.isAfter(schedule.prayers.first.time), isTrue);
    expect(schedule.sunrise.isBefore(schedule.prayers[1].time), isTrue);
  });

  test('applies daylight-saving rules for the selected location', () {
    final summer = PrayerCalculator.timeAtLocation(
      time: DateTime.utc(2026, 7, 1, 12),
      latitude: 40.7128,
      longitude: -74.0060,
    );
    final winter = PrayerCalculator.timeAtLocation(
      time: DateTime.utc(2026, 1, 1, 12),
      latitude: 40.7128,
      longitude: -74.0060,
    );

    expect(summer.timeZoneOffset, const Duration(hours: -4));
    expect(winter.timeZoneOffset, const Duration(hours: -5));
  });

  test('calculates prayer schedules across the requested date range', () {
    final schedules = PrayerCalculator.calculateRange(
      latitude: 33.6844,
      longitude: 73.0479,
      startDate: DateTime(2026, 1, 15),
      days: 3,
      method: 'karachi',
      hanafiAsr: true,
      adjustments: const {},
      jamaatMode: false,
      jamaatTimes: const {},
    );

    expect(schedules, hasLength(3));
    expect(
      schedules.map(
        (schedule) => DateTime.utc(
          schedule.date.year,
          schedule.date.month,
          schedule.date.day,
        ),
      ),
      [
        DateTime.utc(2026, 1, 15),
        DateTime.utc(2026, 1, 16),
        DateTime.utc(2026, 1, 17),
      ],
    );
    expect(schedules.every((schedule) => schedule.prayers.length == 5), isTrue);
  });

  test('uses the timezone at the prayer location in Indonesia', () {
    final jakartaTime = PrayerCalculator.timeAtLocation(
      time: DateTime.utc(2026, 1, 15),
      latitude: -6.2088,
      longitude: 106.8456,
    );
    final bali = PrayerCalculator.calculate(
      latitude: -8.65,
      longitude: 115.2167,
      date: DateTime.utc(2026, 1, 15),
      method: 'singapore',
      hanafiAsr: false,
      adjustments: const {},
    );

    expect(jakartaTime.hour, 7);
    expect(jakartaTime.timeZoneOffset, const Duration(hours: 7));
    expect(bali.location.name, 'Asia/Makassar');
    expect(
      bali.prayers.every(
        (prayer) => prayer.time.timeZoneOffset == const Duration(hours: 8),
      ),
      isTrue,
    );
  });

  test('qibla bearing is within compass range', () {
    final bearing = qiblaBearing(33.6844, 73.0479);
    expect(bearing, greaterThanOrEqualTo(0));
    expect(bearing, lessThan(360));
  });

  test('fixed Jamaat times overlay calculated prayer times', () {
    final calculated = PrayerCalculator.calculate(
      latitude: 33.6844,
      longitude: 73.0479,
      date: DateTime(2026, 1, 15),
      method: 'karachi',
      hanafiAsr: true,
      adjustments: {'Fajr': 0, 'Dhuhr': 0, 'Asr': 0, 'Maghrib': 0, 'Isha': 0},
    );
    final schedule = PrayerCalculator.applyJamaatTimes(
      schedule: calculated,
      jamaatTimes: {
        'Fajr': '05:20',
        'Dhuhr': '13:15',
        'Asr': '16:30',
        'Maghrib': '17:45',
        'Isha': '19:30',
      },
    );

    expect(schedule.prayers.first.time.hour, 5);
    expect(schedule.prayers.first.time.minute, 20);
    expect(schedule.prayers[1].time.hour, 13);
    expect(schedule.prayers[1].time.minute, 15);
    expect(schedule.calculatedPrayers, calculated.prayers);
  });
}
