import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/app_settings.dart';
import '../../core/notification_service.dart';
import '../prayer_times/prayer_calculator.dart';
import '../assistant/assistant_screen.dart';
import '../assistant/command_parser.dart';
import '../home/home_screen.dart';
import '../prayer_times/prayer_times_screen.dart';
import '../qibla/qibla_screen.dart';
import '../settings/azan_audio_screen.dart';
import '../settings/dua_after_screen.dart';
import '../settings/settings_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({required this.settings, super.key});

  final AppSettings settings;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const _assistantEnabled = bool.fromEnvironment(
    'ENABLE_ASSISTANT',
    defaultValue: true,
  );
  static const _qiblaTabIndex = _assistantEnabled ? 3 : 2;
  static const _settingsTabIndex = _assistantEnabled ? 4 : 3;

  final Geocoding _geocoding = Geocoding();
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
    unawaited(_refreshSavedCurrentLocationName());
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

  void _selectTab(int index) {
    if (index == _selectedIndex) return;
    setState(() {
      _tabHistory.add(_selectedIndex);
      _selectedIndex = index;
    });
  }

  Future<void> _navigateFromAssistant(VoiceAction action) async {
    switch (action.type) {
      case VoiceActionType.openHome:
        _selectTab(0);
      case VoiceActionType.openPrayerTimes:
        _selectTab(1);
      case VoiceActionType.openQibla:
        _selectTab(_qiblaTabIndex);
      case VoiceActionType.openPrayerSettings:
        _selectTab(_settingsTabIndex);
      case VoiceActionType.openAzanAudio:
        _selectTab(_settingsTabIndex);
        unawaited(
          Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (context) => AzanAudioScreen(
                settings: widget.settings,
                onSettingsChanged: _scheduleNotifications,
              ),
            ),
          ),
        );
      case VoiceActionType.openDuaAfterAzan:
      case VoiceActionType.playDuaRecitation:
        _selectTab(_settingsTabIndex);
        unawaited(
          Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (context) => DuaAfterScreen(
                settings: widget.settings,
                onSettingsChanged: _scheduleNotifications,
                initialSection: action.value ?? 'All',
                autoplay: action.type == VoiceActionType.playDuaRecitation,
              ),
            ),
          ),
        );
      case VoiceActionType.openLocationOptions:
        _selectTab(_settingsTabIndex);
        await _showLocationOptions();
      case VoiceActionType.useCurrentLocation:
        await _setCurrentLocation();
      case VoiceActionType.setLocation:
        final name = action.value;
        if (name == null || name.isEmpty) {
          throw ArgumentError('A location name is required.');
        }
        await _setLocationByName(name);
      default:
        throw StateError('This command does not navigate to a screen.');
    }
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
        title: const Text('Exit Azan Plus Dua?'),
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
      await _setCurrentLocation();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Bad state: ', '')),
        ),
      );
    }
  }

  Future<void> _setCurrentLocation() async {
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
    final locationName = await _reverseGeocode(
      position.latitude,
      position.longitude,
    );
    await widget.settings.setLocation(
      name: locationName ?? 'Current location',
      latitude: position.latitude,
      longitude: position.longitude,
    );
    await _scheduleNotifications();
    if (locationName == null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Location saved, but the city name could not be found.',
          ),
        ),
      );
    }
  }

  Future<void> _setLocationByName(String name) async {
    final matches = await _geocoding
        .locationFromAddress(name)
        .timeout(const Duration(seconds: 8));
    if (matches.isEmpty) {
      throw StateError('No matching location was found for "$name".');
    }

    await widget.settings.setLocation(
      name: name,
      latitude: matches.first.latitude,
      longitude: matches.first.longitude,
    );
    await _scheduleNotifications();
  }

  Future<String?> _reverseGeocode(double latitude, double longitude) async {
    try {
      final placemarks = await _geocoding
          .placemarkFromCoordinates(latitude, longitude)
          .timeout(const Duration(seconds: 8));
      if (placemarks.isEmpty) return null;

      final placemark = placemarks.first;
      for (final name in [
        placemark.locality,
        placemark.subAdministrativeArea,
        placemark.administrativeArea,
        placemark.country,
      ]) {
        final trimmed = name?.trim();
        if (trimmed != null && trimmed.isNotEmpty) return trimmed;
      }
      return null;
    } on PlatformException catch (error) {
      debugPrint('Reverse geocoding failed: ${error.message}');
      return null;
    } on TimeoutException {
      debugPrint('Reverse geocoding timed out.');
      return null;
    }
  }

  Future<void> _refreshSavedCurrentLocationName() async {
    final latitude = widget.settings.latitude;
    final longitude = widget.settings.longitude;
    if (widget.settings.locationName != 'Current location' ||
        latitude == null ||
        longitude == null) {
      return;
    }

    final locationName = await _reverseGeocode(latitude, longitude);
    if (locationName == null ||
        !mounted ||
        widget.settings.locationName != 'Current location' ||
        widget.settings.latitude != latitude ||
        widget.settings.longitude != longitude) {
      return;
    }
    await widget.settings.setLocation(
      name: locationName,
      latitude: latitude,
      longitude: longitude,
    );
  }

  Future<void> _setManualLocation() async {
    final savedLocationName = widget.settings.locationName;
    final savedLatitude = widget.settings.latitude;
    final savedLongitude = widget.settings.longitude;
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
    if (values[0].isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter a city or location name.')),
        );
      }
      return;
    }

    var lat = double.tryParse(values[1]);
    var lon = double.tryParse(values[2]);
    final cityChanged = values[0] != savedLocationName;
    final coordinatesUnchanged = lat == savedLatitude && lon == savedLongitude;

    if ((lat == null && lon == null) || (cityChanged && coordinatesUnchanged)) {
      try {
        final matches = await _geocoding
            .locationFromAddress(values[0])
            .timeout(const Duration(seconds: 8));
        if (matches.isEmpty) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'No matching location was found. Try another name.',
                ),
              ),
            );
          }
          return;
        }
        lat = matches.first.latitude;
        lon = matches.first.longitude;
      } on PlatformException catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error.message ?? 'The location search service is unavailable.',
            ),
          ),
        );
        return;
      } on TimeoutException {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location search timed out. Try again.'),
          ),
        );
        return;
      }
    } else if (lat == null || lon == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Enter both latitude and longitude, or search by city.',
            ),
          ),
        );
      }
      return;
    }

    if (lat < -90 || lat > 90 || lon < -180 || lon > 180) {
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
    final compactNavigation = MediaQuery.sizeOf(context).width < 380;
    final screens = [
      HomeScreen(
        settings: widget.settings,
        now: _now,
        onChangeLocation: _showLocationOptions,
        onShowPrayerTimes: () => _selectTab(1),
        onOpenSettings: () => _selectTab(_settingsTabIndex),
      ),
      PrayerTimesScreen(
        settings: widget.settings,
        now: _now,
        onOpenSettings: () => _selectTab(_settingsTabIndex),
      ),
      if (_assistantEnabled)
        AssistantScreen(
          settings: widget.settings,
          onNavigate: _navigateFromAssistant,
          onSettingsChanged: _scheduleNotifications,
        ),
      QiblaScreen(
        settings: widget.settings,
        onChangeLocation: _showLocationOptions,
      ),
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
      bottomNavigationBar: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1,
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _selectTab,
          labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
          destinations: [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.access_time),
              label: compactNavigation ? 'Pray' : 'Prayers',
            ),
            if (_assistantEnabled)
              NavigationDestination(
                icon: Icon(Icons.chat_bubble_outline),
                label: compactNavigation ? 'Assist' : 'Assistant',
              ),
            NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore),
              label: 'Qibla',
            ),
            NavigationDestination(
              icon: Icon(Icons.tune),
              label: compactNavigation ? 'Setup' : 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}
