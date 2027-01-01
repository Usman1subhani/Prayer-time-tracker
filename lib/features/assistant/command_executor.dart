import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/app_settings.dart';
import '../../core/adhan_audio_catalog.dart';
import '../../core/dua_content.dart';
import '../prayer_times/prayer_calculator.dart';
import 'command_parser.dart';

class VoiceActionResult {
  const VoiceActionResult({
    required this.action,
    required this.success,
    required this.message,
  });

  final VoiceAction action;
  final bool success;
  final String message;
}

class CommandExecutor {
  CommandExecutor({
    required this.settings,
    required this.onNavigate,
    required this.onSettingsChanged,
  });

  final AppSettings settings;
  final Future<void> Function(VoiceAction action) onNavigate;
  final Future<void> Function() onSettingsChanged;
  final AudioPlayer _player = AudioPlayer();

  Future<void> dispose() => _player.dispose();

  Future<List<VoiceActionResult>> execute(List<VoiceAction> actions) async {
    final results = <VoiceActionResult>[];
    for (final action in actions) {
      results.add(await _executeOne(action));
    }
    return results;
  }

  Future<VoiceActionResult> _executeOne(VoiceAction action) async {
    try {
      switch (action.type) {
        case VoiceActionType.openHome:
        case VoiceActionType.openPrayerTimes:
        case VoiceActionType.openQibla:
        case VoiceActionType.openAzanAudio:
        case VoiceActionType.openDuaAfterAzan:
        case VoiceActionType.openLocationOptions:
        case VoiceActionType.useCurrentLocation:
        case VoiceActionType.setLocation:
        case VoiceActionType.playDuaRecitation:
          await onNavigate(action);
          return VoiceActionResult(
            action: action,
            success: true,
            message: '${action.type.name} completed',
          );
        case VoiceActionType.setCalculationMethod:
          final method = action.value;
          if (method == null || !PrayerCalculator.methods.containsKey(method)) {
            throw ArgumentError('Unsupported prayer calculation method');
          }
          await settings.setCalculationMethod(method);
          await onSettingsChanged();
          if (settings.calculationMethod != method) {
            throw StateError('Prayer calculation method was not updated');
          }
          return VoiceActionResult(
            action: action,
            success: true,
            message: PrayerCalculator.methods[method]!,
          );
        case VoiceActionType.setHanafi:
          await settings.setHanafiAsr(true);
          await onSettingsChanged();
          if (!settings.hanafiAsr) {
            throw StateError('Hanafi Asr setting was not updated');
          }
          return VoiceActionResult(
            action: action,
            success: true,
            message: 'Hanafi selected',
          );
        case VoiceActionType.setShafi:
          await settings.setHanafiAsr(false);
          await onSettingsChanged();
          if (settings.hanafiAsr) {
            throw StateError('Standard Asr setting was not updated');
          }
          return VoiceActionResult(
            action: action,
            success: true,
            message: 'Shafi selected',
          );
        case VoiceActionType.increaseVolume:
          final volume = (settings.adhanVolume + 0.1)
              .clamp(0.0, 1.0)
              .toDouble();
          await settings.setAdhanVolume(volume);
          await onSettingsChanged();
          return VoiceActionResult(
            action: action,
            success: true,
            message: 'Azan volume increased',
          );
        case VoiceActionType.decreaseVolume:
          final volume = (settings.adhanVolume - 0.1)
              .clamp(0.0, 1.0)
              .toDouble();
          await settings.setAdhanVolume(volume);
          await onSettingsChanged();
          return VoiceActionResult(
            action: action,
            success: true,
            message: 'Azan volume decreased',
          );
        case VoiceActionType.setVolume:
          final value = double.tryParse(action.value ?? '');
          if (value == null || value < 0 || value > 1) {
            throw ArgumentError('Invalid volume');
          }
          await settings.setAdhanVolume(value);
          await onSettingsChanged();
          if (settings.adhanVolume != value) {
            throw StateError('Azan volume was not updated');
          }
          return VoiceActionResult(
            action: action,
            success: true,
            message: 'Azan volume set',
          );
        case VoiceActionType.setAdhanMode:
          final mode = action.value;
          if (mode == null || (mode != 'complete' && mode != 'short')) {
            throw ArgumentError('Unsupported Adhan format');
          }
          await settings.setAdhanMode(mode);
          await onSettingsChanged();
          if (settings.adhanMode != mode ||
              AdhanAudioCatalog.findByAssetPath(settings.adhanAudio)?.mode !=
                  mode) {
            throw StateError('Adhan format was not updated');
          }
          return VoiceActionResult(
            action: action,
            success: true,
            message: mode == 'short'
                ? 'Two-line Azan selected'
                : 'Complete Azan selected',
          );
        case VoiceActionType.setAdhanEnabled:
          final enabled = bool.tryParse(action.value ?? '');
          if (enabled == null) throw ArgumentError('Invalid Adhan setting');
          await settings.setAdhanEnabled(enabled);
          await onSettingsChanged();
          if (settings.adhanEnabled != enabled) {
            throw StateError('Automatic Adhan setting was not updated');
          }
          return VoiceActionResult(
            action: action,
            success: true,
            message: enabled
                ? 'Automatic Adhan enabled'
                : 'Automatic Adhan disabled',
          );
        case VoiceActionType.setJamaatMode:
          final enabled = bool.tryParse(action.value ?? '');
          if (enabled == null) throw ArgumentError('Invalid Jamaat setting');
          await settings.setJamaatMode(enabled);
          await onSettingsChanged();
          if (settings.jamaatMode != enabled) {
            throw StateError('Jamaat mode was not updated');
          }
          return VoiceActionResult(
            action: action,
            success: true,
            message: enabled ? 'Jamaat mode enabled' : 'Jamaat mode disabled',
          );
        case VoiceActionType.setReminderMinutes:
          final minutes = int.tryParse(action.value ?? '');
          if (minutes == null || !const [5, 10, 15, 30].contains(minutes)) {
            throw ArgumentError('Unsupported reminder interval');
          }
          await settings.setReminderMinutes(minutes);
          await onSettingsChanged();
          if (settings.reminderMinutes != minutes) {
            throw StateError('Reminder interval was not updated');
          }
          return VoiceActionResult(
            action: action,
            success: true,
            message: 'Reminder set to $minutes minutes',
          );
        case VoiceActionType.setThemeMode:
          final mode = switch (action.value) {
            'system' => ThemeMode.system,
            'light' => ThemeMode.light,
            'dark' => ThemeMode.dark,
            _ => throw ArgumentError('Unsupported theme'),
          };
          await settings.setThemeMode(mode);
          if (settings.themeMode != mode) {
            throw StateError('Theme was not updated');
          }
          return VoiceActionResult(
            action: action,
            success: true,
            message: '${mode.name} theme selected',
          );
        case VoiceActionType.setPrayerAdjustment:
          final parts = action.value?.split(':') ?? const <String>[];
          if (parts.length != 2 ||
              !settings.adjustments.containsKey(parts[0])) {
            throw ArgumentError('Invalid prayer time adjustment');
          }
          final minutes = int.tryParse(parts[1]);
          if (minutes == null || minutes.abs() > 180) {
            throw ArgumentError('Prayer adjustment must be within 180 minutes');
          }
          await settings.setAdjustment(parts[0], minutes);
          await onSettingsChanged();
          if (settings.adjustments[parts[0]] != minutes) {
            throw StateError('Prayer time adjustment was not updated');
          }
          return VoiceActionResult(
            action: action,
            success: true,
            message: '${parts[0]} adjusted by $minutes minutes',
          );
        case VoiceActionType.setJamaatTime:
          final parts = action.value?.split(':') ?? const <String>[];
          if (parts.length != 3 ||
              !settings.jamaatTimes.containsKey(parts[0])) {
            throw ArgumentError('Invalid Jamaat time');
          }
          final hour = int.tryParse(parts[1]);
          final minute = int.tryParse(parts[2]);
          if (hour == null ||
              minute == null ||
              hour < 0 ||
              hour > 23 ||
              minute < 0 ||
              minute > 59) {
            throw ArgumentError('Invalid Jamaat time');
          }
          await settings.setJamaatTime(
            parts[0],
            TimeOfDay(hour: hour, minute: minute),
          );
          await onSettingsChanged();
          if (settings.jamaatTimes[parts[0]] != '${parts[1]}:${parts[2]}') {
            throw StateError('Jamaat time was not updated');
          }
          return VoiceActionResult(
            action: action,
            success: true,
            message: '${parts[0]} Jamaat time set',
          );
        case VoiceActionType.clearJamaatTime:
          final prayer = action.value;
          if (prayer == null || !settings.jamaatTimes.containsKey(prayer)) {
            throw ArgumentError('Invalid prayer for Jamaat time');
          }
          await settings.clearJamaatTime(prayer);
          await onSettingsChanged();
          if (settings.jamaatTimes[prayer]!.isNotEmpty) {
            throw StateError('Jamaat time was not cleared');
          }
          return VoiceActionResult(
            action: action,
            success: true,
            message: '$prayer Jamaat time cleared',
          );
        case VoiceActionType.setQiblaHaptics:
          final enabled = bool.tryParse(action.value ?? '');
          if (enabled == null) {
            throw ArgumentError('Invalid Qibla haptics setting');
          }
          await settings.setQiblaHapticsEnabled(enabled);
          if (settings.qiblaHapticsEnabled != enabled) {
            throw StateError('Qibla haptics setting was not updated');
          }
          return VoiceActionResult(
            action: action,
            success: true,
            message: enabled
                ? 'Qibla haptics enabled'
                : 'Qibla haptics disabled',
          );
        case VoiceActionType.enableNotifications:
          final permission = await Permission.notification.request();
          if (!permission.isGranted) {
            throw StateError('Notification permission was denied');
          }
          await settings.setNotificationsEnabled(true);
          await onSettingsChanged();
          if (!settings.notificationsEnabled) {
            throw StateError('Prayer notifications were not enabled');
          }
          return VoiceActionResult(
            action: action,
            success: true,
            message: 'Notifications enabled',
          );
        case VoiceActionType.disableNotifications:
          await settings.setNotificationsEnabled(false);
          await onSettingsChanged();
          if (settings.notificationsEnabled) {
            throw StateError('Prayer notifications were not disabled');
          }
          return VoiceActionResult(
            action: action,
            success: true,
            message: 'Notifications disabled',
          );
        case VoiceActionType.enableDua:
          await settings.setDuaEnabled(true);
          await onSettingsChanged();
          if (!settings.duaEnabled) {
            throw StateError('Dua setting was not enabled');
          }
          return VoiceActionResult(
            action: action,
            success: true,
            message: 'Dua after Azan enabled',
          );
        case VoiceActionType.disableDua:
          await settings.setDuaEnabled(false);
          await onSettingsChanged();
          if (settings.duaEnabled) {
            throw StateError('Dua setting was not disabled');
          }
          return VoiceActionResult(
            action: action,
            success: true,
            message: 'Dua after Azan disabled',
          );
        case VoiceActionType.changeAzanAudio:
          final selected = _findAudio(action.value);
          if (selected == null) {
            throw StateError('That Azan audio is not available');
          }
          await settings.setAdhanAudio(selected.assetPath);
          await onSettingsChanged();
          if (settings.adhanAudio != selected.assetPath) {
            throw StateError('Azan recording was not selected');
          }
          return VoiceActionResult(
            action: action,
            success: true,
            message: '${selected.label} selected',
          );
        case VoiceActionType.playAzan:
          final selected = action.value == null
              ? AdhanAudioCatalog.findByAssetPath(settings.adhanAudio)
              : _findAudio(action.value);
          if (selected == null) {
            throw StateError('That Azan audio is not available');
          }
          await _startPlayback(selected.assetPath, settings.adhanVolume);
          return VoiceActionResult(
            action: action,
            success: true,
            message: '${selected.label} playing',
          );
        case VoiceActionType.stopAzan:
          await _player.stop();
          return VoiceActionResult(
            action: action,
            success: true,
            message: 'Azan audio stopped',
          );
        case VoiceActionType.nextPrayer:
          if (!settings.hasLocation) {
            throw StateError('Location is not set');
          }
          final now = DateTime.now();
          final locationNow = PrayerCalculator.timeAtLocation(
            time: now,
            latitude: settings.latitude!,
            longitude: settings.longitude!,
          );
          var schedule = PrayerCalculator.calculate(
            latitude: settings.latitude!,
            longitude: settings.longitude!,
            date: locationNow,
            method: settings.calculationMethod,
            hanafiAsr: settings.hanafiAsr,
            adjustments: settings.adjustments,
          );
          if (settings.jamaatMode) {
            schedule = PrayerCalculator.applyJamaatTimes(
              schedule: schedule,
              jamaatTimes: settings.jamaatTimes,
            );
          }
          final next = schedule.nextPrayerAfter(now);
          if (next == null) {
            throw StateError('No next prayer was found');
          }
          final hour = next.time.hour;
          final minute = next.time.minute;
          final period = hour >= 12 ? 'PM' : 'AM';
          final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
          return VoiceActionResult(
            action: action,
            success: true,
            message:
                'Next prayer is ${next.name} at $displayHour:${minute.toString().padLeft(2, '0')} $period',
          );
        case VoiceActionType.openPrayerSettings:
          await onNavigate(action);
          return VoiceActionResult(
            action: action,
            success: true,
            message: 'Prayer settings opened',
          );
        case VoiceActionType.copyQiblaBearing:
          if (!settings.hasLocation) {
            throw StateError('Location is not set');
          }
          final bearing = qiblaBearing(settings.latitude!, settings.longitude!);
          await Clipboard.setData(
            ClipboardData(text: '${bearing.toStringAsFixed(1)}°'),
          );
          return VoiceActionResult(
            action: action,
            success: true,
            message: 'Qibla bearing copied',
          );
        case VoiceActionType.copyDua:
          await Clipboard.setData(const ClipboardData(text: DuaContent.arabic));
          return VoiceActionResult(
            action: action,
            success: true,
            message: 'Dua copied',
          );
        case VoiceActionType.unsupported:
          return VoiceActionResult(
            action: action,
            success: false,
            message: 'Unsupported command',
          );
      }
    } catch (error) {
      return VoiceActionResult(
        action: action,
        success: false,
        message: error.toString().replaceFirst('Bad state: ', ''),
      );
    }
  }

