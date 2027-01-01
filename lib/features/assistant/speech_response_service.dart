import 'package:flutter_tts/flutter_tts.dart';

class SpeechResponseService {
  SpeechResponseService();

  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    await _tts.setSpeechRate(0.45);
    await _tts.setVolume(1);
    await _tts.setPitch(1);

    final availableLanguages = await _tts.getLanguages;
    if (availableLanguages is! List) {
      throw StateError('Speech engine returned an invalid language list.');
    }
    final languageList = <String>[];
    for (final Object? language in availableLanguages) {
      if (language is String) languageList.add(language);
    }

    String? urduLanguage;
    for (final language in languageList) {
      if (language.toLowerCase().startsWith('ur')) {
        urduLanguage = language;
        break;
      }
    }
    if (urduLanguage != null) {
      await _tts.setLanguage(urduLanguage);
    } else if (languageList.contains('en-US')) {
      await _tts.setLanguage('en-US');
    }
    _initialized = true;
  }

  Future<void> speak(String text) async {
    await initialize();
    await _tts.stop();
    await _tts.speak(text);
  }

  Future<void> stop() => _tts.stop();
  Future<void> dispose() => _tts.stop();
}
