import '../../core/adhan_audio_catalog.dart';
import '../prayer_times/prayer_calculator.dart';

enum VoiceActionType {
  setHanafi,
  setShafi,
  setCalculationMethod,
  setLocation,
  increaseVolume,
  decreaseVolume,
  setVolume,
  setAdhanMode,
  setAdhanEnabled,
  setJamaatMode,
  setReminderMinutes,
  setThemeMode,
  setPrayerAdjustment,
  setJamaatTime,
  clearJamaatTime,
  setQiblaHaptics,
  enableNotifications,
  disableNotifications,
  enableDua,
  disableDua,
  changeAzanAudio,
  playAzan,
  stopAzan,
  playDuaRecitation,
  copyQiblaBearing,
  copyDua,
  openHome,
  openPrayerTimes,
  openQibla,
  nextPrayer,
  openPrayerSettings,
  openAzanAudio,
  openDuaAfterAzan,
  openLocationOptions,
  useCurrentLocation,
  unsupported,
}

class VoiceAction {
  const VoiceAction(this.type, {this.value});

  final VoiceActionType type;
  final String? value;
}

class VoiceParseResult {
  const VoiceParseResult({
    required this.actions,
    required this.unsupported,
    required this.conflict,
  });

  final List<VoiceAction> actions;
  final List<String> unsupported;
  final bool conflict;
}

class CommandParser {
  const CommandParser();

  static const _calculationMethodAliases = <String, List<String>>{
    'muslim_world_league': ['muslim world league', 'mwl'],
    'egyptian': ['egyptian', 'egypt'],
    'karachi': ['karachi', 'islamic sciences'],
    'umm_al_qura': ['umm al qura', 'um al qura', 'makkah method'],
    'dubai': ['dubai'],
    'qatar': ['qatar'],
    'kuwait': ['kuwait'],
    'moonsighting_committee': ['moonsighting committee', 'moon sighting'],
    'singapore': ['singapore'],
    'turkey': ['turkey', 'diyanet'],
    'north_america': ['north america', 'isna'],
  };

  static final _urdiDigits = {
    '۰': '0',
    '۱': '1',
    '۲': '2',
    '۳': '3',
    '۴': '4',
    '۵': '5',
    '۶': '6',
    '۷': '7',
    '۸': '8',
    '۹': '9',
  };

  VoiceParseResult parse(String input) {
    final normalized = _normalize(input);
    if (normalized.isEmpty) {
      return const VoiceParseResult(
        actions: [],
        unsupported: ['No speech was detected'],
        conflict: false,
      );
    }

    final segments = normalized
        .split(RegExp(r',|;|\baur\b|\band\b|\bthen\b|\bphir\b|اور|پھر'))
        .map((segment) => segment.trim())
        .where((segment) => segment.isNotEmpty)
        .toList();

    final actions = <VoiceAction>[];
    final unsupported = <String>[];
    var hanafiFound = false;
    var shafiFound = false;

    for (final segment in segments.isEmpty ? [normalized] : segments) {
      final matched = _matchSegment(segment);
      if (matched == null) {
        unsupported.add(segment);
      } else if (matched.type == VoiceActionType.setHanafi) {
        hanafiFound = true;
        actions.add(matched);
      } else if (matched.type == VoiceActionType.setShafi) {
        shafiFound = true;
        actions.add(matched);
      } else {
        actions.add(matched);
      }
    }

    final conflict = hanafiFound && shafiFound;
    if (conflict) {
      actions.removeWhere(
        (action) =>
            action.type == VoiceActionType.setHanafi ||
            action.type == VoiceActionType.setShafi,
      );
    }

    return VoiceParseResult(
      actions: actions.toList(growable: false),
      unsupported: unsupported,
      conflict: conflict,
    );
  }

