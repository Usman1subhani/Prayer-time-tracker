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

  test('understands a likely Urdu speech-recognition misspelling', () {
    final result = parser.parse('jaati ko han ji kar do');

    expect(result.unsupported, isEmpty);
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

  test('parses Urdu commands separated by the Urdu word for and', () {
    final result = parser.parse('حجم بڑھا دو اور اذان کے بعد دعا بند کر دو');

    expect(result.unsupported, isEmpty);
    expect(result.actions, hasLength(2));
    expect(result.actions[0].type, VoiceActionType.increaseVolume);
    expect(result.actions[1].type, VoiceActionType.disableDua);
  });

  test('sets volume from a natural percentage request', () {
    final result = parser.parse('Set volume to 50');

    expect(result.unsupported, isEmpty);
    expect(result.actions.single.type, VoiceActionType.setVolume);
    expect(result.actions.single.value, '0.50');
  });

  test('understands Urdu phrases for the two-line Adhan format', () {
    final result = parser.parse('Do lines wali Azan select kar do');

    expect(result.unsupported, isEmpty);
    expect(result.actions.single.type, VoiceActionType.setAdhanMode);
    expect(result.actions.single.value, 'short');
  });

  test('recognizes nested Adhan audio navigation as ordered actions', () {
    final result = parser.parse(
      'Open Settings, open Azan Audios, select Two-Line Azan',
    );

    expect(result.unsupported, isEmpty);
    expect(result.actions.map((action) => action.type), [
      VoiceActionType.openPrayerSettings,
      VoiceActionType.openAzanAudio,
      VoiceActionType.setAdhanMode,
    ]);
  });

  test('maps real calculation methods and app destinations', () {
    final result = parser.parse('Go to Qibla and set calculation to Karachi');

    expect(result.unsupported, isEmpty);
    expect(result.actions.map((action) => action.type), [
      VoiceActionType.openQibla,
      VoiceActionType.setCalculationMethod,
    ]);
    expect(result.actions.last.value, 'karachi');
  });

  test('recognizes location tasks and nested Dua sections', () {
    final location = parser.parse('Set location to Islamabad');
    final dua = parser.parse('Show the Urdu meaning of Dua after Azan');

    expect(location.actions.single.type, VoiceActionType.setLocation);
    expect(location.actions.single.value, 'islamabad');
    expect(dua.actions.single.type, VoiceActionType.openDuaAfterAzan);
    expect(dua.actions.single.value, 'Meaning');
  });

  test('keeps unavailable Quran requests unsupported', () {
    final result = parser.parse('Play Quran for me');

    expect(result.actions, isEmpty);
    expect(result.unsupported, ['play quran for me']);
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
