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

    final languages = await _tts.getLanguages;
    final languageList = languages.cast<String>();
    if (languageList.any(
      (language) => language.toLowerCase().startsWith('ur'),
    )) {
      await _tts.setLanguage('ur-PK');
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