  VoiceAction? _matchSegment(String text) {
    final locationName = _locationName(text);
    if (locationName != null) {
      return VoiceAction(VoiceActionType.setLocation, value: locationName);
    }

    final navigation = _navigationAction(text);
    if (navigation != null) return navigation;

    final method = _calculationMethod(text);
    if (method != null &&
        _hasAny(text, ['set', 'change', 'switch', 'select', 'use', 'laga'])) {
      return VoiceAction(VoiceActionType.setCalculationMethod, value: method);
    }

    final adhanMode = _adhanMode(text);
    if (adhanMode != null) {
      return VoiceAction(VoiceActionType.setAdhanMode, value: adhanMode);
    }

    final automaticAdhan =
        _hasAny(text, ['automatic adhan', 'auto adhan', 'scheduled adhan']) ||
        _hasAny(text, ['azan', 'adhan', 'اذان']) &&
            _hasAny(text, ['turn on', 'turn off', 'enable', 'disable']);
    if (automaticAdhan &&
        _hasAny(text, ['enable', 'start', 'on', 'chalu', 'چالو'])) {
      return const VoiceAction(VoiceActionType.setAdhanEnabled, value: 'true');
    }
    if (automaticAdhan &&
        _hasAny(text, ['disable', 'stop', 'off', 'band', 'بند'])) {
      return const VoiceAction(VoiceActionType.setAdhanEnabled, value: 'false');
    }

    if (_hasAny(text, ['jamaat mode', 'mosque mode', 'جماعت']) &&
        _hasAny(text, ['on', 'enable', 'start', 'chalu', 'چالو'])) {
      return const VoiceAction(VoiceActionType.setJamaatMode, value: 'true');
    }
    if (_hasAny(text, ['jamaat mode', 'mosque mode', 'جماعت']) &&
        _hasAny(text, ['off', 'disable', 'stop', 'band', 'بند'])) {
      return const VoiceAction(VoiceActionType.setJamaatMode, value: 'false');
    }

    final reminderMinutes = RegExp(r'(\d{1,2})\s*(minutes?|mins?|منٹ)')
        .firstMatch(text);
    if (reminderMinutes != null &&
        _hasAny(text, [
          'reminder',
          'notification',
          'pehle',
          'before',
          'پہلے',
        ])) {
      final minutes = int.tryParse(reminderMinutes.group(1)!);
      if (minutes != null && const [5, 10, 15, 30].contains(minutes)) {
        return VoiceAction(
          VoiceActionType.setReminderMinutes,
          value: '$minutes',
        );
      }
    }

    final theme = _themeMode(text);
    if (theme != null &&
        _hasAny(text, ['theme', 'appearance', 'mode', 'رنگ', 'تھیم'])) {
      return VoiceAction(VoiceActionType.setThemeMode, value: theme);
    }

    if (_hasAny(text, ['qibla', 'qiblah', 'قبلہ']) &&
        _hasAny(text, ['haptic', 'vibration', 'vibrate', 'وائبریشن'])) {
      if (_hasAny(text, ['on', 'enable', 'start', 'چالو'])) {
        return const VoiceAction(
          VoiceActionType.setQiblaHaptics,
          value: 'true',
        );
      }
      if (_hasAny(text, ['off', 'disable', 'stop', 'بند'])) {
        return const VoiceAction(
          VoiceActionType.setQiblaHaptics,
          value: 'false',
        );
      }
    }

    final jamaatTime = _jamaatTime(text);
    if (jamaatTime != null) return jamaatTime;

    final prayerAdjustment = _prayerAdjustment(text);
    if (prayerAdjustment != null) return prayerAdjustment;

    if (_hasAny(text, ['copy', 'copy bearing', 'copy qibla', 'کاپی']) &&
        _hasAny(text, ['qibla', 'qiblah', 'bearing', 'قبلہ'])) {
      return const VoiceAction(VoiceActionType.copyQiblaBearing);
    }
    if (_hasAny(text, ['copy dua', 'dua copy', 'کاپی دعا'])) {
      return const VoiceAction(VoiceActionType.copyDua);
    }
    if (_hasAny(text, ['play dua', 'dua recitation', 'دعا چلاؤ'])) {
      return const VoiceAction(VoiceActionType.playDuaRecitation);
    }

    if (_hasAny(text, [
          'shafi ko hanafi',
          'shafi se hanafi',
          'شافعی کو حنفی',
          'شافعی سے حنفی',
        ]) &&
        _hasAny(text, ['kar do', 'karo', 'set', 'change'])) {
      return const VoiceAction(VoiceActionType.setHanafi);
    }
    if (_hasAny(text, [
          'hanafi ko shafi',
          'hanafi se shafi',
          'حنفی کو شافعی',
          'حنفی سے شافعی',
        ]) &&
        _hasAny(text, ['kar do', 'karo', 'set', 'change'])) {
      return const VoiceAction(VoiceActionType.setShafi);
    }

    if (_hasAny(text, ['dua', 'دعا']) &&
        _hasAny(text, ['azan', 'adhan', 'after azan', 'after adhan', 'اذان'])) {
      if (_hasAny(text, ['off', 'band', 'disable', 'stop', 'بند', 'روک'])) {
        return const VoiceAction(VoiceActionType.disableDua);
      }
      if (_hasAny(text, [
        'on',
        'enable',
        'start',
        'play',
        'automatic',
        'chala',
        'kar do',
        'چالو',
        'شروع',
      ])) {
        return const VoiceAction(VoiceActionType.enableDua);
      }
    }

    if (_hasAny(text, ['hanafi', 'حنفی', 'hanfi', 'haneefi']) &&
        (_hasAny(text, [
          'select',
          'kar do',
          'karo',
          'laga',
          'set',
          'lagao',
          'کر دو',
          'کر',
          'بنا دو',
        ]))) {
      return const VoiceAction(VoiceActionType.setHanafi);
    }
    if (_hasAny(text, [
          'shafi',
          'shafii',
          'shafei',
          'shafie',
          'شافعی',
          'شفیعی',
        ]) &&
        (_hasAny(text, [
          'select',
          'kar do',
          'karo',
          'laga',
          'set',
          'lagao',
          'کر دو',
          'کر',
          'بنا دو',
        ]))) {
      return const VoiceAction(VoiceActionType.setShafi);
    }

    if (_hasAny(text, [
      'notification',
      'notifications',
      'reminder',
      'reminders',
      'یاد دہانی',
      'یاددہانی',
    ])) {
      if (_hasAny(text, [
        'band',
        'off',
        'disable',
        'bnd',
        'chala band',
        'بند',
      ])) {
        return const VoiceAction(VoiceActionType.disableNotifications);
      }
      if (_hasAny(text, [
        'on',
        'chala',
        'enable',
        'start',
        'chalado',
        'چالو',
        'شروع',
      ])) {
        return const VoiceAction(VoiceActionType.enableNotifications);
      }
    }

    if (_hasAny(text, ['volume', 'awaaz', 'sound', 'avaz', 'آواز', 'حجم'])) {
      final percentage = RegExp(r'(\d{1,3})\s*(percent|%|feesad|فیصد)?')
          .firstMatch(text);
      final changingByDirection = _hasAny(text, [
        'barha',
        'bara',
        'increase',
        'tez',
        'badha',
        'بڑھا',
        'زیادہ',
        'kam',
        'ghata',
        'decrease',
        'dheemi',
        'slow',
        'reduce',
        'کم',
        'گھٹا',
      ]);
      if (percentage != null && !changingByDirection) {
        final value = int.tryParse(percentage.group(1)!);
        if (value != null && value >= 0 && value <= 100) {
          return VoiceAction(
            VoiceActionType.setVolume,
            value: (value / 100).toStringAsFixed(2),
          );
        }
      }
      if (_hasAny(text, [
        'barha',
        'bara',
        'increase',
        'tez',
        'badha',
        'بڑھا',
        'زیادہ',
        'اونچی',
      ])) {
        return const VoiceAction(VoiceActionType.increaseVolume);
      }
      if (_hasAny(text, [
        'kam',
        'ghata',
        'decrease',
        'dheemi',
        'slow',
        'reduce',
        'کم',
        'گھٹا',
        'آہستہ',
      ])) {
        return const VoiceAction(VoiceActionType.decreaseVolume);
      }
    }

    if (_hasAny(text, ['azan', 'adhan', 'اذان'])) {
      if (_hasAny(text, ['stop', 'band', 'rok', 'ruk', 'بند', 'روک'])) {
        return const VoiceAction(VoiceActionType.stopAzan);
      }
      final audio = _audioName(text);
      if (_hasAny(text, [
        'change',
        'switch',
        'badal',
        'select',
        'choose',
        'set',
        'use',
        'kar do',
        'karo',
        'lagao',
        'بدل',
      ])) {
        if (audio != null) {
          return VoiceAction(VoiceActionType.changeAzanAudio, value: audio);
        }
      }
      if (_hasAny(text, ['play', 'baja', 'sunao', 'chala', 'چلاؤ'])) {
        return VoiceAction(VoiceActionType.playAzan, value: audio);
      }
    }

    if (_hasAny(text, ['stop azan', 'azan band', 'azan rok', 'stop adhan']) ||
        _hasAny(text, ['stop', 'band', 'rok']) &&
            _hasAny(text, ['azan', 'adhan'])) {
      return const VoiceAction(VoiceActionType.stopAzan);
    }
    if (_hasAny(text, [
      'play azan',
      'azan bajao',
      'azan play',
      'azan sunao',
      'adhan play',
      'baja do azan',
    ])) {
      return const VoiceAction(VoiceActionType.playAzan);
    }

    if (_hasAny(text, [
      'next prayer',
      'next namaz',
      'agli namaz',
      'agla namaz',
      'next salah',
      'ainda namaz',
      'aglay namaz ka waqt',
      'aglee namaz ka waqt',
      'اگلی نماز',
      'اگلی نماز کا وقت',
    ])) {
      return const VoiceAction(VoiceActionType.nextPrayer);
    }

    if (_hasAny(text, [
      'open settings',
      'prayer settings',
      'namaz settings',
      'settings kholo',
      'setting kholo',
      'namaz ki settings',
      'سیٹنگز کھولو',
      'ترتیبات کھولو',
      'نماز کی ترتیبات',
    ])) {
      return const VoiceAction(VoiceActionType.openPrayerSettings);
    }

    return null;
  }

