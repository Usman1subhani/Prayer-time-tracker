import 'package:azan_app/features/assistant/assistant_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('assistant clearly shows that the feature is coming soon', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AssistantScreen()));

    expect(find.text('Coming soon'), findsOneWidget);
    expect(find.textContaining('For now, manage Adhan'), findsOneWidget);
    expect(find.byIcon(Icons.mic), findsNothing);
  });
}
