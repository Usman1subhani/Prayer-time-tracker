import 'package:azan_app/features/assistant/assistant_screen.dart';
import 'package:azan_app/core/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('assistant shows the accessible microphone interface', (
    tester,
  ) async {
    final settings = await AppSettings.load();
    await tester.pumpWidget(
      MaterialApp(
        home: AssistantScreen(
          settings: settings,
          onOpenSettings: () {},
          onSettingsChanged: () async {},
        ),
      ),
    );

    expect(find.text('Subhani Voice Assistant'), findsOneWidget);
    expect(find.byIcon(Icons.mic), findsOneWidget);
    expect(find.text('Press the microphone and speak'), findsOneWidget);
  });
}