  String _normalize(String input) {
    var value = input.toLowerCase().trim();
    for (final entry in _urdiDigits.entries) {
      value = value.replaceAll(entry.key, entry.value);
    }
    value = value.replaceAll(RegExp(r'[۔.!?؛؟]'), ' ');
    value = value.replaceAll(RegExp(r'\s+'), ' ');
    if (RegExp(r'\bhan\s*ji\b').hasMatch(value) &&
        value.contains('ko') &&
        _hasAny(value, ['kar do', 'karo', 'set', 'change'])) {
      value = value.replaceAll(RegExp(r'\bhan\s*ji\b'), 'hanafi');
    }
    value = value
        .replaceAll('aawaz', 'awaaz')
        .replaceAll('awaz', 'awaaz')
        .replaceAll('notifacation', 'notification')
        .replaceAll('notfication', 'notification')
        .replaceAll('shafii', 'shafi')
        .replaceAll('shafiee', 'shafi')
        .replaceAll('azaaan', 'azan')
        .replaceAll('adahaan', 'adhan');
    return value;
  }

  String? _audioName(String text) {
    for (final option in AdhanAudioCatalog.all) {
      if (text.contains(option.label.toLowerCase())) {
        if (option.label.toLowerCase().contains('makkah') &&
            option.label.contains('2')) {
          return 'makkah2';
        }
        if (option.label.toLowerCase().contains('makkah')) return 'makkah';
        if (option.label.toLowerCase().contains('madina')) return 'madina';
        if (option.label.toLowerCase().contains('aqsa')) return 'aqsa';
        if (option.label.toLowerCase().contains('faisal')) return 'faisal';
      }
    }
    if (_hasAny(text, ['makkah azan 2', 'makkah azaan 2', 'makkah 2'])) {
      return 'makkah2';
    }
    if (_hasAny(text, ['makkah', 'makka', 'mecca', 'مکہ'])) return 'makkah';
    if (_hasAny(text, ['madina', 'madinah', 'مدینہ'])) return 'madina';
    if (_hasAny(text, ['aqsa', 'al aqsa', 'al-aqsa', 'اقصیٰ'])) return 'aqsa';
    if (_hasAny(text, ['faisal'])) return 'faisal';
    return null;
  }

