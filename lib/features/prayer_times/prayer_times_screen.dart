import 'package:flutter/material.dart';

import '../../core/app_settings.dart';
import 'prayer_calculator.dart';

class PrayerTimesScreen extends StatefulWidget {
  const PrayerTimesScreen({
    required this.settings,
    required this.now,
    required this.onOpenSettings,
    super.key,
  });

  final AppSettings settings;
  final DateTime now;
  final VoidCallback onOpenSettings;

  @override
  State<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen> {
  PrayerSchedule? _scheduleFor(DateTime date) {
    if (widget.settings.latitude == null || widget.settings.longitude == null) {
      return null;
    }
    var schedule = PrayerCalculator.calculate(
      latitude: widget.settings.latitude!,
      longitude: widget.settings.longitude!,
      date: date,
      method: widget.settings.calculationMethod,
      hanafiAsr: widget.settings.hanafiAsr,
      adjustments: widget.settings.adjustments,
    );
    if (widget.settings.jamaatMode) {
      schedule = PrayerCalculator.applyJamaatTimes(
        schedule: schedule,
        jamaatTimes: widget.settings.jamaatTimes,
      );
    }
    return schedule;
  }

  @override
  Widget build(BuildContext context) {
    final latitude = widget.settings.latitude;
    final longitude = widget.settings.longitude;
    final locationNow = latitude == null || longitude == null
        ? widget.now
        : PrayerCalculator.timeAtLocation(
            time: widget.now,
            latitude: latitude,
            longitude: longitude,
          );
    final today = _dateOnly(locationNow);
    final schedule = _scheduleFor(today);
    if (schedule == null) return _locationPrompt(context);

    final nextPrayer = schedule.nextPrayerAfter(widget.now);
    final tomorrow = _scheduleFor(today.add(const Duration(days: 1)));
    final qibla = qiblaBearing(
      widget.settings.latitude!,
      widget.settings.longitude!,
    );
    final daylight = schedule.calculatedPrayers
        .firstWhere((prayer) => prayer.name == 'Maghrib')
        .time
        .difference(schedule.sunrise);
    final solarProgress = _daylightProgress(
      schedule.sunrise,
      schedule.calculatedPrayers[3].time,
      widget.now,
    );

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
          sliver: SliverToBoxAdapter(child: _header(context)),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _dateHeader(context, locationNow),
              const SizedBox(height: 12),
              _calculationMethodChip(context),
              const SizedBox(height: 16),
              _solarTrajectory(
                context,
                schedule,
                daylight,
                solarProgress,
                qibla,
                nextPrayer,
              ),
              const SizedBox(height: 14),
              _locationSyncCard(context, nextPrayer),
              const SizedBox(height: 22),
              _sectionHeading(context, 'Daily Prayers', '5 obligatory daily'),
              const SizedBox(height: 8),
              _prayerRow(
                context,
                name: 'Fajr',
                time: schedule.prayers[0].time,
                subtitle: _jamaatSubtitle('Fajr', 'Dawn'),
                isNext: nextPrayer?.name == 'Fajr',
                isPassed: schedule.prayers[0].time.isBefore(widget.now),
              ),
              _prayerRow(
                context,
                name: 'Sunrise',
                time: schedule.sunrise,
                subtitle: 'Prohibited prayer window begins',
                isNext: false,
                isPassed: schedule.sunrise.isBefore(widget.now),
              ),
              for (final prayer in schedule.prayers.skip(1))
                _prayerRow(
                  context,
                  name: prayer.name,
                  time: prayer.time,
                  subtitle: _jamaatSubtitle(
                    prayer.name,
                    _prayerDescription(prayer.name),
                  ),
                  isNext: nextPrayer?.name == prayer.name,
                  isPassed: prayer.time.isBefore(widget.now),
                ),
              const SizedBox(height: 14),
              _nightVigilCard(context, schedule, tomorrow),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _header(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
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
              Text('Prayer Times', style: theme.textTheme.titleLarge),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Prayer settings',
          onPressed: widget.onOpenSettings,
          icon: const Icon(Icons.tune_rounded),
        ),
      ],
    );
  }

  Widget _dateHeader(BuildContext context, DateTime locationNow) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'TODAY',
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.secondary,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _dateLabel(_dateOnly(locationNow)),
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _calculationMethodChip(BuildContext context) {
    final theme = Theme.of(context);
    final method =
        PrayerCalculator.methods[widget.settings.calculationMethod] ??
        widget.settings.calculationMethod;
    return Material(
      color: theme.colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => _chooseCalculationMethod(context),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Icon(Icons.tune, size: 19, color: theme.colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '$method • ${widget.settings.hanafiAsr ? 'Hanafi' : 'Standard'}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(
                Icons.edit_outlined,
                size: 18,
                color: theme.colorScheme.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _solarTrajectory(
    BuildContext context,
    PrayerSchedule schedule,
    Duration daylight,
    double progress,
    double qibla,
    PrayerTimeEntry? nextPrayer,
  ) {
    final theme = Theme.of(context);
    final dhuhr = schedule.calculatedPrayers.firstWhere(
      (prayer) => prayer.name == 'Dhuhr',
    );
    final asr = schedule.calculatedPrayers.firstWhere(
      (prayer) => prayer.name == 'Asr',
    );
    final maghrib = schedule.calculatedPrayers.firstWhere(
      (prayer) => prayer.name == 'Maghrib',
    );
    final phase = _solarPhase(
      widget.now,
      schedule.prayers.first.time,
      schedule.sunrise,
      maghrib.time,
    );
    final hours = daylight.inHours;
    final minutes = daylight.inMinutes.remainder(60);
    final phaseLabel = switch (phase) {
      _SolarPhase.night => 'Night',
      _SolarPhase.dawn => 'Dawn',
      _SolarPhase.day => 'Daylight',
    };
    final phaseIcon = switch (phase) {
      _SolarPhase.night => Icons.nightlight_round,
      _SolarPhase.dawn => Icons.wb_twilight,
      _SolarPhase.day => Icons.wb_sunny_rounded,
    };
    final phaseColor = switch (phase) {
      _SolarPhase.night => const Color(0xFF9DB9F2),
      _SolarPhase.dawn => const Color(0xFFE7833A),
      _SolarPhase.day => const Color(0xFFE7A52E),
    };
    final skyColors = switch (phase) {
      _SolarPhase.night => const [Color(0xFF17233F), Color(0xFF293C60)],
      _SolarPhase.dawn => const [Color(0xFFFFE6C7), Color(0xFFFFF3D5)],
      _SolarPhase.day => const [Color(0xFFD8F0FF), Color(0xFFFFF1C7)],
    };
    final sunriseInMinutes = schedule.sunrise.difference(widget.now).inMinutes;
    final daylightLabel = phase == _SolarPhase.dawn
        ? sunriseInMinutes <= 0
              ? 'Sunrise soon'
              : 'Sunrise in ${sunriseInMinutes}m'
        : '$hours h ${minutes}m daylight';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Icon(phaseIcon, color: phaseColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Daylight trajectory',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: phaseColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    phaseLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: phaseColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Expanded(
                  child: Text(
                    daylightLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const Spacer(),
                Icon(
                  Icons.explore_outlined,
                  size: 14,
                  color: theme.colorScheme.secondary,
                ),
                const SizedBox(width: 4),
                Text(
                  '${qibla.round()}° ${_cardinalDirection(qibla)} Qibla',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.secondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 82,
              width: double.infinity,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: skyColors,
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: CustomPaint(
                  painter: _SolarTrajectoryPainter(
                    progress: progress,
                    phase: phase,
                    moonAtEnd: !widget.now.isBefore(maghrib.time),
                    trackColor: theme.colorScheme.outline.withValues(
                      alpha: 0.4,
                    ),
                    activeColor: phaseColor,
                    sunColor: phase == _SolarPhase.night
                        ? phaseColor
                        : const Color(0xFFFFB52E),
                  ),
                ),
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                final sunrise = _solarTime(
                  context,
                  'Sunrise',
                  schedule.sunrise,
                );
                final noon = _solarTime(context, 'Solar noon', dhuhr.time);
                final asrTime = _solarTime(
                  context,
                  'Asr',
                  asr.time,
                  active: nextPrayer?.name == 'Asr',
                );
                final sunset = _solarTime(context, 'Sunset', maghrib.time);
                if (constraints.maxWidth < 280) {
                  return Column(
                    children: [
                      Row(children: [sunrise, noon]),
                      Row(children: [asrTime, sunset]),
                    ],
                  );
                }
                return Row(children: [sunrise, noon, asrTime, sunset]);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _solarTime(
    BuildContext context,
    String title,
    DateTime time, {
    bool active = false,
  }) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.labelSmall?.copyWith(
              color: active
                  ? theme.colorScheme.secondary
                  : theme.colorScheme.onSurfaceVariant,
              fontWeight: active ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _formatTime(time),
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: active ? FontWeight.bold : FontWeight.w600,
              color: active ? theme.colorScheme.primary : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _locationSyncCard(BuildContext context, PrayerTimeEntry? nextPrayer) {
    final theme = Theme.of(context);
    final jamaat = nextPrayer == null || !widget.settings.jamaatMode
        ? null
        : widget.settings.jamaatTimes[nextPrayer.name];
    return Card(
      color: theme.colorScheme.surfaceContainerHigh,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          foregroundColor: theme.colorScheme.primary,
          child: const Icon(Icons.location_on_outlined),
        ),
        title: Text(
          widget.settings.locationName ?? 'Prayer location',
          style: theme.textTheme.titleSmall,
        ),
        subtitle: Text(
          jamaat != null && jamaat.isNotEmpty
              ? 'Next Jamaat: ${nextPrayer!.name} at ${_formatSavedTime(jamaat)}'
              : 'Prayer timetable calculated for your location',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: _smallStatus(context, 'Synced'),
      ),
    );
  }

  Widget _sectionHeading(BuildContext context, String title, String detail) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Text(
          detail,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _prayerRow(
    BuildContext context, {
    required String name,
    required DateTime time,
    required String subtitle,
    required bool isNext,
    required bool isPassed,
  }) {
    final theme = Theme.of(context);
    final jamaatTime = name == 'Sunrise' || !widget.settings.jamaatMode
        ? null
        : widget.settings.jamaatTimes[name];
    final selectedColor = theme.colorScheme.primaryContainer;
    return Card(
      color: isNext ? selectedColor : null,
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Row(
          children: [
            CircleAvatar(
              radius: 19,
              backgroundColor: isNext
                  ? theme.colorScheme.primary
                  : name == 'Sunrise'
                  ? theme.colorScheme.secondaryContainer
                  : theme.colorScheme.surfaceContainerHigh,
              foregroundColor: isNext
                  ? theme.colorScheme.onPrimary
                  : theme.colorScheme.primary,
              child: Icon(_prayerIcon(name), size: 19),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        name,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        _arabicName(name),
                        textDirection: TextDirection.rtl,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.secondary,
                        ),
                      ),
                      if (isNext) ...[
                        const SizedBox(width: 7),
                        _smallStatus(context, 'NEXT'),
                      ],
                      if (isPassed && !isNext) ...[
                        const SizedBox(width: 7),
                        _smallStatus(context, 'Passed'),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    jamaatTime != null && jamaatTime.isNotEmpty
                        ? 'Jamaat ${_formatSavedTime(jamaatTime)}'
                        : subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              _formatTime(time),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: isNext ? theme.colorScheme.primary : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _nightVigilCard(
    BuildContext context,
    PrayerSchedule schedule,
    PrayerSchedule? tomorrow,
  ) {
    if (tomorrow == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final sunset = schedule.calculatedPrayers[3].time;
    final nextFajr = tomorrow.calculatedPrayers.first.time;
    final nightMinutes = nextFajr.difference(sunset).inMinutes;
    if (nightMinutes <= 0) return const SizedBox.shrink();
    final midnight = sunset.add(Duration(minutes: nightMinutes ~/ 2));
    final lastThird = sunset.add(Duration(minutes: nightMinutes * 2 ~/ 3));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Night vigil & Qiyam intervals',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Row(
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
            Row(
              children: [
                Icon(icon, size: 17, color: theme.colorScheme.secondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(title, style: theme.textTheme.labelMedium),
                ),
              ],
            ),
            const SizedBox(height: 9),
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

  Widget _smallStatus(BuildContext context, String label) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _locationPrompt(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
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
              Text(
                'Set a location to view prayer times.',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: widget.onOpenSettings,
                child: const Text('Open settings'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _jamaatSubtitle(String name, String fallback) {
    if (!widget.settings.jamaatMode) return fallback;
    final jamaat = widget.settings.jamaatTimes[name];
    return jamaat == null || jamaat.isEmpty
        ? fallback
        : 'Jamaat ${_formatSavedTime(jamaat)}';
  }

  Future<void> _chooseCalculationMethod(BuildContext context) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: PrayerCalculator.methods.entries
              .map(
                (entry) => ListTile(
                  title: Text(entry.value),
                  trailing: entry.key == widget.settings.calculationMethod
                      ? Icon(
                          Icons.check_circle,
                          color: Theme.of(context).colorScheme.primary,
                        )
                      : null,
                  onTap: () => Navigator.pop(context, entry.key),
                ),
              )
              .toList(),
        ),
      ),
    );
    if (selected == null) return;
    await widget.settings.setCalculationMethod(selected);
    if (mounted) setState(() {});
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static double _daylightProgress(
    DateTime sunrise,
    DateTime sunset,
    DateTime now,
  ) {
    final duration = sunset.difference(sunrise).inSeconds;
    if (duration <= 0) return 0;
    return (now.difference(sunrise).inSeconds / duration).clamp(0.0, 1.0);
  }

  static _SolarPhase _solarPhase(
    DateTime now,
    DateTime fajr,
    DateTime sunrise,
    DateTime sunset,
  ) {
    if (now.isBefore(fajr) || !now.isBefore(sunset)) {
      return _SolarPhase.night;
    }
    if (now.isBefore(sunrise)) return _SolarPhase.dawn;
    return _SolarPhase.day;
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
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${weekdays[date.weekday - 1]} ${date.day} ${months[date.month - 1]}';
  }

  static String _formatTime(DateTime time) {
    final hour = time.hour == 0
        ? 12
        : time.hour > 12
        ? time.hour - 12
        : time.hour;
    return '$hour:${time.minute.toString().padLeft(2, '0')} '
        '${time.hour >= 12 ? 'PM' : 'AM'}';
  }

  static String _formatSavedTime(String value) {
    final parts = value.split(':');
    if (parts.length != 2) return value;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return value;
    final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '$displayHour:${minute.toString().padLeft(2, '0')} '
        '${hour >= 12 ? 'PM' : 'AM'}';
  }

  static String _prayerDescription(String name) {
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
        return 'Night';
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

enum _SolarPhase { night, dawn, day }

class _SolarTrajectoryPainter extends CustomPainter {
  const _SolarTrajectoryPainter({
    required this.progress,
    required this.phase,
    required this.moonAtEnd,
    required this.trackColor,
    required this.activeColor,
    required this.sunColor,
  });

  final double progress;
  final _SolarPhase phase;
  final bool moonAtEnd;
  final Color trackColor;
  final Color activeColor;
  final Color sunColor;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 10.0;
    final baseline = size.height - 12;
    final peak = Offset(size.width / 2, 8);
    final start = Offset(inset, baseline);
    final end = Offset(size.width - inset, baseline);
    final path = Path()..moveTo(start.dx, start.dy);
    Offset pointAt(double t) {
      final inverse = 1 - t;
      return Offset(
        inverse * inverse * start.dx +
            2 * inverse * t * peak.dx +
            t * t * end.dx,
        inverse * inverse * start.dy +
            2 * inverse * t * peak.dy +
            t * t * end.dy,
      );
    }

    path.quadraticBezierTo(peak.dx, peak.dy, end.dx, end.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    if (phase == _SolarPhase.day) {
      final progressPath = Path()..moveTo(start.dx, start.dy);
      final stop = progress.clamp(0.0, 1.0);
      for (var index = 1; index <= 36; index++) {
        final point = pointAt(stop * index / 36);
        progressPath.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(
        progressPath,
        Paint()
          ..color = activeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }

    if (phase == _SolarPhase.night) {
      final moon = moonAtEnd ? end : start;
      final moonShape = Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: moon, radius: 8)),
        Path()
          ..addOval(Rect.fromCircle(center: moon.translate(4, -3), radius: 8)),
      );
      canvas.drawPath(moonShape, Paint()..color = sunColor);
    } else {
      final sun = phase == _SolarPhase.day
          ? pointAt(progress)
          : start.translate(0, -8);
      canvas.drawCircle(
        sun,
        phase == _SolarPhase.dawn ? 17 : 13,
        Paint()..color = sunColor.withValues(alpha: 0.2),
      );
      canvas.drawCircle(sun, 7, Paint()..color = sunColor);
      canvas.drawCircle(sun, 3, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _SolarTrajectoryPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.phase != phase ||
      oldDelegate.moonAtEnd != moonAtEnd ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.sunColor != sunColor;
}
