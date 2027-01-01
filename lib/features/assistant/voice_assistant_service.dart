import '../../core/app_settings.dart';
import 'command_executor.dart';
import 'command_parser.dart';

class VoiceAssistantOutcome {
  const VoiceAssistantOutcome({
    required this.results,
    required this.unsupported,
    required this.conflict,
  });

  final List<VoiceActionResult> results;
  final List<String> unsupported;
  final bool conflict;
}

class VoiceAssistantService {
  VoiceAssistantService({
    required AppSettings settings,
    required Future<void> Function(VoiceAction action) onNavigate,
    required Future<void> Function() onSettingsChanged,
  }) : executor = CommandExecutor(
         settings: settings,
         onNavigate: onNavigate,
         onSettingsChanged: onSettingsChanged,
       );

  final CommandParser parser = const CommandParser();
  final CommandExecutor executor;

  Future<VoiceAssistantOutcome> process(String text) async {
    final parsed = parser.parse(text);
    final results = await executor.execute(parsed.actions);
    return VoiceAssistantOutcome(
      results: results,
      unsupported: parsed.unsupported,
      conflict: parsed.conflict,
    );
  }

  Future<void> dispose() => executor.dispose();
}