  VoiceAction? _navigationAction(String text) {
    if (_hasAny(text, [
      'use current location',
      'use my location',
      'موجودہ مقام استعمال',
    ])) {
      return const VoiceAction(VoiceActionType.useCurrentLocation);
    }
    final setsNamedLocation = _hasAny(text, [
      'set location to',
      'change location to',
      'update location to',
      'set city to',
      'my city is',
    ]);
    if (!setsNamedLocation &&
        _hasAny(text, [
          'change location',
          'choose location',
          'location settings',
          'مقام بدل',
          'لوکیشن بدل',
        ])) {
      return const VoiceAction(VoiceActionType.openLocationOptions);
    }

    if (!_hasAny(text, [
      'open',
      'go to',
      'show',
      'visit',
      'kholo',
      'dikhao',
      'navigate to',
      'take me to',
      'switch to',
      'کھولو',
      'دکھاؤ',
    ])) {
      return null;
    }
    if (_hasAny(text, [
      'azan audio',
      'azan audios',
      'adhan audio',
      'adhan audios',
      'اذان آڈیو',
      'اذان کی آواز',
    ])) {
      return const VoiceAction(VoiceActionType.openAzanAudio);
    }
    if (_hasAny(text, ['dua', 'دعا']) &&
        (_hasAny(text, ['azan', 'adhan', 'اذان']) ||
            _hasAny(text, [
              'open dua',
              'show dua',
              'dua kholo',
              'دعا کھولو',
            ]))) {
      final section = _duaSection(text);
      return VoiceAction(VoiceActionType.openDuaAfterAzan, value: section);
    }
    if (_hasAny(text, [
      'settings',
      'setting',
      'prayer settings',
      'namaz settings',
      'ترتیبات',
      'سیٹنگ',
    ])) {
      return const VoiceAction(VoiceActionType.openPrayerSettings);
    }
    if (_hasAny(text, [
      'prayer times',
      'prayers',
      'namaz',
      'salah times',
      'نماز',
    ])) {
      return const VoiceAction(VoiceActionType.openPrayerTimes);
    }
    if (_hasAny(text, ['qibla', 'qiblah', 'قبلہ'])) {
      return const VoiceAction(VoiceActionType.openQibla);
    }
    if (_hasAny(text, ['home', 'main screen', 'گھر'])) {
      return const VoiceAction(VoiceActionType.openHome);
    }
    return null;
  }

