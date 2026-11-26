import 'package:flutter/material.dart';

import '../../core/app_settings.dart';
import 'prayer_calculator.dart';

class PrayerTimesScreen extends StatelessWidget {
  const PrayerTimesScreen({
    required this.settings,
    required this.now,
    super.key,
  });

  final AppSettings settings;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    if (settings.latitude == null || settings.longitude == null) {
      return const Center(child: Text('Set a location to view prayer times.'));
    }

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

    return CustomScrollView(
      slivers: [
        SliverAppBar(title: const Text('Prayer times'), pinned: true),
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate((context, index) {
              final prayer = schedule.prayers[index];
              final next = schedule.nextPrayerAfter(now);
              final isNext = next?.name == prayer.name;
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                color: isNext
                    ? Theme.of(context).colorScheme.primaryContainer
                    : null,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 8,
                  ),
                  title: Text(
                    prayer.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    isNext ? 'Next prayer' : '',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  trailing: Text(
                    _format(prayer.time),
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              );
            }, childCount: schedule.prayers.length),
          ),
        ),
      ],
    );
  }

  String _format(DateTime time) {
    final hour = time.hour > 12
        ? time.hour - 12
        : (time.hour == 0 ? 12 : time.hour);
    final suffix = time.hour >= 12 ? 'PM' : 'AM';
    return '$hour:${time.minute.toString().padLeft(2, '0')} $suffix';
  }
}
