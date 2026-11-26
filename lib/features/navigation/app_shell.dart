import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/app_settings.dart';
import '../../core/notification_service.dart';
import '../prayer_times/prayer_calculator.dart';
import '../assistant/assistant_screen.dart';
import '../home/home_screen.dart';
import '../prayer_times/prayer_times_screen.dart';
import '../qibla/qibla_screen.dart';
import '../settings/settings_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({required this.settings, super.key});

  final AppSettings settings;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late DateTime _now;
  late final Timer _clock;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    _scheduleNotifications();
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
      adhanVolume: widget.settings.adhanVolume,
    );
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  Future<void> _useCurrentLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw StateError('Turn on location services and try again.');
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw StateError('Location permission was denied.');
      }
      if (permission == LocationPermission.deniedForever) {
        throw StateError(
          'Location permission is disabled. Enable it in system settings.',
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      await widget.settings.setLocation(
        name: 'Current location',
        latitude: position.latitude,
        longitude: position.longitude,
      );
      await _scheduleNotifications();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Bad state: ', '')),
        ),
      );
    }
  }

  Future<void> _setManualLocation() async {
    final name = TextEditingController(text: widget.settings.locationName);
    final latitude = TextEditingController(
      text: widget.settings.latitude?.toString() ?? '',
    );
    final longitude = TextEditingController(
      text: widget.settings.longitude?.toString() ?? '',
    );

    final values = await showDialog<List<String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Set location'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'City or location'),
              textCapitalization: TextCapitalization.words,
            ),
            TextField(
              controller: latitude,
              decoration: const InputDecoration(labelText: 'Latitude'),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
            ),
            TextField(
              controller: longitude,
              decoration: const InputDecoration(labelText: 'Longitude'),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, [
              name.text.trim(),
              latitude.text.trim(),
              longitude.text.trim(),
            ]),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (values == null) return;
    final lat = double.tryParse(values[1]);
    final lon = double.tryParse(values[2]);
    if (values[0].isEmpty ||
        lat == null ||
        lon == null ||
        lat < -90 ||
        lat > 90 ||
        lon < -180 ||
        lon > 180) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Enter a location name and valid coordinates.'),
          ),
        );
      }
      return;
    }

    await widget.settings.setLocation(
      name: values[0],
      latitude: lat,
      longitude: lon,
    );
    await _scheduleNotifications();
  }

  Future<void> _showLocationOptions() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.my_location),
              title: const Text('Use current location'),
              onTap: () {
                Navigator.pop(context);
                _useCurrentLocation();
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_location_alt_outlined),
              title: const Text('Enter coordinates manually'),
              onTap: () {
                Navigator.pop(context);
                _setManualLocation();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(
        settings: widget.settings,
        now: _now,
        onChangeLocation: _showLocationOptions,
      ),
      PrayerTimesScreen(settings: widget.settings, now: _now),
      QiblaScreen(settings: widget.settings),
      AssistantScreen(settings: widget.settings, now: _now),
      SettingsScreen(
        settings: widget.settings,
        onChangeLocation: _showLocationOptions,
      ),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(index: _selectedIndex, children: screens),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.access_time),
            label: 'Prayer times',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Qibla',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            label: 'Assistant',
          ),
          NavigationDestination(icon: Icon(Icons.tune), label: 'Settings'),
        ],
      ),
    );
  }
}
