import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/app_settings.dart';
import '../../core/dua_content.dart';

class DuaAfterScreen extends StatefulWidget {
  const DuaAfterScreen({
    required this.settings,
    required this.onSettingsChanged,
    this.initialSection = 'All',
    this.autoplay = false,
    super.key,
  });

  final AppSettings settings;
  final Future<void> Function() onSettingsChanged;
  final String initialSection;
  final bool autoplay;

  @override
  State<DuaAfterScreen> createState() => _DuaAfterScreenState();
}

class _DuaAfterScreenState extends State<DuaAfterScreen> {
  static const _audioAsset = 'lib/assets/Audios/Dua After Azan.mp3';
  static const _transliteration =
      'Allāhumma rabba hādhihi-d-da‘wati-t-tāmmah, '
      'waṣ-ṣalāti-l-qā’imah, āti Muḥammadan al-wasīlata '
      'wa-l-faḍīlah, wab‘ath-hu maqāman maḥmūdan alladhī '
      'wa‘adtah. Innaka lā tukhlifu-l-mī‘ād.';
  static const _english =
      'O Allah, Lord of this perfect call and the prayer about to begin, '
      'grant Muhammad the means of access and virtue, and raise him to the '
      'praiseworthy station You promised him.';
  static const _urdu =
      'اے اللہ! اس مکمل پکار اور قائم ہونے والی نماز کے رب، '
      'محمد ﷺ کو وسیلہ اور فضیلت عطا فرما اور انہیں اس مقامِ محمود پر '
      'فائز فرما جس کا تو نے وعدہ فرمایا ہے۔';

  final AudioPlayer _player = AudioPlayer();
  String _selectedText = 'All';
  Duration? _duration;
  bool _assetLoaded = false;
  String? _playbackError;

  @override
  void initState() {
    super.initState();
    _selectedText = widget.initialSection;
    if (widget.autoplay) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_togglePlayback());
      });
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _togglePlayback() async {
    try {
      if (_player.playing) {
        await _player.pause();
        return;
      }

      if (!_assetLoaded) {
        _duration = await _player.setAsset(_audioAsset);
        _assetLoaded = true;
      }
      if (_player.processingState == ProcessingState.completed) {
        await _player.seek(Duration.zero);
      }
      setState(() => _playbackError = null);
      await _player.play();
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _playbackError = 'Could not play the Dua recording: $error',
      );
    }
  }

  Future<void> _copyDua() async {
    await Clipboard.setData(const ClipboardData(text: DuaContent.arabic));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Dua copied to clipboard.')));
  }

  Future<void> _setDuaEnabled(bool value) async {
    await widget.settings.setDuaEnabled(value);
    await widget.onSettingsChanged();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: widget.settings,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Dua After Adhan'),
          actions: [
            IconButton(
              tooltip: 'Copy Arabic Dua',
              onPressed: _copyDua,
              icon: const Icon(Icons.copy_outlined),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Card(
              color: theme.colorScheme.primaryContainer,
              child: const ListTile(
                leading: Icon(Icons.auto_awesome_outlined),
                title: Text('Sunnah after the Adhan'),
                subtitle: Text(
                  'Recommended to recite after the call to prayer.',
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.menu_book_outlined,
                          color: theme.colorScheme.secondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Sahih al-Bukhari 614',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          'Hadith',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'The Prophet ﷺ said that whoever says this supplication '
                      'after hearing the Adhan will be granted his intercession.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 'All', label: Text('All')),
                ButtonSegment(value: 'Arabic', label: Text('Arabic')),
                ButtonSegment(value: 'Phonetic', label: Text('Phonetic')),
                ButtonSegment(value: 'Meaning', label: Text('Meaning')),
              ],
              selected: {_selectedText},
              onSelectionChanged: (value) =>
                  setState(() => _selectedText = value.first),
            ),
            const SizedBox(height: 14),
            if (_selectedText == 'All' || _selectedText == 'Arabic')
              _textCard(
                context,
                title: 'Dua',
                child: Text(
                  DuaContent.arabic,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    height: 2,
                    color: theme.colorScheme.secondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            if (_selectedText == 'All' || _selectedText == 'Phonetic')
              _textCard(
                context,
                title: 'Pronunciation guide',
                child: Text(
                  _transliteration,
                  style: theme.textTheme.bodyLarge?.copyWith(height: 1.65),
                ),
              ),
            if (_selectedText == 'All' || _selectedText == 'Meaning') ...[
              _textCard(
                context,
                title: 'English meaning',
                child: Text(
                  _english,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
                ),
              ),
              _textCard(
                context,
                title: 'Urdu meaning',
                child: Text(
                  _urdu,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.8),
                ),
              ),
            ],
            const SizedBox(height: 14),
            _audioCard(context),
            const SizedBox(height: 14),
            Card(
              child: SwitchListTile(
                secondary: const Icon(Icons.notifications_active_outlined),
                title: const Text('Automatic playback after Adhan'),
                subtitle: const Text(
                  'Play this recording after the Adhan finishes.',
                ),
                value: widget.settings.duaEnabled,
                onChanged: _setDuaEnabled,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _textCard(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title.toUpperCase(),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(width: double.infinity, child: child),
            ],
          ),
        ),
      ),
    );
  }

  Widget _audioCard(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Icon(
                    Icons.graphic_eq_rounded,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dua recitation',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Included audio recording',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                StreamBuilder<PlayerState>(
                  stream: _player.playerStateStream,
                  builder: (context, snapshot) {
                    final playing = snapshot.data?.playing ?? false;
                    return IconButton.filled(
                      tooltip: playing ? 'Pause' : 'Play recitation',
                      onPressed: _togglePlayback,
                      icon: Icon(
                        playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                      ),
                    );
                  },
                ),
              ],
            ),
            if (_duration != null) ...[
              const SizedBox(height: 8),
              StreamBuilder<Duration>(
                stream: _player.positionStream,
                builder: (context, snapshot) {
                  final position = snapshot.data ?? Duration.zero;
                  final max = _duration!.inMilliseconds;
                  return Row(
                    children: [
                      Text(
                        _formatDuration(position),
                        style: theme.textTheme.labelSmall,
                      ),
                      Expanded(
                        child: Slider(
                          min: 0,
                          max: max > 0 ? max.toDouble() : 1,
                          value: position.inMilliseconds
                              .clamp(0, max > 0 ? max : 1)
                              .toDouble(),
                          onChanged: (value) => _player.seek(
                            Duration(milliseconds: value.round()),
                          ),
                        ),
                      ),
                      Text(
                        _formatDuration(_duration!),
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  );
                },
              ),
            ],
            if (_playbackError != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  _playbackError!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
