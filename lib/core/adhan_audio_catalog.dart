class AdhanAudioOption {
  const AdhanAudioOption({
    required this.assetPath,
    required this.resourceName,
    required this.label,
    required this.mode,
  });

  final String assetPath;
  final String resourceName;
  final String label;
  final String mode;
}

class AdhanAudioCatalog {
  AdhanAudioCatalog._();

  static const complete = [
    AdhanAudioOption(
      assetPath: 'lib/assets/Audios/al-aqsa-azan_complete.mp3',
      resourceName: 'al_aqsa_azan_complete',
      label: 'Al-Aqsa Azan',
      mode: 'complete',
    ),
    AdhanAudioOption(
      assetPath: 'lib/assets/Audios/faisal-masjid-azan_complete.mp3',
      resourceName: 'faisal_masjid_azan_complete',
      label: 'Faisal Masjid Azan',
      mode: 'complete',
    ),
    AdhanAudioOption(
      assetPath: 'lib/assets/Audios/makkah-azaan_complete.mp3',
      resourceName: 'makkah_azaan_complete',
      label: 'Makkah Azaan',
      mode: 'complete',
    ),
    AdhanAudioOption(
      assetPath: 'lib/assets/Audios/Azan Madina Complte.mp3',
      resourceName: 'azan_madina_complete',
      label: 'Madina Azan',
      mode: 'complete',
    ),
  ];

  static const twoLines = [
    AdhanAudioOption(
      assetPath: 'lib/assets/Audios/al-aqsa-azan_2 lines.mp3',
      resourceName: 'al_aqsa_azan_two_lines',
      label: 'Al-Aqsa Azan',
      mode: 'short',
    ),
    AdhanAudioOption(
      assetPath: 'lib/assets/Audios/makkah-azaan_2 lines.mp3',
      resourceName: 'makkah_azaan_two_lines',
      label: 'Makkah Azaan',
      mode: 'short',
    ),
    AdhanAudioOption(
      assetPath: 'lib/assets/Audios/makkah-azaan2_complete.mp3',
      resourceName: 'makkah_azaan2_complete',
      label: 'Makkah Azaan 2',
      mode: 'short',
    ),
    AdhanAudioOption(
      assetPath: 'lib/assets/Audios/azan-madina-2 lines.mp3',
      resourceName: 'azan_madina_two_lines',
      label: 'Madina Azan',
      mode: 'short',
    ),
  ];

  static const all = [...complete, ...twoLines];

  static List<AdhanAudioOption> forMode(String mode) =>
      mode == 'short' ? twoLines : complete;

  static AdhanAudioOption? findByAssetPath(String? assetPath) {
    for (final option in all) {
      if (option.assetPath == assetPath) return option;
    }
    return null;
  }
}
