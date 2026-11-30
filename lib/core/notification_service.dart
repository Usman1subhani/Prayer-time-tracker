import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../features/prayer_times/prayer_calculator.dart';

class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  static const MethodChannel _audioChannel = MethodChannel(
    'com.usman1subhani.subhani/prayer_audio',
  );
  static bool _initialized = false;
  static bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  static Future<void> initialize() async {
    if (_initialized) return;
    tz.initializeTimeZones();
    try {
      final timezone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timezone.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    await _notifications.initialize(settings: settings);
    await _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestExactAlarmsPermission();
    _initialized = true;
  }

  static Future<void> cancelAll() async {
    await _notifications.cancelAll();
    if (_isAndroid) await _audioChannel.invokeMethod<void>('cancel');
  }

  static Future<void> configureAudio({
    required bool adhanEnabled,
    required bool duaEnabled,
    required String adhanMode,
    required String adhanAudio,
    required double adhanVolume,
  }) async {
    if (_isAndroid) {
      await _audioChannel.invokeMethod<void>('configure', {
        'adhanEnabled': adhanEnabled,
        'duaEnabled': duaEnabled,
        'adhanMode': adhanMode,
        'adhanAudio': adhanAudio,
        'adhanVolume': adhanVolume,
      });
    }
  }

  static Future<void> schedulePrayerNotifications({
    required List<PrayerSchedule> schedules,
    required int reminderMinutes,
    required bool adhanEnabled,
    required bool duaEnabled,
    required String adhanMode,
    required String adhanAudio,
    required double adhanVolume,
  }) async {
    await initialize();
    await _notifications.cancelAll();
    if (_isAndroid) {
      await _audioChannel.invokeMethod<void>('schedule', {
        'events': [
          for (final schedule in schedules)
            for (final prayer in schedule.prayers)
              if (prayer.time.isAfter(DateTime.now()))
                {'time': prayer.time.millisecondsSinceEpoch},
        ],
        'adhanEnabled': adhanEnabled,
        'duaEnabled': duaEnabled,
        'adhanMode': adhanMode,
        'adhanAudio': adhanAudio,
        'adhanVolume': adhanVolume,
      });
    }

    const android = AndroidNotificationDetails(
      'prayer_times',
      'Prayer times',
      channelDescription: 'Prayer reminders and prayer start notifications',
      importance: Importance.high,
      priority: Priority.high,
      playSound: false,
    );
    const details = NotificationDetails(android: android);

    var id = 100;
    for (final schedule in schedules) {
      for (final prayer in schedule.prayers) {
        final reminder = prayer.time.subtract(
          Duration(minutes: reminderMinutes),
        );
        if (reminder.isAfter(DateTime.now())) {
          await _notifications.zonedSchedule(
            id: id++,
            title: '${prayer.name} prayer in $reminderMinutes minutes',
            body: 'Prepare for ${prayer.name}.',
            scheduledDate: tz.TZDateTime.from(reminder, tz.local),
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          );
        }

        if (prayer.time.isAfter(DateTime.now())) {
          await _notifications.zonedSchedule(
            id: id++,
            title: '${prayer.name} prayer time',
            body: 'It is now time for ${prayer.name}.',
            scheduledDate: tz.TZDateTime.from(prayer.time, tz.local),
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          );
        }
      }
    }
  }
}
