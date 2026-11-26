import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../core/app_settings.dart';
import '../prayer_times/prayer_calculator.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({required this.settings, required this.now, super.key});

  final AppSettings settings;
  final DateTime now;

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final List<String> _messages = [];
  bool _listening = false;

  Future<void> _listen() async {
    final available = await _speech.initialize(
      onError: (error) {
        if (mounted) {
          setState(() {
            _messages.add('Speech error: ${error.errorMsg}');
            _listening = false;
          });
        }
      },
    );
    if (!available) {
      setState(
        () => _messages.add('Voice input is unavailable on this device.'),
      );
      return;
    }
    setState(() => _listening = true);
    await _speech.listen(
      localeId: 'en_US',
      onResult: (result) {
        if (result.finalResult) {
          setState(() => _listening = false);
          _process(result.recognizedWords);
        }
      },
    );
  }

  Future<void> _process(String command) async {
    final text = command.toLowerCase();
    String response;

    if (text.contains('enable') && text.contains('adhan')) {
      await widget.settings.setAdhanEnabled(true);
      response = 'Adhan enabled.';
    } else if (text.contains('disable') && text.contains('adhan')) {
      await widget.settings.setAdhanEnabled(false);
      response = 'Adhan disabled.';
    } else if (text.contains('enable') && text.contains('dua')) {
      await widget.settings.setDuaEnabled(true);
      response = 'Dua after Adhan enabled.';
    } else if (text.contains('disable') && text.contains('dua')) {
      await widget.settings.setDuaEnabled(false);
      response = 'Dua after Adhan disabled.';
    } else if (text.contains('complete') && text.contains('adhan')) {
      await widget.settings.setAdhanMode('complete');
      response = 'Complete Adhan selected.';
    } else if (text.contains('first two') || text.contains('دو لائن')) {
      await widget.settings.setAdhanMode('short');
      response = 'First two lines selected.';
    } else if (text.contains('next prayer')) {
      final responseText = _nextPrayerText();
      response = responseText;
    } else if (text.contains('10 minutes') && text.contains('fajr')) {
      await widget.settings.setReminderMinutes(10);
      response = 'Fajr reminder set to 10 minutes before prayer.';
    } else {
      response = 'Command not recognized. Try: enable Adhan, disable Dua, or show my next prayer time.';
    }

    setState(() => _messages.addAll(['You: $command', 'Assistant: $response']));
    await _tts.stop();
    await _tts.speak(response);
  }

  String _nextPrayerText() {
    if (widget.settings.latitude == null || widget.settings.longitude == null) {
      return 'Set your location first.';
    }
    var schedule = PrayerCalculator.calculate(
      latitude: widget.settings.latitude!,
      longitude: widget.settings.longitude!,
      date: widget.now,
      method: widget.settings.calculationMethod,
      hanafiAsr: widget.settings.hanafiAsr,
      adjustments: widget.settings.adjustments,
    );
    if (widget.settings.jamaatMode) {
      schedule = PrayerCalculator.applyJamaatTimes(
        schedule: schedule,
        jamaatTimes: widget.settings.jamaatTimes,
      );
    }
    final next = schedule.nextPrayerAfter(widget.now);
    if (next == null) return 'There are no more prayers today.';
    final hour = next.time.hour > 12
        ? next.time.hour - 12
        : (next.time.hour == 0 ? 12 : next.time.hour);
    final suffix = next.time.hour >= 12 ? 'PM' : 'AM';
    return 'Your next prayer is ${next.name} at $hour:${next.time.minute.toString().padLeft(2, '0')} $suffix.';
  }

  @override
  void dispose() {
    _speech.stop();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Assistant')),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                final isUser = message.startsWith('You:');
                return Align(
                  alignment: isUser
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    constraints: const BoxConstraints(maxWidth: 300),
                    decoration: BoxDecoration(
                      color: isUser
                          ? Theme.of(context).colorScheme.primaryContainer
                          : Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(message),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: FloatingActionButton.large(
              onPressed: _listening ? null : _listen,
              child: Icon(_listening ? Icons.graphic_eq : Icons.mic),
            ),
          ),
        ],
      ),
    );
  }
}
