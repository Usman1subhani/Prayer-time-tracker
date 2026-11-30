import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'adhan_audio_catalog.dart';

class AppSettings extends ChangeNotifier {
  AppSettings._(this._preferences);

  final SharedPreferencesAsync _preferences;

  String? locationName;
  double? latitude;
  double? longitude;
  bool onboardingCompleted = false;
  String calculationMethod = 'karachi';
  bool hanafiAsr = true;
  ThemeMode themeMode = ThemeMode.system;
  bool adhanEnabled = true;
  bool duaEnabled = true;
  String adhanMode = 'complete';
  String adhanAudio = AdhanAudioCatalog.complete.first.assetPath;
  double adhanVolume = 1.0;
  int reminderMinutes = 10;
  bool notificationsEnabled = true;
  bool jamaatMode = false;
  bool qiblaHapticsEnabled = true;
  final Map<String, String> jamaatTimes = {
    'Fajr': '',
    'Dhuhr': '',
    'Asr': '',
    'Maghrib': '',
    'Isha': '',
  };
  final Map<String, int> adjustments = {
    'Fajr': 0,
    'Dhuhr': 0,
    'Asr': 0,
    'Maghrib': 0,
    'Isha': 0,
  };

  static Future<AppSettings> load() async {
    final preferences = SharedPreferencesAsync();
    final settings = AppSettings._(preferences)
      ..locationName = await preferences.getString('locationName')
      ..latitude = await preferences.getDouble('latitude')
      ..longitude = await preferences.getDouble('longitude')
      ..calculationMethod =
          await preferences.getString('calculationMethod') ?? 'karachi'
      ..hanafiAsr = await preferences.getBool('hanafiAsr') ?? true
      ..themeMode =
          ThemeMode.values[(await preferences.getInt('themeMode') ??
                  ThemeMode.system.index)
              .clamp(0, ThemeMode.values.length - 1)];
    settings.adhanEnabled = await preferences.getBool('adhanEnabled') ?? true;
    settings.duaEnabled = await preferences.getBool('duaEnabled') ?? true;
    final savedMode = await preferences.getString('adhanMode');
    settings.adhanMode = savedMode == 'short' ? 'short' : 'complete';
    final savedAudio = AdhanAudioCatalog.findByAssetPath(
      await preferences.getString('adhanAudio'),
    );
    settings.adhanAudio = savedAudio?.mode == settings.adhanMode
        ? savedAudio!.assetPath
        : AdhanAudioCatalog.forMode(settings.adhanMode).first.assetPath;
    settings.adhanVolume = await preferences.getDouble('adhanVolume') ?? 1.0;
    settings.onboardingCompleted =
        await preferences.getBool('onboardingCompleted') ?? false;
    settings.reminderMinutes =
        await preferences.getInt('reminderMinutes') ?? 10;
    settings.notificationsEnabled =
        await preferences.getBool('notificationsEnabled') ?? true;
    settings.jamaatMode = await preferences.getBool('jamaatMode') ?? false;
    settings.qiblaHapticsEnabled =
        await preferences.getBool('qiblaHapticsEnabled') ?? true;

    for (final prayer in settings.adjustments.keys) {
      settings.adjustments[prayer] =
          await preferences.getInt('adjustment.$prayer') ?? 0;
      settings.jamaatTimes[prayer] =
          await preferences.getString('jamaatTime.$prayer') ?? '';
    }

    return settings;
  }

  bool get hasLocation =>
      latitude != null && longitude != null && locationName != null;

  String get adhanAudioResourceName {
    final audio = AdhanAudioCatalog.findByAssetPath(adhanAudio);
    if (audio == null) {
      throw StateError('The selected Adhan audio is not in the audio catalog.');
    }
    return audio.resourceName;
  }

  Future<void> completeOnboarding() async {
    onboardingCompleted = true;
    await _preferences.setBool('onboardingCompleted', true);
    notifyListeners();
  }

  Future<void> setLocation({
    required String name,
    required double latitude,
    required double longitude,
  }) async {
    locationName = name;
    this.latitude = latitude;
    this.longitude = longitude;
    await _preferences.setString('locationName', name);
    await _preferences.setDouble('latitude', latitude);
    await _preferences.setDouble('longitude', longitude);
    notifyListeners();
  }

  Future<void> setCalculationMethod(String method) async {
    calculationMethod = method;
    await _preferences.setString('calculationMethod', method);
    notifyListeners();
  }

  Future<void> setHanafiAsr(bool value) async {
    hanafiAsr = value;
    await _preferences.setBool('hanafiAsr', value);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode value) async {
    themeMode = value;
    await _preferences.setInt('themeMode', value.index);
    notifyListeners();
  }

  Future<void> setAdjustment(String prayer, int minutes) async {
    adjustments[prayer] = minutes;
    await _preferences.setInt('adjustment.$prayer', minutes);
    notifyListeners();
  }

  Future<void> setAdhanEnabled(bool value) async {
    adhanEnabled = value;
    await _preferences.setBool('adhanEnabled', value);
    notifyListeners();
  }

  Future<void> setDuaEnabled(bool value) async {
    duaEnabled = value;
    await _preferences.setBool('duaEnabled', value);
    notifyListeners();
  }

  Future<void> setAdhanMode(String value) async {
    if (value != 'complete' && value != 'short') {
      throw ArgumentError.value(value, 'value', 'Unsupported Adhan format');
    }
    adhanMode = value;
    final selectedAudio = AdhanAudioCatalog.findByAssetPath(adhanAudio);
    if (selectedAudio?.mode != value) {
      adhanAudio = AdhanAudioCatalog.forMode(value).first.assetPath;
      await _preferences.setString('adhanAudio', adhanAudio);
    }
    await _preferences.setString('adhanMode', value);
    notifyListeners();
  }

  Future<void> setAdhanAudio(String assetPath) async {
    final audio = AdhanAudioCatalog.findByAssetPath(assetPath);
    if (audio == null || audio.mode != adhanMode) {
      throw ArgumentError.value(
        assetPath,
        'assetPath',
        'Audio does not match the selected Adhan format',
      );
    }
    adhanAudio = assetPath;
    await _preferences.setString('adhanAudio', assetPath);
    notifyListeners();
  }

  Future<void> setAdhanVolume(double value) async {
    adhanVolume = value;
    await _preferences.setDouble('adhanVolume', value);
    notifyListeners();
  }

  Future<void> setReminderMinutes(int value) async {
    reminderMinutes = value;
    await _preferences.setInt('reminderMinutes', value);
    notifyListeners();
  }

  Future<void> setNotificationsEnabled(bool value) async {
    notificationsEnabled = value;
    await _preferences.setBool('notificationsEnabled', value);
    notifyListeners();
  }

  Future<void> setJamaatMode(bool value) async {
    jamaatMode = value;
    await _preferences.setBool('jamaatMode', value);
    notifyListeners();
  }

  Future<void> setQiblaHapticsEnabled(bool value) async {
    qiblaHapticsEnabled = value;
    await _preferences.setBool('qiblaHapticsEnabled', value);
    notifyListeners();
  }

  Future<void> setJamaatTime(String prayer, TimeOfDay time) async {
    final value =
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    jamaatTimes[prayer] = value;
    await _preferences.setString('jamaatTime.$prayer', value);
    notifyListeners();
  }

  Future<void> clearJamaatTime(String prayer) async {
    jamaatTimes[prayer] = '';
    await _preferences.remove('jamaatTime.$prayer');
    notifyListeners();
  }
}
