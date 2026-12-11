import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/adhan_audio_catalog.dart';
import '../../core/app_settings.dart';
import '../../core/notification_service.dart';
import '../prayer_times/prayer_calculator.dart';
import 'azan_audio_screen.dart';
import 'dua_after_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    required this.settings,
    required this.onChangeLocation,
    super.key,
  });

  final AppSettings settings;
  final VoidCallback onChangeLocation;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static final Uri _playStoreUri = Uri.parse(
    'https://play.google.com/store/apps/details?id=com.usman1subhani.subhani',
  );
  static final Uri _privacyPolicyUri = Uri.parse(
    'https://prayertimesite.netlify.app',
  );
  late final Future<PackageInfo> _packageInfo;

  @override
  void initState() {
    super.initState();
    _packageInfo = PackageInfo.fromPlatform();
  }

  Future<void> _requestNotificationPermissions() async {
    await Permission.notification.request();
  }

  Future<void> _openLink(Uri uri) async {
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        _showMessage('Could not open the link.');
      }
    } on PlatformException catch (error) {
      _showMessage(
        'Could not open the link: ${error.message ?? 'Unknown error'}',
      );
    }
  }

  Future<void> _shareApp() async {
    try {
      final result = await SharePlus.instance.share(
        ShareParams(text: 'Try Azan Plus Dua for prayer times: $_playStoreUri'),
      );
      if (result.status == ShareResultStatus.unavailable) {
        _showMessage('Sharing is unavailable on this device.');
      }
    } on PlatformException catch (error) {
      _showMessage(
        'Could not share the app: ${error.message ?? 'Unknown error'}',
      );
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _scheduleNotifications() async {
    if (!widget.settings.notificationsEnabled ||
        widget.settings.latitude == null ||
        widget.settings.longitude == null) {
      await NotificationService.cancelAll();
      return;
    }
    final latitude = widget.settings.latitude!;
    final longitude = widget.settings.longitude!;
    final locationNow = PrayerCalculator.timeAtLocation(
      time: DateTime.now(),
      latitude: latitude,
      longitude: longitude,
    );
    final schedules = PrayerCalculator.calculateRange(
      latitude: latitude,
      longitude: longitude,
      startDate: locationNow,
      days: 30,
      method: widget.settings.calculationMethod,
      hanafiAsr: widget.settings.hanafiAsr,
      adjustments: widget.settings.adjustments,
      jamaatMode: widget.settings.jamaatMode,
      jamaatTimes: widget.settings.jamaatTimes,
    );
    await NotificationService.schedulePrayerNotifications(
      schedules: schedules,
      reminderMinutes: widget.settings.reminderMinutes,
      adhanEnabled: widget.settings.adhanEnabled,
      duaEnabled: widget.settings.duaEnabled,
      adhanMode: widget.settings.adhanMode,
      adhanAudio: widget.settings.adhanAudioResourceName,
      adhanVolume: widget.settings.adhanVolume,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.settings,
      builder: (context, _) {
        return CustomScrollView(
          slivers: [
            const SliverAppBar(title: Text('Settings'), pinned: true),
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                    child: Text(
                      'Manage your location, prayer times, audio, and app preferences.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  _sectionTitle(context, 'Location'),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.location_on_outlined),
                      title: Text(
                        widget.settings.locationName ?? 'Location not set',
                      ),
                      subtitle: widget.settings.latitude == null
                          ? null
                          : Text(
                              '${widget.settings.latitude!.toStringAsFixed(4)}, '
                              '${widget.settings.longitude!.toStringAsFixed(4)}',
                            ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: widget.onChangeLocation,
                    ),
                  ),
                  _sectionTitle(context, 'Prayer times'),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          title: const Text('Calculation method'),
                          subtitle: Text(
                            PrayerCalculator.methods[widget
                                    .settings
                                    .calculationMethod] ??
                                widget.settings.calculationMethod,
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _chooseCalculationMethod(context),
                        ),
                        RadioGroup<bool>(
                          groupValue: widget.settings.hanafiAsr,
                          onChanged: (value) async {
                            if (value == null) return;
                            await widget.settings.setHanafiAsr(value);
                            await _scheduleNotifications();
                          },
                          child: Column(
                            children: [
                              RadioListTile<bool>(
                                value: true,
                                title: const Text('Hanafi Asr'),
                                subtitle: const Text(
                                  'Asr begins when the shadow is twice the object height (2x).',
                                ),
                                secondary: const Text('2x'),
                                selected: widget.settings.hanafiAsr,
                              ),
                              RadioListTile<bool>(
                                value: false,
                                title: const Text(
                                  "Shafi'i, Maliki, Ja'fari & Hanbali",
                                ),
                                subtitle: const Text(
                                  'Asr begins when the shadow equals the object height (1x).',
                                ),
                                secondary: const Text('1x'),
                                selected: !widget.settings.hanafiAsr,
                              ),
                            ],
                          ),
                        ),
                        SwitchListTile(
                          title: const Text('Jamaat / mosque mode'),
                          subtitle: const Text(
                            'Show your mosque’s prayer times.',
                          ),
                          value: widget.settings.jamaatMode,
                          onChanged: (value) async {
                            await widget.settings.setJamaatMode(value);
                            await _scheduleNotifications();
                          },
                        ),
                        if (widget.settings.jamaatMode)
                          ...widget.settings.jamaatTimes.keys.map(
                            (prayer) => ListTile(
                              title: Text('$prayer Jamaat time'),
                              subtitle: Text(
                                widget
                                            .settings
                                            .jamaatTimes[prayer]
                                            ?.isNotEmpty ==
                                        true
                                    ? _formatSavedJamaatTime(
                                        widget.settings.jamaatTimes[prayer]!,
                                      )
                                    : 'Not configured',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (widget
                                          .settings
                                          .jamaatTimes[prayer]
                                          ?.isNotEmpty ==
                                      true)
                                    IconButton(
                                      tooltip: 'Clear',
                                      onPressed: () => widget.settings
                                          .clearJamaatTime(prayer),
                                      icon: const Icon(Icons.close),
                                    ),
                                  IconButton(
                                    tooltip: 'Choose time',
                                    onPressed: () =>
                                        _chooseJamaatTime(context, prayer),
                                    icon: const Icon(Icons.schedule),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ExpansionTile(
                          leading: const Icon(Icons.tune),
                          title: const Text('Adjust prayer times'),
                          subtitle: const Text('Move a time by a few minutes'),
                          children: [
                            for (final prayer
                                in widget.settings.adjustments.keys)
                              ListTile(
                                title: Text(prayer),
                                subtitle: Text(
                                  '${widget.settings.adjustments[prayer]} min',
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'Decrease by one minute',
                                      onPressed: () async {
                                        await widget.settings.setAdjustment(
                                          prayer,
                                          widget.settings.adjustments[prayer]! -
                                              1,
                                        );
                                        await _scheduleNotifications();
                                      },
                                      icon: const Icon(Icons.remove),
                                    ),
                                    IconButton(
                                      tooltip: 'Increase by one minute',
                                      onPressed: () async {
                                        await widget.settings.setAdjustment(
                                          prayer,
                                          widget.settings.adjustments[prayer]! +
                                              1,
                                        );
                                        await _scheduleNotifications();
                                      },
                                      icon: const Icon(Icons.add),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _sectionTitle(context, 'Adhan & Dua'),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.volume_up_outlined),
                          title: const Text('Adhan audio'),
                          subtitle: Text(
                            '${widget.settings.adhanEnabled ? 'On' : 'Off'} • '
                            '${widget.settings.adhanMode == 'short' ? 'First two lines' : 'Complete Adhan'} • '
                            '${AdhanAudioCatalog.findByAssetPath(widget.settings.adhanAudio)!.label} • '
                            '${(widget.settings.adhanVolume * 100).round()}% volume',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (context) => AzanAudioScreen(
                                settings: widget.settings,
                                onSettingsChanged: _scheduleNotifications,
                              ),
                            ),
                          ),
                        ),
                        const Divider(height: 1, indent: 56),
                        ListTile(
                          leading: const Icon(Icons.menu_book_outlined),
                          title: const Text('Dua after Adhan'),
                          subtitle: Text(
                            widget.settings.duaEnabled
                                ? 'Automatic playback on'
                                : 'Automatic playback off',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (context) => DuaAfterScreen(
                                settings: widget.settings,
                                onSettingsChanged: _scheduleNotifications,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _sectionTitle(context, 'Notifications'),
                  Card(
                    child: Column(
                      children: [
                        SwitchListTile(
                          title: const Text('Prayer notifications'),
                          subtitle: const Text(
                            'Remind me when each prayer begins.',
                          ),
                          value: widget.settings.notificationsEnabled,
                          onChanged: (value) async {
                            await widget.settings.setNotificationsEnabled(
                              value,
                            );
                            await _scheduleNotifications();
                          },
                        ),
                        ListTile(
                          title: const Text('Reminder before prayer'),
                          subtitle: Text(
                            '${widget.settings.reminderMinutes} minutes',
                          ),
                          trailing: DropdownButton<int>(
                            value: widget.settings.reminderMinutes,
                            items: const [5, 10, 15, 30]
                                .map(
                                  (minutes) => DropdownMenuItem(
                                    value: minutes,
                                    child: Text('$minutes min'),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) async {
                              if (value == null) return;
                              await widget.settings.setReminderMinutes(value);
                              await _scheduleNotifications();
                            },
                          ),
                        ),
                        ListTile(
                          leading: const Icon(Icons.security),
                          title: const Text('Notification permission'),
                          subtitle: const Text(
                            'Allow this app to send prayer reminders.',
                          ),
                          onTap: _requestNotificationPermissions,
                        ),
                      ],
                    ),
                  ),
                  _sectionTitle(context, 'Hijri calendar'),
                  Card(
                    child: const ListTile(
                      leading: Icon(Icons.calendar_month_outlined),
                      title: Text('Umm al-Qura calendar'),
                      subtitle: Text(
                        'The Hijri date advances at Maghrib for your saved location.',
                      ),
                    ),
                  ),
                  _sectionTitle(context, 'Appearance'),
                  Card(
                    child: SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text('System'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text('Light'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text('Dark'),
                        ),
                      ],
                      selected: {widget.settings.themeMode},
                      onSelectionChanged: (value) =>
                          widget.settings.setThemeMode(value.first),
                    ),
                  ),
                  _sectionTitle(context, 'About Azan Plus Dua'),
                  Card(
                    child: Column(
                      children: [
                        const ListTile(
                          leading: Icon(Icons.person_outline),
                          title: Text('Developer'),
                          subtitle: Text('Usman Subhani'),
                        ),
                        const Divider(height: 1, indent: 56),
                        ListTile(
                          leading: const Icon(Icons.info_outline),
                          title: const Text('App version'),
                          subtitle: FutureBuilder<PackageInfo>(
                            future: _packageInfo,
                            builder: (context, snapshot) {
                              if (snapshot.hasError) {
                                return const Text(
                                  'Version could not be loaded.',
                                );
                              }
                              final info = snapshot.data;
                              if (info == null) return const Text('Loading…');
                              return Text(
                                '${info.version} (${info.buildNumber})',
                              );
                            },
                          ),
                        ),
                        const Divider(height: 1, indent: 56),
                        ListTile(
                          leading: const Icon(Icons.star_outline),
                          title: const Text('Rate the app'),
                          subtitle: const Text(
                            'Open Azan Plus Dua on Google Play',
                          ),
                          trailing: const Icon(Icons.open_in_new),
                          onTap: () => _openLink(_playStoreUri),
                        ),
                        ListTile(
                          leading: const Icon(Icons.share_outlined),
                          title: const Text('Share the app'),
                          subtitle: const Text('Send the Play Store link'),
                          onTap: _shareApp,
                        ),
                        ListTile(
                          leading: const Icon(Icons.privacy_tip_outlined),
                          title: const Text('Privacy policy'),
                          trailing: const Icon(Icons.open_in_new),
                          onTap: () => _openLink(_privacyPolicyUri),
                        ),
                      ],
                    ),
                  ),
                  _sectionTitle(context, 'Battery settings'),
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Android battery restrictions can delay prayer reminders '
                        'or Adhan playback.',
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ]),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    final theme = Theme.of(context);
    final icon = switch (title) {
      'Location' => Icons.location_on_outlined,
      'Prayer times' => Icons.access_time_rounded,
      'Adhan & Dua' => Icons.graphic_eq_rounded,
      'Notifications' => Icons.notifications_none_rounded,
      'Appearance' => Icons.palette_outlined,
      'About Azan Plus Dua' => Icons.info_outline,
      'Battery settings' => Icons.battery_saver_outlined,
      _ => Icons.shield_outlined,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.secondary),
          const SizedBox(width: 8),
          Text(
            title,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  String _formatSavedJamaatTime(String value) {
    final parts = value.split(':');
    if (parts.length != 2) return value;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return value;
    final time = TimeOfDay(hour: hour, minute: minute);
    final hourLabel = time.hour == 0
        ? 12
        : (time.hour > 12 ? time.hour - 12 : time.hour);
    final suffix = time.hour >= 12 ? 'PM' : 'AM';
    return '$hourLabel:${minute.toString().padLeft(2, '0')} $suffix';
  }

  Future<void> _chooseJamaatTime(BuildContext context, String prayer) async {
    TimeOfDay initialTime = TimeOfDay.now();
    final saved = widget.settings.jamaatTimes[prayer];
    if (saved != null && saved.isNotEmpty) {
      final parts = saved.split(':');
      if (parts.length == 2) {
        final hour = int.tryParse(parts[0]);
        final minute = int.tryParse(parts[1]);
        if (hour != null && minute != null) {
          initialTime = TimeOfDay(hour: hour, minute: minute);
        }
      }
    }

    final time = await showTimePicker(
      context: context,
      initialTime: initialTime,
      helpText: 'Set $prayer Jamaat time',
    );
    if (time == null) return;
    await widget.settings.setJamaatTime(prayer, time);
    await _scheduleNotifications();
  }

  Future<void> _chooseCalculationMethod(BuildContext context) async {
    final method = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: PrayerCalculator.methods.entries
              .map(
                (entry) => RadioListTile<String>(
                  title: Text(entry.value),
                  value: entry.key,
                  groupValue: widget.settings.calculationMethod,
                  onChanged: (value) => Navigator.pop(context, value),
                ),
              )
              .toList(),
        ),
      ),
    );
    if (method != null) {
      await widget.settings.setCalculationMethod(method);
      await _scheduleNotifications();
    }
  }
}
