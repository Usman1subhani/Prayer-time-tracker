import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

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
  Future<void> _requestNotificationPermissions() async {
    await Permission.notification.request();
  }

  Future<void> _scheduleNotifications() async {
    if (!widget.settings.notificationsEnabled ||
        widget.settings.latitude == null ||
        widget.settings.longitude == null) {
      await NotificationService.cancelAll();
      return;
    }
    final schedules = PrayerCalculator.calculateRange(
      latitude: widget.settings.latitude!,
      longitude: widget.settings.longitude!,
      startDate: DateTime.now(),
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
            const SliverAppBar(
              title: Text('Settings & Preferences'),
              pinned: true,
            ),
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                    child: Text(
                      'Customize prayer calculation, audio, alerts and display.',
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
                  _sectionTitle(context, 'Prayer calculation'),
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
                        SwitchListTile(
                          title: const Text('Hanafi Asr'),
                          subtitle: const Text(
                            'Off uses Shafi, Maliki or Hanbali shadow',
                          ),
                          value: widget.settings.hanafiAsr,
                          onChanged: (value) =>
                              widget.settings.setHanafiAsr(value),
                        ),
                        SwitchListTile(
                          title: const Text('Jamaat / mosque mode'),
                          subtitle: const Text(
                            'Use only when a mosque timetable is explicitly configured',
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
                        ...widget.settings.adjustments.keys.map(
                          (prayer) => ListTile(
                            title: Text('$prayer adjustment'),
                            subtitle: Text(
                              '${widget.settings.adjustments[prayer]} minutes',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Decrease',
                                  onPressed: () =>
                                      widget.settings.setAdjustment(
                                        prayer,
                                        widget.settings.adjustments[prayer]! -
                                            1,
                                      ),
                                  icon: const Icon(Icons.remove),
                                ),
                                IconButton(
                                  tooltip: 'Increase',
                                  onPressed: () =>
                                      widget.settings.setAdjustment(
                                        prayer,
                                        widget.settings.adjustments[prayer]! +
                                            1,
                                      ),
                                  icon: const Icon(Icons.add),
                                ),
                              ],
                            ),
                          ),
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
                          title: const Text('Notification permissions'),
                          subtitle: const Text(
                            'Exact alarms and notifications improve reliability.',
                          ),
                          onTap: _requestNotificationPermissions,
                        ),
                      ],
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
                  _sectionTitle(context, 'Background limitations'),
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Android battery optimization or force-stopping the app '
                        'may prevent scheduled playback. Notifications can be '
                        'configured through Android settings, but guaranteed '
                        'background Adhan cannot be promised when the system '
                        'restricts execution.',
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
      'Prayer calculation' => Icons.access_time_rounded,
      'Adhan & Dua' => Icons.graphic_eq_rounded,
      'Notifications' => Icons.notifications_none_rounded,
      'Appearance' => Icons.palette_outlined,
      _ => Icons.shield_outlined,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.secondary),
          const SizedBox(width: 8),
          Text(
            title.toUpperCase(),
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.6,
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
