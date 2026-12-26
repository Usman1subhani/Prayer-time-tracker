import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';

class SpeechRecognitionService {
  SpeechRecognitionService();

  final SpeechToText _speech = SpeechToText();
  bool _available = false;

  bool get isListening => _speech.isListening;
  bool get isAvailable => _available;

  Future<String?> requestMicrophonePermission() async {
    final status = await Permission.microphone.request();
    if (status.isGranted) return null;
    if (status.isPermanentlyDenied) {
      return 'Microphone access is off. Enable it in app settings.';
    }
    return 'Microphone permission was denied.';
  }

  Future<bool> initialize() async {
    _available = await _speech.initialize(onError: (_) {}, onStatus: (_) {});
    return _available;
  }

  Future<List<LocaleName>> supportedLocales() => _speech.locales();

  Future<void> listen({
    required void Function(String text) onResult,
    String? localeId,
  }) async {
    await _speech.listen(
      onResult: (result) => onResult(result.recognizedWords),
      listenOptions: SpeechListenOptions(
        localeId: localeId,
        listenFor: const Duration(seconds: 12),
        pauseFor: const Duration(seconds: 4),
        partialResults: true,
      ),
    );
  }

  Future<void> stop() => _speech.stop();
  Future<void> cancel() => _speech.cancel();
}
