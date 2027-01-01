import 'package:flutter/material.dart';

import '../../core/app_settings.dart';
import 'command_parser.dart';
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
    if (_listening || _processing) return;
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
        _error =
            'Is device par awaz pehchanne ki sahulat dastiyab nahi. '
            'Kuch der baad koshish karein.';
        _spokenResponse = 'Awaz pehchanne ki sahulat dastiyab nahi. Baad mein koshish karein.';
      });
      await _speechResponse.speak(_spokenResponse);
      return;
    }

    String? localeId;
    try {
      final locales = await _recognition.supportedLocales();
      for (final language in ['en-PK', 'en-IN', 'en-US', 'ur-PK']) {
        final match = locales.where(
          (locale) =>
              locale.localeId.toLowerCase().replaceAll('_', '-') ==
              language.toLowerCase(),
        );
        if (match.isNotEmpty) {
          localeId = match.first.localeId;
          break;
        }
      }
    } catch (_) {
      localeId = null;
    }

    setState(() {
      _error = null;
      _recognizedText = '';
      _spokenResponse = '';
      _processing = false;
      _listening = true;
    });

    try {
      await _recognition.listen(
        localeId: localeId,
        onResult: (text, _) {
          if (!mounted) return;
          setState(() => _recognizedText = text);
        },
        onDone: _stopAndProcess,
      );
    } catch (error) {
      if (!mounted) return;
      final message = 'Awaz sunne mein masla hua. Dobara koshish karein.';
      setState(() {
        _listening = false;
        _processing = false;
        _error = '$message ($error)';
        _spokenResponse = message;
      });
      await _speakResponse(message);
    }
  }

  Future<void> _stopAndProcess() async {
    if (!_listening || _processing) return;
    setState(() {
      _listening = false;
      _processing = true;
    });
    await _recognition.stop();
    if (!mounted) return;
    await _processRecognizedText();
  }

  Future<void> _processRecognizedText() async {
    final text = _recognizedText.trim();
    if (text.isEmpty) {
      setState(() {
        _processing = false;
        _error = 'No speech was detected.';
        _spokenResponse = 'Kuch sunai nahi diya. Dobara koshish karein.';
      });
      await _speakResponse(_spokenResponse);
      return;
    }

    setState(() {
      _error = null;
    });

    final outcome = await _assistant.process(text);
    if (!mounted) return;

    final responseParts = <String>[];
    if (outcome.conflict) {
      responseParts.add(
        'Hanafi aur Shafi dono ka hukm mila, Asr ka tareeqa nahi badla.',
      );
    }
    for (final result in outcome.results) {
      responseParts.add(
        _actionResultMessage(
          result.action,
          success: result.success,
          details: result.message,
        ),
      );
    }
    for (final command in outcome.unsupported) {
      responseParts.add('Yeh command samajh nahi aya: $command.');
    }
    if (responseParts.isEmpty) {
      responseParts.add('Samajh nahi aya. Dobara koshish karein.');
    }
    final response = responseParts.join(' ');

    setState(() {
      _processing = false;
      _spokenResponse = response;
    });

    await _speakResponse(response);
  }

  Future<void> _speakResponse(String text) async {
    try {
      await _speechResponse.speak(text);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Awaaz se jawab nahi de sakte: $error';
      });
    }
  }

  String _actionResultMessage(
    VoiceAction action, {
    required bool success,
    required String details,
  }) {
    if (!success) {
      final actionName = switch (action.type) {
        VoiceActionType.setHanafi => 'Asr ka Hanafi tareeqa',
        VoiceActionType.setShafi => 'Asr ka Shafi tareeqa',
        VoiceActionType.increaseVolume ||
        VoiceActionType.decreaseVolume => 'Azan ki awaaz badalna',
        VoiceActionType.setVolume => 'Azan ki awaaz set karna',
        VoiceActionType.enableNotifications ||
        VoiceActionType.disableNotifications => 'Namaz reminders badalna',
        VoiceActionType.enableDua ||
        VoiceActionType.disableDua => 'Azan ke baad dua ki setting badalna',
        VoiceActionType.changeAzanAudio => 'Azan ki recording badalna',
        VoiceActionType.playAzan => 'Azan ki recording chalana',
        VoiceActionType.stopAzan => 'Azan ki recording rokna',
        VoiceActionType.nextPrayer => 'Agli namaz ka waqt maloom karna',
        VoiceActionType.openPrayerSettings => 'Namaz settings kholna',
        VoiceActionType.unsupported => 'Command chalana',
      };
      return '$actionName nahi ho saka: $details.';
    }

    return switch (action.type) {
      VoiceActionType.setHanafi => 'Asr ka Hanafi tareeqa set kar diya.',
      VoiceActionType.setShafi => 'Asr ka Shafi tareeqa set kar diya.',
      VoiceActionType.increaseVolume => 'Azan ki awaaz barha di.',
      VoiceActionType.decreaseVolume => 'Azan ki awaaz kam kar di.',
      VoiceActionType.setVolume =>
        'Azan ki awaaz '
            '${((double.tryParse(action.value ?? '') ?? 0) * 100).round()} feesad kar di.',
      VoiceActionType.enableNotifications => 'Namaz reminders chalu kar diye.',
      VoiceActionType.disableNotifications => 'Namaz reminders band kar diye.',
      VoiceActionType.enableDua => 'Azan ke baad dua chalu kar di.',
      VoiceActionType.disableDua => 'Azan ke baad dua band kar di.',
      VoiceActionType.changeAzanAudio => 'Azan ki recording badal di.',
      VoiceActionType.playAzan => 'Azan ki recording chala di.',
      VoiceActionType.stopAzan => 'Azan ki recording rok di.',
      VoiceActionType.nextPrayer => details,
      VoiceActionType.openPrayerSettings => 'Namaz settings khol di.',
      VoiceActionType.unsupported => 'Command chalaya nahi gaya.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Awaz se madad')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Text(
              _listening
                  ? 'Sun raha hoon...'
                  : _processing
                  ? 'Samajh raha hoon...'
                  : 'Boliye, main sun raha hoon',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Semantics(
              button: true,
              label: _listening ? 'Stop listening' : 'Start speaking',
              child: SizedBox(
                width: double.infinity,
                height: 104,
                child: FilledButton.icon(
                  onPressed: _processing
                      ? null
                      : _listening
                      ? _stopAndProcess
                      : _startListening,
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  icon: Icon(
                    _listening ? Icons.graphic_eq : Icons.mic,
                    size: 36,
                  ),
                  label: Text(
                    _listening
                        ? 'Stop listening'
                        : _processing
                        ? 'Zara rukain...'
                        : 'Start speaking',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                'Yeh bol kar dekhein',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 12),
            const _ExampleCommand('Shafi ko Hanafi kar do'),
            const _ExampleCommand('Volume barha do'),
            const _ExampleCommand('Azan dua on kar do'),
            if (_listening || _processing) ...[
              const SizedBox(height: 20),
              const LinearProgressIndicator(),
            ],
            if (_recognizedText.isNotEmpty)
              _InfoCard(
                title: 'Aap ne kaha',
                text: _recognizedText,
                icon: Icons.record_voice_over_outlined,
              ),
            if (_spokenResponse.isNotEmpty) ...[
              const SizedBox(height: 12),
              _InfoCard(
                title: 'Jawab',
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
    );
  }
}

class _ExampleCommand extends StatelessWidget {
  const _ExampleCommand(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const Icon(Icons.format_quote),
        title: Text(
          text,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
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