  String? _calculationMethod(String text) {
    for (final entry in _calculationMethodAliases.entries) {
      if (PrayerCalculator.methods.containsKey(entry.key) &&
          _hasAny(text, entry.value)) {
        return entry.key;
      }
    }
    return null;
  }

  String? _locationName(String text) {
    final match = RegExp(
      r'\b(?:set|change|update)\s+(?:my\s+)?(?:location|city)\s+(?:to|as)\s+(.+)$',
    ).firstMatch(text);
    if (match != null) return match.group(1)?.trim();

    final romanUrduMatch = RegExp(r'\bmera\s+(?:shehar|location)\s+(.+)$')
        .firstMatch(text);
    return romanUrduMatch?.group(1)?.trim();
  }

  String? _adhanMode(String text) {
    if (!_hasAny(text, ['azan', 'adhan', 'اذان'])) return null;
    if (_hasAny(text, [
      'two line',
      'two-line',
      '2 line',
      '2-line',
      'do line',
      'do lines',
      'short',
      'مختصر',
      'دو لائن',
    ])) {
      return 'short';
    }
    if (_hasAny(text, [
      'complete',
      'full',
      'mukammal',
      'puri',
      'پورا',
      'مکمل',
    ])) {
      return 'complete';
    }
    return null;
  }

