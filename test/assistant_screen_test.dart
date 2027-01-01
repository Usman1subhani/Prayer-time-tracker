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

  testWidgets('assistant shows a simple voice interface with examples', (
    tester,
  ) async {
    final settings = await AppSettings.load();
    await tester.pumpWidget(
      MaterialApp(
        home: AssistantScreen(
          settings: settings,
          onNavigate: (_) async {},
          onSettingsChanged: () async {},
        ),
      ),
    );

    expect(find.text('Awaz se madad'), findsOneWidget);
    expect(find.text('Start speaking'), findsOneWidget);
    expect(find.text('Shafi ko Hanafi kar do'), findsOneWidget);
    expect(
      find.text('Volume barha do aur Azan ke baad dua band kar do'),
      findsOneWidget,
    );
    expect(find.text('Agli namaz ka waqt batao'), findsOneWidget);
  });
}
