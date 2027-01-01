enum VoiceActionType {
  setHanafi,
  setShafi,
  increaseVolume,
  decreaseVolume,
  setVolume,
  enableNotifications,
  disableNotifications,
  enableDua,
  disableDua,
  changeAzanAudio,
  playAzan,
  stopAzan,
  nextPrayer,
  openPrayerSettings,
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
        .split(RegExp(r',|;|\baur\b|\band\b|\bphir\b|پھر'))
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
    if (_hasAny(text, ['shafi ko hanafi', 'shafi se hanafi']) &&
        _hasAny(text, ['kar do', 'karo', 'set', 'change'])) {
      return const VoiceAction(VoiceActionType.setHanafi);
    }
    if (_hasAny(text, ['hanafi ko shafi', 'hanafi se shafi']) &&
        _hasAny(text, ['kar do', 'karo', 'set', 'change'])) {
      return const VoiceAction(VoiceActionType.setShafi);
    }

    if (_hasAny(text, ['dua']) &&
        _hasAny(text, ['azan', 'adhan', 'after azan', 'after adhan'])) {
      if (_hasAny(text, ['off', 'band', 'disable', 'stop'])) {
        return const VoiceAction(VoiceActionType.disableDua);
      }
      if (_hasAny(text, ['on', 'enable', 'start', 'chala', 'kar do'])) {
        return const VoiceAction(VoiceActionType.enableDua);
      }
    }

    if (_hasAny(text, ['hanafi', 'حنفی', 'hanfi']) &&
        (_hasAny(text, [
          'select',
          'kar do',
          'karo',
          'laga',
          'set',
          'lagao',
          'کر دو',
          'کر',
        ]))) {
      return const VoiceAction(VoiceActionType.setHanafi);
    }
    if (_hasAny(text, ['shafi', 'shafii', 'شافعی', 'شفیعی']) &&
        (_hasAny(text, [
          'select',
          'kar do',
          'karo',
          'laga',
          'set',
          'lagao',
          'کر دو',
          'کر',
        ]))) {
      return const VoiceAction(VoiceActionType.setShafi);
    }

    if (_hasAny(text, [
      'notification',
      'notifications',
      'reminder',
      'reminders',
    ])) {
      if (_hasAny(text, ['band', 'off', 'disable', 'bnd', 'chala band'])) {
        return const VoiceAction(VoiceActionType.disableNotifications);
      }
      if (_hasAny(text, ['on', 'chala', 'enable', 'start', 'chalado'])) {
        return const VoiceAction(VoiceActionType.enableNotifications);
      }
    }

    if (_hasAny(text, ['volume', 'awaaz', 'sound', 'avaz'])) {
      final percentage = RegExp(r'(\d{1,3})\s*(percent|%|feesad|فیصد)?')
          .firstMatch(text);
      if (percentage != null &&
          (_hasAny(text, ['set', 'karo', 'kar do', 'lagao', 'bana']) ||
              text.contains('%') ||
              text.contains('percent') ||
              text.contains('feesad') ||
              text.contains('فیصد'))) {
        final value = int.tryParse(percentage.group(1)!);
        if (value != null && value >= 0 && value <= 100) {
          return VoiceAction(
            VoiceActionType.setVolume,
            value: (value / 100).toStringAsFixed(2),
          );
        }
      }
      if (_hasAny(text, ['barha', 'bara', 'increase', 'tez', 'badha'])) {
        return const VoiceAction(VoiceActionType.increaseVolume);
      }
      if (_hasAny(text, [
        'kam',
        'ghata',
        'decrease',
        'dheemi',
        'slow',
        'reduce',
      ])) {
        return const VoiceAction(VoiceActionType.decreaseVolume);
      }
    }

    if (_hasAny(text, [
      'azan audio',
      'adhan audio',
      'azan ki awaz',
      'azan ko',
    ])) {
      if (_hasAny(text, ['stop', 'band', 'rok', 'ruk'])) {
        return const VoiceAction(VoiceActionType.stopAzan);
      }
      if (_hasAny(text, ['play', 'baja', 'sunao', 'chala'])) {
        if (text.contains('makkah') || text.contains('makkah')) {
          return const VoiceAction(
            VoiceActionType.changeAzanAudio,
            value: 'makkah',
          );
        }
        if (text.contains('madina') || text.contains('madinah')) {
          return const VoiceAction(
            VoiceActionType.changeAzanAudio,
            value: 'madina',
          );
        }
        if (text.contains('aqsa') || text.contains('al aqsa')) {
          return const VoiceAction(
            VoiceActionType.changeAzanAudio,
            value: 'aqsa',
          );
        }
        if (text.contains('faisal')) {
          return const VoiceAction(
            VoiceActionType.changeAzanAudio,
            value: 'faisal',
          );
        }
        return const VoiceAction(VoiceActionType.playAzan);
      }
      if (_hasAny(text, ['change', 'badal', 'select', 'kar do', 'karo'])) {
        for (final name in ['makkah', 'madina', 'faisal', 'aqsa']) {
          if (text.contains(name)) {
            return VoiceAction(VoiceActionType.changeAzanAudio, value: name);
          }
        }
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
    value = value.replaceAll(RegExp(r'[،۔!?؛]'), ' ');
    value = value.replaceAll(RegExp(r'\s+'), ' ');
    value = value
        .replaceAll('aawaz', 'awaaz')
        .replaceAll('awaz', 'awaaz')
        .replaceAll('notifacation', 'notification')
        .replaceAll('notfication', 'notification')
        .replaceAll('shafii', 'shafi')
        .replaceAll('azaaan', 'azan')
        .replaceAll('adahaan', 'adhan');
    return value;
  }

  bool _hasAny(String text, List<String> aliases) =>
      aliases.any((alias) => text.contains(alias));
}