  String? _themeMode(String text) {
    if (_hasAny(text, ['dark', 'dark mode', 'اندھیرا'])) return 'dark';
    if (_hasAny(text, ['light', 'light mode', 'روشن'])) return 'light';
    if (_hasAny(text, ['system theme', 'system mode', 'سسٹم'])) {
      return 'system';
    }
    return null;
  }

  String? _duaSection(String text) {
    if (_hasAny(text, ['arabic', 'عربی'])) return 'Arabic';
    if (_hasAny(text, ['phonetic', 'pronunciation', 'تلفظ'])) {
      return 'Phonetic';
    }
    if (_hasAny(text, ['meaning', 'translation', 'ترجمہ', 'معنی'])) {
      return 'Meaning';
    }
    return 'All';
  }

  VoiceAction? _jamaatTime(String text) {
    if (!_hasAny(text, ['jamaat', 'jamah', 'mosque', 'جماعت'])) return null;
    final prayer = _prayerName(text);
    if (prayer == null) return null;
    if (_hasAny(text, ['clear', 'remove', 'delete', 'ختم', 'ہٹاؤ'])) {
      return VoiceAction(VoiceActionType.clearJamaatTime, value: prayer);
    }
    if (!_hasAny(text, ['set', 'change', 'make', 'time', 'waqt', 'وقت'])) {
      return null;
    }

    final match = RegExp(r'(?<!\d)(\d{1,2}):([0-5]\d)\s*(am|pm)?\b')
        .firstMatch(text);
    if (match == null) return null;
    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3);
    if (period == 'pm' && hour < 12) hour += 12;
    if (period == 'am' && hour == 12) hour = 0;
    if (hour > 23) return null;
    return VoiceAction(
      VoiceActionType.setJamaatTime,
      value:
          '$prayer:${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}',
    );
  }

  VoiceAction? _prayerAdjustment(String text) {
    if (!_hasAny(text, ['adjust', 'adjustment', 'minute', 'minutes', 'منٹ'])) {
      return null;
    }
    final prayer = _prayerName(text);
    if (prayer == null) return null;
    final match = RegExp(r'([+-]?\d{1,3})\s*(minutes?|mins?|منٹ)?')
        .firstMatch(text);
    if (match == null) return null;
    var minutes = int.parse(match.group(1)!);
    if (_hasAny(text, ['decrease', 'reduce', 'earlier', 'kam', 'کم']) &&
        minutes > 0) {
      minutes = -minutes;
    }
    if (minutes.abs() > 180) return null;
    return VoiceAction(
      VoiceActionType.setPrayerAdjustment,
      value: '$prayer:$minutes',
    );
  }

  String? _prayerName(String text) {
    const prayers = {
      'Fajr': ['fajr', 'fajar', 'فجر'],
      'Dhuhr': ['dhuhr', 'zuhr', 'zohar', 'ظہر'],
      'Asr': ['asr', 'asar', 'عصر'],
      'Maghrib': ['maghrib', 'مغرب'],
      'Isha': ['isha', 'esha', 'عشاء'],
    };
    for (final entry in prayers.entries) {
      if (_hasAny(text, entry.value)) return entry.key;
    }
    return null;
  }

  bool _hasAny(String text, List<String> aliases) =>
      aliases.any((alias) => text.contains(alias));
}
