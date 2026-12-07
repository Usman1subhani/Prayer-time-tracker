import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:azan_app/core/adhan_audio_catalog.dart';

void main() {
  testWidgets('bundled prayer audio is available without a network', (
    tester,
  ) async {
    final assets = [
      ...AdhanAudioCatalog.all.map((audio) => audio.assetPath),
      'lib/assets/Audios/Dua After Azan.mp3',
    ];

    for (final asset in assets) {
      final audio = await rootBundle.load(asset);
      expect(audio.lengthInBytes, greaterThan(0), reason: asset);
    }
  });

  test('Adhan audio options match their format groups', () {
    expect(AdhanAudioCatalog.complete, hasLength(4));
    expect(AdhanAudioCatalog.twoLines, hasLength(4));
    expect(
      AdhanAudioCatalog.twoLines.map((audio) => audio.assetPath),
      containsAll([
        'lib/assets/Audios/al-aqsa-azan_2 lines.mp3',
        'lib/assets/Audios/makkah-azaan2_complete.mp3',
        'lib/assets/Audios/makkah-azaan_2 lines.mp3',
        'lib/assets/Audios/azan-madina-2 lines.mp3',
      ]),
    );
    expect(
      AdhanAudioCatalog.findByAssetPath(
        'lib/assets/Audios/Azan Madina Complte.mp3',
      )?.resourceName,
      'azan_madina_complete',
    );
    expect(
      AdhanAudioCatalog.findByAssetPath(
        'lib/assets/Audios/azan-madina-2 lines.mp3',
      )?.resourceName,
      'azan_madina_two_lines',
    );
    expect(
      AdhanAudioCatalog.all.map((audio) => audio.resourceName).toSet(),
      hasLength(AdhanAudioCatalog.all.length),
    );
    expect(
      AdhanAudioCatalog.all.every(
        (audio) =>
            !audio.label.toLowerCase().contains('complete') &&
            !audio.label.toLowerCase().contains('2 lines'),
      ),
      isTrue,
    );
    expect(
      AdhanAudioCatalog.complete.every((audio) => audio.mode == 'complete'),
      isTrue,
    );
    expect(
      AdhanAudioCatalog.twoLines.every((audio) => audio.mode == 'short'),
      isTrue,
    );
  });
}
