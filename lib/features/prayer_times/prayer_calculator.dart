import 'dart:math' as math;

import 'package:adhan/adhan.dart';
import 'package:timezone/data/latest_all.dart' as timezone_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone_finder/timezone_finder.dart' as timezone_finder;

class PrayerTimeEntry {
  const PrayerTimeEntry(this.name, this.time);

  final String name;
  final DateTime time;
}

class PrayerSchedule {
  const PrayerSchedule({
    required this.date,
    required this.location,
    required this.sunrise,
    required this.prayers,
    required this.calculatedPrayers,
  });

  final DateTime date;
  final tz.Location location;
  final DateTime sunrise;
  final List<PrayerTimeEntry> prayers;
  final List<PrayerTimeEntry> calculatedPrayers;

  PrayerTimeEntry? nextPrayerAfter(DateTime time) {
    for (final prayer in prayers) {
      if (prayer.time.isAfter(time)) return prayer;
    }
    return null;
  }

  PrayerTimeEntry? currentPrayerAt(DateTime time) {
    for (var index = prayers.length - 1; index >= 0; index--) {
      if (!time.isBefore(prayers[index].time)) return prayers[index];
    }
    return null;
  }
}

class PrayerCalculator {
  static bool _timeZonesInitialized = false;
  static final _locations = <(double, double), tz.Location>{};

  static const methods = <String, String>{
    'muslim_world_league': 'Muslim World League',
    'egyptian': 'Egyptian General Authority',
    'karachi': 'University of Islamic Sciences, Karachi',
    'umm_al_qura': 'Umm al-Qura, Makkah',
    'dubai': 'Dubai',
    'qatar': 'Qatar',
    'kuwait': 'Kuwait',
    'moonsighting_committee': 'Moonsighting Committee',
    'singapore': 'Singapore',
    'turkey': 'Turkey',
    'north_america': 'North America (ISNA)',
  };

  static PrayerSchedule calculate({
    required double latitude,
    required double longitude,
    required DateTime date,
    required String method,
    required bool hanafiAsr,
    required Map<String, int> adjustments,
  }) {
    final location = _locationFor(latitude, longitude);
    final coordinates = Coordinates(latitude, longitude, validate: true);
    final parameters = _calculationMethod(method).getParameters()
      ..madhab = hanafiAsr ? Madhab.hanafi : Madhab.shafi
      ..adjustments.fajr = adjustments['Fajr'] ?? 0
      ..adjustments.dhuhr = adjustments['Dhuhr'] ?? 0
      ..adjustments.asr = adjustments['Asr'] ?? 0
      ..adjustments.maghrib = adjustments['Maghrib'] ?? 0
      ..adjustments.isha = adjustments['Isha'] ?? 0;

    final times = PrayerTimes.utc(
      coordinates,
      DateComponents.from(date),
      parameters,
    );

    final prayers = [
      PrayerTimeEntry('Fajr', tz.TZDateTime.from(times.fajr, location)),
      PrayerTimeEntry('Dhuhr', tz.TZDateTime.from(times.dhuhr, location)),
      PrayerTimeEntry('Asr', tz.TZDateTime.from(times.asr, location)),
      PrayerTimeEntry('Maghrib', tz.TZDateTime.from(times.maghrib, location)),
      PrayerTimeEntry('Isha', tz.TZDateTime.from(times.isha, location)),
    ];

    return PrayerSchedule(
      date: tz.TZDateTime(location, date.year, date.month, date.day),
      location: location,
      sunrise: tz.TZDateTime.from(times.sunrise, location),
      prayers: prayers,
      calculatedPrayers: prayers,
    );
  }

  static DateTime timeAtLocation({
    required DateTime time,
    required double latitude,
    required double longitude,
  }) {
    return tz.TZDateTime.from(time, _locationFor(latitude, longitude));
  }

  static List<PrayerSchedule> calculateRange({
    required double latitude,
    required double longitude,
    required DateTime startDate,
    required int days,
    required String method,
    required bool hanafiAsr,
    required Map<String, int> adjustments,
    required bool jamaatMode,
    required Map<String, String> jamaatTimes,
  }) {
    return List<PrayerSchedule>.generate(days, (index) {
      var schedule = calculate(
        latitude: latitude,
        longitude: longitude,
        date: DateTime.utc(startDate.year, startDate.month, startDate.day + index),
        method: method,
        hanafiAsr: hanafiAsr,
        adjustments: adjustments,
      );
      if (jamaatMode) {
        schedule = applyJamaatTimes(
          schedule: schedule,
          jamaatTimes: jamaatTimes,
        );
      }
      return schedule;
    });
  }

  static PrayerSchedule applyJamaatTimes({
    required PrayerSchedule schedule,
    required Map<String, String> jamaatTimes,
  }) {
    final prayers = schedule.prayers.map((prayer) {
      final value = jamaatTimes[prayer.name];
      if (value == null || value.isEmpty) return prayer;
      final parts = value.split(':');
      if (parts.length != 2) return prayer;
      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);
      if (hour == null ||
          minute == null ||
          hour < 0 ||
          hour > 23 ||
          minute < 0 ||
          minute > 59) {
        return prayer;
      }
      final date = schedule.date;
      return PrayerTimeEntry(
        prayer.name,
        tz.TZDateTime(
          schedule.location,
          date.year,
          date.month,
          date.day,
          hour,
          minute,
        ),
      );
    }).toList();

    return PrayerSchedule(
      date: schedule.date,
      location: schedule.location,
      sunrise: schedule.sunrise,
      prayers: prayers,
      calculatedPrayers: schedule.calculatedPrayers,
    );
  }

  static tz.Location _locationFor(double latitude, double longitude) {
    if (!_timeZonesInitialized) {
      timezone_data.initializeTimeZones();
      _timeZonesInitialized = true;
    }

    return _locations.putIfAbsent((latitude, longitude), () {
      final location = timezone_finder.findLocation(longitude, latitude);
      if (location == null) {
        throw StateError(
          'Could not determine the time zone for coordinates '
          '($latitude, $longitude).',
        );
      }
      return location;
    });
  }

  static CalculationMethod _calculationMethod(String method) {
    switch (method) {
      case 'muslim_world_league':
        return CalculationMethod.muslim_world_league;
      case 'egyptian':
        return CalculationMethod.egyptian;
      case 'umm_al_qura':
        return CalculationMethod.umm_al_qura;
      case 'dubai':
        return CalculationMethod.dubai;
      case 'qatar':
        return CalculationMethod.qatar;
      case 'kuwait':
        return CalculationMethod.kuwait;
      case 'moonsighting_committee':
        return CalculationMethod.moon_sighting_committee;
      case 'singapore':
        return CalculationMethod.singapore;
      case 'turkey':
        return CalculationMethod.turkey;
      case 'north_america':
        return CalculationMethod.north_america;
      case 'karachi':
      default:
        return CalculationMethod.karachi;
    }
  }
}

double qiblaBearing(double latitude, double longitude) {
  const kaabaLatitude = 21.4225;
  const kaabaLongitude = 39.8262;
  final userLat = latitude * (math.pi / 180);
  final kaabaLat = kaabaLatitude * (math.pi / 180);
  final deltaLon = (kaabaLongitude - longitude) * (math.pi / 180);
  final y = math.sin(deltaLon);
  final x =
      math.cos(userLat) * math.tan(kaabaLat) -
      math.sin(userLat) * math.cos(deltaLon);
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
}
