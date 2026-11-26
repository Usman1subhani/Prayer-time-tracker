import 'package:flutter/material.dart';

import '../../core/app_settings.dart';
import '../prayer_times/prayer_calculator.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    required this.settings,
    required this.now,
    required this.onChangeLocation,
    super.key,
  });

  final AppSettings settings;
  final DateTime now;
  final VoidCallback onChangeLocation;

  PrayerSchedule? get _schedule {
    if (settings.latitude == null || settings.longitude == null) return null;
    var schedule = PrayerCalculator.calculate(
      latitude: settings.latitude!,
      longitude: settings.longitude!,
      date: now,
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
    final schedule = _schedule;
    final next = schedule?.nextPrayerAfter(now);
    final remaining = next == null ? null : next.time.difference(now);

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
          sliver: SliverToBoxAdapter(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Assalamu Alaikum',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      TextButton.icon(
                        onPressed: onChangeLocation,
                        icon: const Icon(Icons.location_on_outlined, size: 18),
                        label: Text(
                          settings.locationName ?? 'Set your location',
                        ),
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.notifications_none),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(20),
          sliver: SliverToBoxAdapter(
            child: Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: next == null
                    ? const Text('All prayers are complete for today.')
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Next prayer',
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            next.name,
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _formatTime(next.time),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 14),
                          LinearProgressIndicator(
                            value: _progress(now, schedule, next),
                          ),
                          const SizedBox(height: 8),
                          Text(_remainingText(remaining)),
                        ],
                      ),
              ),
            ),
          ),
        ),
        if (schedule != null)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                final prayer = schedule.prayers[index];
                final isNext = next?.name == prayer.name;
                return Card(
                  color: isNext
                      ? Theme.of(context).colorScheme.secondaryContainer
                      : null,
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Icon(_prayerIcon(prayer.name)),
                    ),
                    title: Text(
                      prayer.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    trailing: Text(
                      _formatTime(prayer.time),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                );
              }, childCount: schedule.prayers.length),
            ),
          ),
        if (schedule == null)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.location_off_outlined, size: 48),
                  const SizedBox(height: 12),
                  const Text('Location is required'),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: onChangeLocation,
                    child: const Text('Choose location'),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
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

  static String _remainingText(Duration? remaining) {
    if (remaining == null) return '';
    final hours = remaining.inHours;
    final minutes = remaining.inMinutes.remainder(60);
    return hours > 0
        ? 'Remaining  $hours hr $minutes min'
        : 'Remaining  $minutes min';
  }

  static double _progress(
    DateTime now,
    PrayerSchedule? schedule,
    PrayerTimeEntry next,
  ) {
    if (schedule == null) return 0;
    final index = schedule.prayers.indexWhere((item) => item.name == next.name);
    if (index <= 0) return 0.5;
    final start = schedule.prayers[index - 1].time;
    final total = next.time.difference(start).inSeconds;
    if (total <= 0) return 0;
    final elapsed = now.difference(start).inSeconds;
    return (elapsed / total).clamp(0.0, 1.0);
  }

  static IconData _prayerIcon(String name) {
    switch (name) {
      case 'Fajr':
        return Icons.wb_twilight;
      case 'Dhuhr':
        return Icons.wb_sunny_outlined;
      case 'Asr':
        return Icons.light_mode_outlined;
      case 'Maghrib':
        return Icons.nights_stay_outlined;
      default:
        return Icons.dark_mode_outlined;
    }
  }
}
