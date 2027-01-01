import 'package:azan_app/core/app_settings.dart';
import 'package:azan_app/features/assistant/command_parser.dart';
import 'package:azan_app/features/assistant/voice_assistant_service.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test(
    'runs supported commands in order and reports unsupported commands',
    () async {
      final settings = await AppSettings.load();
      var changedSettingsCount = 0;
      final assistant = VoiceAssistantService(
        settings: settings,
        onNavigate: (_) async {},
        onSettingsChanged: () async {
          changedSettingsCount++;
        },
      );
      addTearDown(assistant.dispose);

      final outcome = await assistant.process(
        'Volume kam karo aur volume kam karo aur Azan dua off kar do aur camera kholo',
      );

      expect(outcome.results, hasLength(3));
      expect(outcome.results.every((result) => result.success), isTrue);
      expect(outcome.unsupported, ['camera kholo']);
      expect(settings.adhanVolume, closeTo(0.8, 0.001));
      expect(settings.duaEnabled, isFalse);
      expect(changedSettingsCount, 3);
    },
  );

  test('navigates into Adhan Audio and applies nested selections', () async {
    final settings = await AppSettings.load();
    final navigations = <VoiceActionType>[];
    final assistant = VoiceAssistantService(
      settings: settings,
      onNavigate: (action) async {
        navigations.add(action.type);
      },
      onSettingsChanged: () async {},
    );
    addTearDown(assistant.dispose);

    final outcome = await assistant.process(
      'Open Settings, open Azan Audios, select Two-Line Azan, select Makkah Azan',
    );

    expect(outcome.results, hasLength(4));
    expect(outcome.results.every((result) => result.success), isTrue);
    expect(navigations, [
      VoiceActionType.openPrayerSettings,
      VoiceActionType.openAzanAudio,
    ]);
    expect(settings.adhanMode, 'short');
    expect(settings.adhanAudio, 'lib/assets/Audios/makkah-azaan_2 lines.mp3');
  });

  test(
    'updates prayer rules and calculation authority before confirming',
    () async {
      final settings = await AppSettings.load();
      final assistant = VoiceAssistantService(
        settings: settings,
        onNavigate: (_) async {},
        onSettingsChanged: () async {},
      );
      addTearDown(assistant.dispose);

      final hanafi = await assistant.process('Shafi ko Hanafi kar do');
      expect(hanafi.results.single.success, isTrue);
      expect(settings.hanafiAsr, isTrue);

      final shafi = await assistant.process('Hanafi ko Shafi kar do');
      expect(shafi.results.single.success, isTrue);
      expect(settings.hanafiAsr, isFalse);

      final method = await assistant.process(
        'Set calculation method to Karachi',
      );
      expect(method.results.single.success, isTrue);
      expect(settings.calculationMethod, 'karachi');
    },
  );
}
