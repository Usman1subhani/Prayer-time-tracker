import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/app_settings.dart';
import '../../core/notification_service.dart';
import '../prayer_times/prayer_calculator.dart';
import '../assistant/assistant_screen.dart';
import '../home/home_screen.dart';
import '../prayer_times/prayer_times_screen.dart';
import '../qibla/qibla_screen.dart';
import '../settings/azan_audio_screen.dart';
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
  final List<int> _tabHistory = [];
  bool _exitDialogOpen = false;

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
      adhanAudio: widget.settings.adhanAudioResourceName,
      adhanVolume: widget.settings.adhanVolume,
    );
  }

  Future<void> _configureAudioVolume(double volume) {
    return NotificationService.configureAudio(
      adhanEnabled: widget.settings.adhanEnabled,
      duaEnabled: widget.settings.duaEnabled,
      adhanMode: widget.settings.adhanMode,
      adhanAudio: widget.settings.adhanAudioResourceName,
      adhanVolume: volume,
    );
  }

  void _selectTab(int index) {
    if (index == _selectedIndex) return;
    setState(() {
      _tabHistory.add(_selectedIndex);
      _selectedIndex = index;
    });
  }

  Future<void> _openAudioSettings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => AzanAudioScreen(
          settings: widget.settings,
          onSettingsChanged: _scheduleNotifications,
        ),
      ),
    );
  }

  Future<void> _handleSystemBack() async {
    if (_tabHistory.isNotEmpty) {
      setState(() => _selectedIndex = _tabHistory.removeLast());
      return;
    }
    if (_selectedIndex != 0) {
      setState(() => _selectedIndex = 0);
      return;
    }
    if (_exitDialogOpen || !mounted) return;

    _exitDialogOpen = true;
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exit Subhani?'),
        content: const Text('Are you sure you want to exit the app?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Stay'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Exit'),
          ),
        ],
      ),
    );
    _exitDialogOpen = false;
    if (shouldExit == true && mounted) await SystemNavigator.pop();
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
        onShowPrayerTimes: () => _selectTab(1),
        onOpenSettings: () => _selectTab(4),
        onAudioSettingsChanged: _scheduleNotifications,
        onAdhanVolumeChanged: _configureAudioVolume,
      ),
      PrayerTimesScreen(
        settings: widget.settings,
        now: _now,
        onOpenSettings: () => _selectTab(4),
        onOpenAudioSettings: _openAudioSettings,
      ),
      QiblaScreen(
        settings: widget.settings,
        onChangeLocation: _showLocationOptions,
      ),
      AssistantScreen(settings: widget.settings, now: _now),
      SettingsScreen(
        settings: widget.settings,
        onChangeLocation: _showLocationOptions,
      ),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: PopScope<Object?>(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) unawaited(_handleSystemBack());
          },
          child: IndexedStack(index: _selectedIndex, children: screens),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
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
