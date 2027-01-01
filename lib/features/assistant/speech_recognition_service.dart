import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';

class SpeechRecognitionService {
  SpeechRecognitionService();

  final SpeechToText _speech = SpeechToText();
  bool _available = false;
  String? _lastError;
  void Function()? _onDone;

  bool get isListening => _speech.isListening;
  bool get isAvailable => _available;
  String? get lastError => _lastError;

  Future<String?> requestMicrophonePermission() async {
    final status = await Permission.microphone.request();
    if (status.isGranted) return null;
    if (status.isPermanentlyDenied) {
      return 'Microphone band hai. App settings mein ijazat dein.';
    }
    return 'Microphone ki ijazat nahi mili.';
  }

  Future<bool> initialize() async {
    _lastError = null;
    _available = await _speech.initialize(
      onError: (error) {
        _lastError = error.toString();
      },
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') _onDone?.call();
      },
    );
    return _available;
  }

  Future<List<LocaleName>> supportedLocales() => _speech.locales();

  Future<void> listen({
    required void Function(String text, bool isFinal) onResult,
    required void Function() onDone,
    String? localeId,
  }) async {
    _lastError = null;
    _onDone = onDone;
    await _speech.listen(
      onResult: (result) =>
          onResult(result.recognizedWords, result.finalResult),
      listenOptions: SpeechListenOptions(
        localeId: localeId,
        listenFor: const Duration(minutes: 1),
        pauseFor: const Duration(seconds: 5),
        partialResults: true,
      ),
    );
  }

  Future<void> stop() => _speech.stop();
  Future<void> cancel() => _speech.cancel();
}
