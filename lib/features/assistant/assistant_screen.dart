import 'package:flutter/material.dart';

import '../../core/app_settings.dart';
import 'speech_recognition_service.dart';
import 'speech_response_service.dart';
import 'voice_assistant_service.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({
    required this.settings,
    required this.onOpenSettings,
    required this.onSettingsChanged,
    super.key,
  });

  final AppSettings settings;
  final VoidCallback onOpenSettings;
  final Future<void> Function() onSettingsChanged;

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  late final SpeechRecognitionService _recognition;
  late final SpeechResponseService _speechResponse;
  late final VoiceAssistantService _assistant;

  String _recognizedText = '';
  String _spokenResponse = '';
  String? _error;
  bool _listening = false;
  bool _processing = false;
  List<String> _detectedCommands = const [];
  List<_CommandStatus> _commandStatuses = const [];

  @override
  void initState() {
    super.initState();
    _recognition = SpeechRecognitionService();
    _speechResponse = SpeechResponseService();
    _assistant = VoiceAssistantService(
      settings: widget.settings,
      onOpenSettings: widget.onOpenSettings,
      onSettingsChanged: widget.onSettingsChanged,
    );
  }

  @override
  void dispose() {
    _recognition.cancel();
    _speechResponse.dispose();
    _assistant.dispose();
    super.dispose();
  }

  Future<void> _startListening() async {
    final permissionError = await _recognition.requestMicrophonePermission();
    if (!mounted) return;
    if (permissionError != null) {
      setState(() {
        _error = permissionError;
        _spokenResponse = permissionError;
      });
      return;
    }

    final available = await _recognition.initialize();
    if (!mounted) return;
    if (!available) {
      setState(() {
        _error = 'Speech recognition is unavailable on this device. Please type is not available.';
        _spokenResponse =
            'Device speech recognition is unavailable. Try again later.';
      });
      await _speechResponse.speak(_spokenResponse);
      return;
    }

    String? localeId;
    try {
      final locales = await _recognition.supportedLocales();
      final urdu = locales.where(
        (locale) => locale.localeId.toLowerCase().startsWith('ur'),
      );
      if (urdu.isNotEmpty) localeId = urdu.first.localeId;
    } catch (_) {
      localeId = null;
    }

    setState(() {
      _error = null;
      _recognizedText = '';
      _processing = false;
      _detectedCommands = const [];
      _commandStatuses = const [];
      _listening = true;
    });

    await _recognition.listen(
      localeId: localeId,
      onResult: (text) {
        if (!mounted) return;
        setState(() => _recognizedText = text);
      },
    );
  }

  Future<void> _stopAndProcess() async {
    await _recognition.stop();
    if (!mounted) return;
    setState(() => _listening = false);
    await _processRecognizedText();
  }

  Future<void> _cancelListening() async {
    await _recognition.cancel();
    if (!mounted) return;
    setState(() {
      _listening = false;
      _processing = false;
      _recognizedText = '';
      _spokenResponse = 'Listening cancelled.';
      _detectedCommands = const [];
      _commandStatuses = const [];
    });
  }

  Future<void> _processRecognizedText() async {
    final text = _recognizedText.trim();
    if (text.isEmpty) {
      setState(() {
        _error = 'No speech was detected.';
        _spokenResponse = 'Please try again.';
      });
      await _speechResponse.speak(_spokenResponse);
      return;
    }

    setState(() {
      _processing = true;
      _error = null;
    });

    final outcome = await _assistant.process(text);
    if (!mounted) return;

    final statuses = outcome.results
        .map(
          (result) =>
              _CommandStatus(label: result.message, success: result.success),
        )
        .toList();

    final detected = [
      for (final status in statuses) status.label,
      for (final item in outcome.unsupported) 'Unsupported: $item',
    ];

    final successMessages = outcome.results
        .where((result) => result.success)
        .map((result) => result.message)
        .toList();
    final failureMessages = outcome.results
        .where((result) => !result.success)
        .map((result) => result.message)
        .toList();

    var response = '';
    if (outcome.conflict) {
      response = 'Hanafi aur Shafi dono aaye hain. Bata dijiye aap konsa madhab chahte hain.';
    } else if (successMessages.isNotEmpty) {
      response = successMessages.join(', ');
      if (failureMessages.isNotEmpty) {
        response += '. Kuch kaam nahi ho saka: ${failureMessages.join(', ')}';
      }
    } else if (outcome.unsupported.isNotEmpty) {
      response = 'Maaf kijiye, ye command samajh nahi aayi. Koi doosri command try kijiye.';
    } else if (failureMessages.isNotEmpty) {
      response = 'Kaam nahi ho saka: ${failureMessages.join(', ')}';
    } else {
      response = 'Koi supported command nahi mila.';
    }

    setState(() {
      _processing = false;
      _detectedCommands = detected;
      _commandStatuses = statuses;
      _spokenResponse = response;
    });

    try {
      await _speechResponse.speak(response);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error =
            'Text-to-speech is unavailable, but your response is shown below.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Subhani Voice Assistant')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text(
                _listening
                    ? 'Listening...'
                    : _processing
                    ? 'Processing...'
                    : 'Press the microphone and speak',
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Semantics(
                button: true,
                label: _listening ? 'Stop listening' : 'Start voice assistant',
                child: SizedBox(
                  width: 112,
                  height: 112,
                  child: FilledButton(
                    onPressed: _processing
                        ? null
                        : (_listening ? null : _startListening),
                    style: FilledButton.styleFrom(
                      shape: const CircleBorder(),
                      padding: EdgeInsets.zero,
                    ),
                    child: _listening
                        ? const Icon(Icons.graphic_eq, size: 52)
                        : const Icon(Icons.mic, size: 52),
                  ),
                ),
              ),
              if (_listening) ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _stopAndProcess,
                      icon: const Icon(Icons.stop),
                      label: const Text('Stop & process'),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: _cancelListening,
                      child: const Text('Cancel'),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              if (_recognizedText.isNotEmpty)
                _InfoCard(
                  title: 'Recognized speech',
                  text: _recognizedText,
                  icon: Icons.record_voice_over_outlined,
                ),
              if (_detectedCommands.isNotEmpty) ...[
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Detected commands',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                const SizedBox(height: 8),
                for (final status in _commandStatuses)
                  Card(
                    child: ListTile(
                      leading: Icon(
                        status.success
                            ? Icons.check_circle
                            : Icons.error_outline,
                        color: status.success
                            ? Colors.green
                            : theme.colorScheme.error,
                      ),
                      title: Text(status.label),
                      trailing: Text(status.success ? 'SUCCESS' : 'FAILED'),
                    ),
                  ),
              ],
              if (_spokenResponse.isNotEmpty) ...[
                const SizedBox(height: 12),
                _InfoCard(
                  title: 'Assistant response',
                  text: _spokenResponse,
                  icon: Icons.volume_up_outlined,
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CommandStatus {
  const _CommandStatus({required this.label, required this.success});

  final String label;
  final bool success;
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.text,
    required this.icon,
  });

  final String title;
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 4),
                  Text(text, style: theme.textTheme.bodyLarge),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
