import 'package:azan_app/core/app_settings.dart';
import 'package:azan_app/features/onboarding/onboarding_screen.dart';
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

  testWidgets('missing location highlights the location card on continue', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final settings = await AppSettings.load();
    await tester.pumpWidget(
      MaterialApp(home: OnboardingScreen(settings: settings)),
    );

    await tester.tap(find.text('BEGIN YOUR JOURNEY'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUE'));
    await tester.pumpAndSettle();

    expect(find.text('Set Your Sacred Rhythm'), findsOneWidget);
    final continueButton = find.textContaining('COMPLETE SETUP & ENTER');
    for (
      var attempt = 0;
      attempt < 5 && continueButton.evaluate().isEmpty;
      attempt++
    ) {
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
    }
    expect(continueButton, findsOneWidget);
    await tester.tap(continueButton);
    await tester.pump();

    expect(
      find.text('Choose your location to calculate prayer times.'),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('onboarding-location-action')),
      findsOneWidget,
    );

    final card = tester.widget<Container>(
      find.byKey(const ValueKey('onboarding-location-card')),
    );
    final initialBorderColor =
        (card.decoration! as BoxDecoration).border!.top.color;

    await tester.pump(const Duration(milliseconds: 125));

    final pulsingCard = tester.widget<Container>(
      find.byKey(const ValueKey('onboarding-location-card')),
    );
    final pulsingBorderColor =
        (pulsingCard.decoration! as BoxDecoration).border!.top.color;
    expect(pulsingBorderColor, isNot(initialBorderColor));
  });

  testWidgets('onboarding photo spans the full available screen width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final settings = await AppSettings.load();
    await tester.pumpWidget(
      MaterialApp(home: OnboardingScreen(settings: settings)),
    );

    await tester.tap(find.text('BEGIN YOUR JOURNEY'));
    await tester.pumpAndSettle();

    expect(find.text('Never Miss a Moment of Devotion'), findsOneWidget);
    final banner = find.byKey(const ValueKey('onboarding-mosque-banner'));
    expect(
      tester.getSize(banner).width,
      tester.getSize(find.byType(PageView)).width,
    );
  });
}
