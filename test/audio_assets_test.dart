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
    expect(AdhanAudioCatalog.twoLines, hasLength(2));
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