  AdhanAudioOption? _findAudio(String? value) {
    if (value == null) return null;
    for (final option in AdhanAudioCatalog.forMode(settings.adhanMode)) {
      final label = option.label.toLowerCase();
      if (value == 'makkah2' &&
          label.contains('makkah') &&
          label.contains('2')) {
        return option;
      }
      if (value == 'makkah' &&
          label.contains('makkah') &&
          !label.contains('2')) {
        return option;
      }
      if (value == 'madina' && label.contains('madina')) return option;
      if (value == 'aqsa' && label.contains('aqsa')) return option;
      if (value == 'faisal' && label.contains('faisal')) return option;
    }
    return null;
  }

  Future<void> _startPlayback(String assetPath, double volume) async {
    await _player.stop();
    await _player.setAsset(assetPath);
    await _player.setVolume(volume);

    final started = Completer<void>();
    final subscription = _player.playerStateStream.listen(
      (state) {
        if (state.playing && !started.isCompleted) started.complete();
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!started.isCompleted) started.completeError(error, stackTrace);
      },
    );
    final playback = _player.play();
    unawaited(
      playback.catchError((Object error) {
        if (!started.isCompleted) started.completeError(error);
      }),
    );
    try {
      await started.future.timeout(const Duration(seconds: 5));
    } finally {
      await subscription.cancel();
    }
  }
}
