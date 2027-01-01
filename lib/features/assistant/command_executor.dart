import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/app_settings.dart';
import '../../core/adhan_audio_catalog.dart';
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
    required this.onOpenSettings,
    required this.onSettingsChanged,
  });

  final AppSettings settings;
  final VoidCallback onOpenSettings;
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
        case VoiceActionType.setHanafi:
          await settings.setHanafiAsr(true);
          await onSettingsChanged();
          return VoiceActionResult(
            action: action,
            success: true,
            message: 'Hanafi selected',
          );
        case VoiceActionType.setShafi:
          await settings.setHanafiAsr(false);
          await onSettingsChanged();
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
          return VoiceActionResult(
            action: action,
            success: true,
            message: 'Azan volume set',
          );
        case VoiceActionType.enableNotifications:
          final permission = await Permission.notification.request();
          if (!permission.isGranted) {
            throw StateError('Notification permission was denied');
          }
          await settings.setNotificationsEnabled(true);
          await onSettingsChanged();
          return VoiceActionResult(
            action: action,
            success: true,
            message: 'Notifications enabled',
          );
        case VoiceActionType.disableNotifications:
          await settings.setNotificationsEnabled(false);
          await onSettingsChanged();
          return VoiceActionResult(
            action: action,
            success: true,
            message: 'Notifications disabled',
          );
        case VoiceActionType.enableDua:
          await settings.setDuaEnabled(true);
          await onSettingsChanged();
          return VoiceActionResult(
            action: action,
            success: true,
            message: 'Dua after Azan enabled',
          );
        case VoiceActionType.disableDua:
          await settings.setDuaEnabled(false);
          await onSettingsChanged();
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
          await settings.setAdhanMode(selected.mode);
          await settings.setAdhanAudio(selected.assetPath);
          await onSettingsChanged();
          return VoiceActionResult(
            action: action,
            success: true,
            message: '${selected.label} selected',
          );
        case VoiceActionType.playAzan:
          await _player.stop();
          await _player.setAsset(settings.adhanAudio);
          await _player.setVolume(settings.adhanVolume);
          await _player.play();
          return VoiceActionResult(
            action: action,
            success: true,
            message: 'Azan audio playing',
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
          final schedule = PrayerCalculator.calculate(
            latitude: settings.latitude!,
            longitude: settings.longitude!,
            date: now,
            method: settings.calculationMethod,
            hanafiAsr: settings.hanafiAsr,
            adjustments: settings.adjustments,
          );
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
          onOpenSettings();
          return VoiceActionResult(
            action: action,
            success: true,
            message: 'Prayer settings opened',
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
    for (final option in AdhanAudioCatalog.all) {
      final label = option.label.toLowerCase();
      if (value == 'makkah' && label.contains('makkah')) return option;
      if (value == 'madina' && label.contains('madina')) return option;
      if (value == 'aqsa' && label.contains('aqsa')) return option;
      if (value == 'faisal' && label.contains('faisal')) return option;
    }
    return null;
  }
}
