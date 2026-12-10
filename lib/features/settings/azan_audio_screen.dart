import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/adhan_audio_catalog.dart';
import '../../core/app_settings.dart';
import 'dua_after_screen.dart';

class AzanAudioScreen extends StatefulWidget {
  const AzanAudioScreen({
    required this.settings,
    required this.onSettingsChanged,
    super.key,
  });

  final AppSettings settings;
  final Future<void> Function() onSettingsChanged;

  @override
  State<AzanAudioScreen> createState() => _AzanAudioScreenState();
}

class _AzanAudioScreenState extends State<AzanAudioScreen> {
  static const _duaAsset = 'lib/assets/Audios/Dua After Azan.mp3';

  final AudioPlayer _player = AudioPlayer();
  String? _previewAsset;
  String? _pendingMode;
  double? _volumeDraft;

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _updateSettings(Future<void> Function() update) async {
    await update();
    await widget.onSettingsChanged();
  }

  Future<void> _togglePreview(
    String assetPath, {
    bool useAdhanVolume = true,
  }) async {
    try {
      if (_player.playing && _previewAsset == assetPath) {
        await _player.pause();
        return;
      }

      if (_previewAsset != assetPath) {
        await _player.stop();
        await _player.setAsset(assetPath);
        _previewAsset = assetPath;
      } else if (_player.processingState == ProcessingState.completed) {
        await _player.seek(Duration.zero);
      }
      await _player.setVolume(
        useAdhanVolume ? _volumeDraft ?? widget.settings.adhanVolume : 1,
      );
      await _player.play();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not play the audio preview: $error')),
      );
    }
  }

  Future<void> _setMode(String value) async {
    if (widget.settings.adhanMode == value || _pendingMode == value) return;
    _pendingMode = value;
    try {
      await _player.stop();
      _previewAsset = null;
      await _updateSettings(() => widget.settings.setAdhanMode(value));
    } finally {
      _pendingMode = null;
    }
  }

  Future<void> _setSelectedAudio(String assetPath) async {
    await _updateSettings(() => widget.settings.setAdhanAudio(assetPath));
  }

  Future<void> _updatePreviewVolume(double value) async {
    try {
      await _player.setVolume(value);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update preview volume: $error')),
      );
    }
  }

  Future<void> _saveVolume(double value) async {
    try {
      await widget.settings.setAdhanVolume(value);
      await widget.onSettingsChanged();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save Adhan volume: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _volumeDraft = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.settings,
      builder: (context, _) {
        final theme = Theme.of(context);
        final audios = AdhanAudioCatalog.forMode(widget.settings.adhanMode);
        return Scaffold(
          appBar: AppBar(title: const Text('Adhan Audio')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _volumeCard(context),
              const SizedBox(height: 12),
              _formatCard(context),
              const SizedBox(height: 12),
              Card(
                child: SwitchListTile(
                  secondary: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Automatic Adhan'),
                  subtitle: Text(
                    widget.settings.adhanEnabled
                        ? 'Play at configured prayer times'
                        : 'Automatic playback is off',
                  ),
                  value: widget.settings.adhanEnabled,
                  onChanged: (value) => _updateSettings(
                    () => widget.settings.setAdhanEnabled(value),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              "Azan Mu'adhin",
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            '${audios.length} Presets',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    for (var index = 0; index < audios.length; index++) ...[
                      _audioTile(context, audios[index]),
                      if (index < audios.length - 1)
                        const Divider(height: 1, indent: 64),
                    ],
                    const SizedBox(height: 8),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.menu_book_outlined),
                      ),
                      title: const Text('Dua After Azan'),
                      subtitle: const Text('Dua After Azan.mp3'),
                      trailing: IconButton.filledTonal(
                        tooltip: 'Preview Dua',
                        onPressed: () =>
                            _togglePreview(_duaAsset, useAdhanVolume: false),
                        icon: _previewButtonIcon(_duaAsset),
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (context) => DuaAfterScreen(
                            settings: widget.settings,
                            onSettingsChanged: widget.onSettingsChanged,
                          ),
                        ),
                      ),
                    ),
                    SwitchListTile(
                      secondary: const Icon(Icons.play_circle_outline),
                      title: const Text('Play Dua after Adhan'),
                      value: widget.settings.duaEnabled,
                      onChanged: (value) => _updateSettings(
                        () => widget.settings.setDuaEnabled(value),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _volumeCard(BuildContext context) {
    final theme = Theme.of(context);
    final volume = _volumeDraft ?? widget.settings.adhanVolume;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Playback Volume',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '${(volume * 100).round()}%',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                const Icon(Icons.volume_down_rounded, size: 19),
                Expanded(
                  child: Slider(
                    value: volume,
                    onChanged: (value) {
                      setState(() => _volumeDraft = value);
                      if (_previewAsset != null) {
                        unawaited(_updatePreviewVolume(value));
                      }
                    },
                    onChangeEnd: _saveVolume,
                  ),
                ),
                const Icon(Icons.volume_up_rounded, size: 19),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _formatCard(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recitation Format',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            RadioGroup<String>(
              groupValue: widget.settings.adhanMode,
              onChanged: (value) {
                if (value != null) _setMode(value);
              },
              child: Row(
                children: [
                  Expanded(
                    child: _formatOption(
                      context,
                      value: 'complete',
                      title: 'Complete Azan',
                      subtitle: 'Full call',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _formatOption(
                      context,
                      value: 'short',
                      title: '2 Lines',
                      subtitle: 'First two lines',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _formatOption(
    BuildContext context, {
    required String value,
    required String title,
    required String subtitle,
  }) {
    final selected = widget.settings.adhanMode == value;
    final theme = Theme.of(context);
    return Card(
      color: selected ? theme.colorScheme.primaryContainer : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _setMode(value),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Row(
            children: [
              Radio<String>(value: value),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _audioTile(BuildContext context, AdhanAudioOption audio) {
    final theme = Theme.of(context);
    final selected = widget.settings.adhanAudio == audio.assetPath;
    return StreamBuilder<PlayerState>(
      stream: _player.playerStateStream,
      builder: (context, snapshot) {
        final playing =
            snapshot.data?.playing == true && _previewAsset == audio.assetPath;
        return ListTile(
          selected: selected,
          selectedTileColor: theme.colorScheme.primaryContainer,
          leading: CircleAvatar(
            backgroundColor: selected
                ? theme.colorScheme.primary
                : theme.colorScheme.surfaceContainerHighest,
            child: Icon(
              Icons.graphic_eq_rounded,
              color: selected
                  ? theme.colorScheme.onPrimary
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
          title: Text(audio.label),
          subtitle: Text(selected ? 'Selected' : 'Tap to select'),
          onTap: () => _setSelectedAudio(audio.assetPath),
          trailing: IconButton.filledTonal(
            tooltip: playing ? 'Pause preview' : 'Play preview',
            onPressed: () => _togglePreview(audio.assetPath),
            icon: Icon(
              playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
            ),
          ),
        );
      },
    );
  }

  Widget _previewButtonIcon(String assetPath) {
    return StreamBuilder<PlayerState>(
      stream: _player.playerStateStream,
      builder: (context, snapshot) {
        final playing =
            snapshot.data?.playing == true && _previewAsset == assetPath;
        return Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded);
      },
    );
  }
}
