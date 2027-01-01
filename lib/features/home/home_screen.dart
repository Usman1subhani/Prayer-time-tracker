import 'package:flutter/material.dart';
import 'package:hijri/hijri_calendar.dart';

import '../../core/app_settings.dart';
import '../prayer_times/prayer_calculator.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    required this.settings,
    required this.now,
    required this.onChangeLocation,
    required this.onShowPrayerTimes,
    required this.onOpenSettings,
    super.key,
  });

  final AppSettings settings;
  final DateTime now;
  final VoidCallback onChangeLocation;
  final VoidCallback onShowPrayerTimes;
  final VoidCallback onOpenSettings;

  PrayerSchedule? _scheduleFor(DateTime date) {
    if (settings.latitude == null || settings.longitude == null) return null;
    var schedule = PrayerCalculator.calculate(
      latitude: settings.latitude!,
      longitude: settings.longitude!,
      date: date,
      method: settings.calculationMethod,
      hanafiAsr: settings.hanafiAsr,
      adjustments: settings.adjustments,
    );
    if (settings.jamaatMode) {
      schedule = PrayerCalculator.applyJamaatTimes(
        schedule: schedule,
        jamaatTimes: settings.jamaatTimes,
      );
    }
    return schedule;
  }

  @override
  Widget build(BuildContext context) {
    final latitude = settings.latitude;
    final longitude = settings.longitude;
    final locationNow = latitude == null || longitude == null
        ? now
        : PrayerCalculator.timeAtLocation(
            time: now,
            latitude: latitude,
            longitude: longitude,
          );
    final today = _scheduleFor(locationNow);
    final tomorrow = _scheduleFor(
      DateTime(locationNow.year, locationNow.month, locationNow.day + 1),
    );
    final todaysNext = today?.nextPrayerAfter(now);
    final nextPrayer = todaysNext ?? tomorrow?.prayers.first;
    final nextIsTomorrow = todaysNext == null && nextPrayer != null;

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
          sliver: SliverToBoxAdapter(
            child: _header(context, locationNow: locationNow, today: today),
          ),
        ),
        if (today == null)
          SliverFillRemaining(
            hasScrollBody: false,
            child: _locationPrompt(context),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _upcomingPrayerCard(context, today, nextPrayer, nextIsTomorrow),
                const SizedBox(height: 22),
                _scheduleHeading(context),
                const SizedBox(height: 10),
                _dailySchedule(context, today, nextPrayer, nextIsTomorrow),
                const SizedBox(height: 16),
                _nightPrayerTimes(context, today, tomorrow),
                const SizedBox(height: 16),
                _qiblaCard(context),
              ]),
            ),
          ),
      ],
    );
  }

  Widget _header(
    BuildContext context, {
    required DateTime locationNow,
    required PrayerSchedule? today,
  }) {
    final theme = Theme.of(context);
    final isFriday = now.weekday == DateTime.friday;
    final maghribTime = today == null
        ? null
        : today.calculatedPrayers
              .firstWhere((prayer) => prayer.name == 'Maghrib')
              .time;
    final hijriDate = DateTime(
      locationNow.year,
      locationNow.month,
      locationNow.day +
          (maghribTime != null && !locationNow.isBefore(maghribTime) ? 1 : 0),
    );
    final hijriCalendarLabel = today == null
        ? 'Set location for Maghrib'
        : 'Begins at local Maghrib';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.auto_awesome, color: theme.colorScheme.secondary),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AZAN PLUS DUA',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.secondary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                    ),
                  ),
                  Text('Home', style: theme.textTheme.titleLarge),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Settings',
              onPressed: onOpenSettings,
              icon: const Icon(Icons.settings_outlined),
            ),
          ],
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: onChangeLocation,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  color: theme.colorScheme.secondary,
                  size: 20,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    settings.locationName ?? 'Set your location',
                    style: theme.textTheme.titleSmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                _smallBadge(
                  context,
                  Icons.circle,
                  settings.latitude == null
                      ? 'Set'
                      : settings.locationName == 'Current location'
                      ? 'GPS'
                      : 'Manual',
                  theme.colorScheme.primary,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Gregorian date',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _dateLabel(now),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (isFriday)
                        Text(
                          'Jumu’ah',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.secondary,
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: 42,
                  color: theme.colorScheme.outlineVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Hijri date',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        HijriCalendar.fromDate(hijriDate)
                            .toFormat('dd MMMM yyyy'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        hijriCalendarLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _upcomingPrayerCard(
    BuildContext context,
    PrayerSchedule today,
    PrayerTimeEntry? next,
    bool nextIsTomorrow,
  ) {
    final theme = Theme.of(context);
    if (next == null) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text('Prayer times are unavailable for this date.'),
        ),
      );
    }
    final remaining = next.time.difference(now);
    final previous = today.prayers
        .where((prayer) => !prayer.time.isAfter(now))
        .toList();
    final start = previous.isEmpty ? now : previous.last.time;
    final interval = next.time.difference(start).inSeconds;
    final progress = interval <= 0
        ? 0.0
        : now.difference(start).inSeconds / interval;
    final jamaatTime = settings.jamaatMode
        ? settings.jamaatTimes[next.name]
        : null;

    return Card(
      color: theme.colorScheme.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final badge = _smallBadge(
                  context,
                  Icons.circle,
                  settings.notificationsEnabled && settings.adhanEnabled
                      ? 'Live Azan Sync'
                      : 'Azan playback off',
                  theme.colorScheme.primary,
                );
                final heading = Row(
                  children: [
                    Icon(
                      Icons.circle,
                      size: 9,
                      color: theme.colorScheme.secondary,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'UPCOMING PRAYER',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.secondary,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    if (constraints.maxWidth >= 320) ...[
                      const SizedBox(width: 8),
                      badge,
                    ],
                  ],
                );
                if (constraints.maxWidth < 320) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      heading,
                      const SizedBox(height: 8),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: badge,
                      ),
                    ],
                  );
                }
                return heading;
              },
            ),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 360;
                final prayerDetails = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Flexible(
                          child: Text(
                            next.name,
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _arabicName(next.name),
                          textDirection: TextDirection.rtl,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: theme.colorScheme.secondary,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      nextIsTomorrow
                          ? 'Tomorrow'
                          : _prayerDescription(next.name),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 7),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _formatTime(next.time),
                        maxLines: 1,
                        softWrap: false,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                );
                final countdown = Container(
                  width: compact ? double.infinity : 124,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Time remaining', style: theme.textTheme.labelSmall),
                      const SizedBox(height: 8),
                      Text(
                        _formatCountdown(remaining),
                        maxLines: 1,
                        softWrap: false,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 7),
                      LinearProgressIndicator(
                        value: progress.clamp(0.0, 1.0),
                        minHeight: 4,
                        borderRadius: BorderRadius.circular(4),
                        color: theme.colorScheme.primary,
                        backgroundColor: theme.colorScheme.surfaceContainerHigh,
                      ),
                    ],
                  ),
                );

                if (compact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      prayerDetails,
                      const SizedBox(height: 12),
                      countdown,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: prayerDetails),
                    const SizedBox(width: 10),
                    countdown,
                  ],
                );
              },
            ),
            if (jamaatTime != null && jamaatTime.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Jamaat scheduled at ${_formatSavedTime(jamaatTime)}',
                  style: theme.textTheme.labelMedium,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _scheduleHeading(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final titleAndBadge = Row(
          children: [
            Expanded(
              child: Text(
                'Today’s Schedule',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (settings.hanafiAsr)
              _smallBadge(
                context,
                Icons.tune,
                'Hanafi',
                theme.colorScheme.primary,
              ),
          ],
        );
        final scheduleButton = TextButton(
          onPressed: onShowPrayerTimes,
          child: const FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('Full schedule  ›', maxLines: 1, softWrap: false),
          ),
        );
        if (constraints.maxWidth < 340) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              titleAndBadge,
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: scheduleButton,
              ),
            ],
          );
        }
        return Row(
          children: [
            Expanded(
              child: Text(
                'Today’s Schedule',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (settings.hanafiAsr)
              _smallBadge(
                context,
                Icons.tune,
                'Hanafi',
                theme.colorScheme.primary,
              ),
            scheduleButton,
          ],
        );
      },
    );
  }

  Widget _dailySchedule(
    BuildContext context,
    PrayerSchedule schedule,
    PrayerTimeEntry? next,
    bool nextIsTomorrow,
  ) {
    final rows = <Widget>[
      _scheduleRow(
        context,
        name: 'Fajr',
        subtitle: _rowSubtitle('Fajr', next, nextIsTomorrow),
        time: schedule.prayers.firstWhere((item) => item.name == 'Fajr').time,
        isNext: !nextIsTomorrow && next?.name == 'Fajr',
        isPast: schedule.prayers
            .firstWhere((item) => item.name == 'Fajr')
            .time
            .isBefore(now),
      ),
      _scheduleRow(
        context,
        name: 'Sunrise',
        subtitle: 'Sunrise',
        time: schedule.sunrise,
        isNext: false,
        isPast: schedule.sunrise.isBefore(now),
      ),
      for (final prayer in schedule.prayers.where(
        (prayer) => prayer.name != 'Fajr',
      ))
        _scheduleRow(
          context,
          name: prayer.name,
          subtitle: _rowSubtitle(prayer.name, next, nextIsTomorrow),
          time: prayer.time,
          isNext: !nextIsTomorrow && next?.name == prayer.name,
          isPast: prayer.time.isBefore(now),
        ),
    ];
    return Card(
      child: Column(
        children: [
          for (var index = 0; index < rows.length; index++) ...[
            rows[index],
            if (index != rows.length - 1)
              Divider(
                height: 1,
                indent: 64,
                color: Theme.of(context).colorScheme.outline
                    .withValues(alpha: 0.18),
              ),
          ],
        ],
      ),
    );
  }

  Widget _scheduleRow(
    BuildContext context, {
    required String name,
    required String subtitle,
    required DateTime time,
    required bool isNext,
    required bool isPast,
  }) {
    final theme = Theme.of(context);
    final jamaatTime = settings.jamaatMode ? settings.jamaatTimes[name] : null;
    final iconColor = name == 'Sunrise'
        ? theme.colorScheme.secondary
        : isNext
        ? theme.colorScheme.onPrimary
        : theme.colorScheme.primary;
    final avatar = CircleAvatar(
      radius: 18,
      backgroundColor: isNext
          ? theme.colorScheme.primary
          : theme.colorScheme.surfaceContainerHigh,
      child: Icon(_prayerIcon(name), size: 18, color: iconColor),
    );
    final nameLine = Wrap(
      spacing: 6,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          name,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          _arabicName(name),
          textDirection: TextDirection.rtl,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.secondary,
          ),
        ),
        if (isNext)
          _smallBadge(context, Icons.circle, 'NEXT', theme.colorScheme.primary),
      ],
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        nameLine,
        const SizedBox(height: 2),
        Text(
          jamaatTime != null && jamaatTime.isNotEmpty
              ? 'Jamaat ${_formatSavedTime(jamaatTime)}'
              : subtitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
    final timeLabel = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          _formatTime(time),
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: isNext ? theme.colorScheme.primary : null,
          ),
        ),
        if (isPast && !isNext)
          Text(
            'Passed',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
    return Container(
      color: isNext ? theme.colorScheme.primaryContainer : null,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 320) {
            return Row(
              children: [
                avatar,
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      details,
                      const SizedBox(height: 4),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: timeLabel,
                      ),
                    ],
                  ),
                ),
              ],
            );
          }
          return Row(
            children: [
              avatar,
              const SizedBox(width: 12),
              Expanded(child: details),
              const SizedBox(width: 8),
              timeLabel,
            ],
          );
        },
      ),
    );
  }

  String _rowSubtitle(String name, PrayerTimeEntry? next, bool nextIsTomorrow) {
    if (!nextIsTomorrow && next != null && next.name == name) {
      return 'In ${_shortRemaining(next.time.difference(now))}';
    }
    switch (name) {
      case 'Fajr':
        return 'Dawn';
      case 'Dhuhr':
        return 'Midday';
      case 'Asr':
        return 'Afternoon';
      case 'Maghrib':
        return 'Sunset';
      default:
        return 'Night prayer';
    }
  }

  Widget _nightPrayerTimes(
    BuildContext context,
    PrayerSchedule today,
    PrayerSchedule? tomorrow,
  ) {
    if (tomorrow == null) return const SizedBox.shrink();
    final sunset = today.calculatedPrayers
        .firstWhere((prayer) => prayer.name == 'Maghrib')
        .time;
    final nextFajr = tomorrow.calculatedPrayers.first.time;
    final nightMinutes = nextFajr.difference(sunset).inMinutes;
    if (nightMinutes <= 0) return const SizedBox.shrink();
    final midnight = sunset.add(Duration(minutes: nightMinutes ~/ 2));
    final lastThird = sunset.add(Duration(minutes: nightMinutes * 2 ~/ 3));
    return Row(
      children: [
        Expanded(
          child: _nightTimeCard(
            context,
            'Islamic midnight',
            midnight,
            Icons.nightlight_outlined,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _nightTimeCard(
            context,
            'Last third',
            lastThird,
            Icons.auto_awesome_outlined,
          ),
        ),
      ],
    );
  }

  Widget _nightTimeCard(
    BuildContext context,
    String title,
    DateTime time,
    IconData icon,
  ) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: theme.colorScheme.secondary),
            const SizedBox(height: 8),
            Text(title, style: theme.textTheme.labelMedium),
            const SizedBox(height: 4),
            Text(
              _formatTime(time),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _qiblaCard(BuildContext context) {
    final theme = Theme.of(context);
    if (settings.latitude == null || settings.longitude == null) {
      return const SizedBox.shrink();
    }
    final bearing = qiblaBearing(settings.latitude!, settings.longitude!);
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          foregroundColor: theme.colorScheme.primary,
          child: const Icon(Icons.explore_outlined),
        ),
        title: const Text('Qibla direction'),
        subtitle: Text(settings.locationName ?? 'Current location'),
        trailing: Text(
          '${bearing.round()}° ${_cardinalDirection(bearing)}',
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.secondary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _locationPrompt(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.location_off_outlined,
              size: 52,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 14),
            Text('Set your prayer location', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Prayer times and Qibla direction are calculated for your location.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onChangeLocation,
              child: const Text('Choose location'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _smallBadge(
    BuildContext context,
    IconData icon,
    String label,
    Color color,
  ) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 9, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  static String _dateLabel(DateTime date) {
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${weekdays[date.weekday - 1]}, ${date.day} ${months[date.month - 1]}';
  }

  static String _formatTime(DateTime time) {
    final hour = time.hour == 0
        ? 12
        : time.hour > 12
        ? time.hour - 12
        : time.hour;
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${time.hour >= 12 ? 'PM' : 'AM'}';
  }

  static String _formatSavedTime(String value) {
    final parts = value.split(':');
    if (parts.length != 2) return value;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return value;
    final hourLabel = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '$hourLabel:${minute.toString().padLeft(2, '0')} '
        '${hour >= 12 ? 'PM' : 'AM'}';
  }

  static String _formatCountdown(Duration remaining) {
    final seconds = remaining.inSeconds.clamp(0, 86400 * 2);
    final hours = (seconds ~/ 3600).toString().padLeft(2, '0');
    final minutes = ((seconds ~/ 60) % 60).toString().padLeft(2, '0');
    final remainder = (seconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$remainder';
  }

  static String _shortRemaining(Duration remaining) {
    if (remaining.inHours > 0) {
      return '${remaining.inHours}h ${remaining.inMinutes.remainder(60)}m';
    }
    return '${remaining.inMinutes}m';
  }

  static String _prayerDescription(String name) {
    switch (name) {
      case 'Fajr':
        return 'Dawn prayer';
      case 'Dhuhr':
        return 'Midday prayer';
      case 'Asr':
        return 'Afternoon prayer';
      case 'Maghrib':
        return 'Sunset prayer';
      default:
        return 'Night prayer';
    }
  }

  static String _arabicName(String name) {
    switch (name) {
      case 'Fajr':
        return 'الفجر';
      case 'Dhuhr':
        return 'الظهر';
      case 'Asr':
        return 'العصر';
      case 'Maghrib':
        return 'المغرب';
      case 'Sunrise':
        return 'الشروق';
      default:
        return 'العشاء';
    }
  }

  static String _cardinalDirection(double bearing) {
    const directions = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    return directions[((bearing + 22.5) ~/ 45) % directions.length];
  }

  static IconData _prayerIcon(String name) {
    switch (name) {
      case 'Fajr':
        return Icons.wb_twilight;
      case 'Sunrise':
        return Icons.wb_sunny_outlined;
      case 'Dhuhr':
        return Icons.wb_sunny_outlined;
      case 'Asr':
        return Icons.hourglass_bottom_rounded;
      case 'Maghrib':
        return Icons.wb_twilight;
      default:
        return Icons.dark_mode_outlined;
    }
  }
}
