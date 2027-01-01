import 'package:azan_app/core/app_settings.dart';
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
        onOpenSettings: () {},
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
}
