import 'package:azan_app/features/assistant/command_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const parser = CommandParser();

  test('parses Roman Urdu Hanafi command', () {
    final result = parser.parse('Hanafi select kar do');
    expect(result.actions, hasLength(1));
    expect(result.actions.first.type, VoiceActionType.setHanafi);
  });

  test('understands changing Shafi to Hanafi as one action', () {
    final result = parser.parse('Shafi ko Hanafi kar do');
    expect(result.conflict, isFalse);
    expect(result.actions, hasLength(1));
    expect(result.actions.single.type, VoiceActionType.setHanafi);
  });

  test('parses Urdu Shafi command', () {
    final result = parser.parse('شافعی کر دو');
    expect(result.actions, hasLength(1));
    expect(result.actions.first.type, VoiceActionType.setShafi);
  });

  test('parses relative volume commands', () {
    expect(
      parser.parse('Volume barha do').actions.first.type,
      VoiceActionType.increaseVolume,
    );
    expect(
      parser.parse('Awaaz kam karo').actions.first.type,
      VoiceActionType.decreaseVolume,
    );
  });

  test('parses enabling Dua after Azan', () {
    final result = parser.parse('Azan dua on kar do');
    expect(result.actions, hasLength(1));
    expect(result.actions.single.type, VoiceActionType.enableDua);
  });

  test('parses set volume percentage', () {
    final result = parser.parse('Volume 50 percent kar do');
    expect(result.actions.first.type, VoiceActionType.setVolume);
    expect(result.actions.first.value, '0.50');
  });

  test('parses three commands in one sentence', () {
    final result = parser.parse(
      'Volume barha do, Hanafi select kar do aur notifications on kar do',
    );
    expect(result.actions, hasLength(3));
  });

  test('preserves repeated commands as separate actions', () {
    final result = parser.parse('Volume barha do aur volume barha do');

    expect(result.actions, hasLength(2));
    expect(
      result.actions.every(
        (action) => action.type == VoiceActionType.increaseVolume,
      ),
      isTrue,
    );
  });

  test('detects conflicting madhab commands', () {
    final result = parser.parse('Hanafi select kar do aur Shafi select kar do');
    expect(result.conflict, isTrue);
    expect(result.actions, isEmpty);
  });

  test('reports unsupported commands', () {
    final result = parser.parse('Mujhe weather batao');
    expect(result.actions, isEmpty);
    expect(result.unsupported, isNotEmpty);
  });
}
