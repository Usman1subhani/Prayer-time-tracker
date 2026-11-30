import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/app_settings.dart';
import '../prayer_times/prayer_calculator.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({required this.settings, super.key});

  final AppSettings settings;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pages = PageController();
  int _page = 0;
  bool _locating = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _goToPage(int page) async {
    setState(() => _page = page);
    await _pages.animateToPage(
      page,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _restoreSetup() async {
    if (!widget.settings.hasLocation) {
      _showMessage('No saved setup was found on this device.');
      return;
    }
    await widget.settings.completeOnboarding();
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _locating = true);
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
      if (mounted) setState(() {});
    } catch (error) {
      _showMessage(error.toString().replaceFirst('Bad state: ', ''));
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _enterLocationManually() async {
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
        title: const Text('Enter your location'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'City or place'),
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: latitude,
                decoration: const InputDecoration(labelText: 'Latitude'),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
              ),
              const SizedBox(height: 12),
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
            child: const Text('Save location'),
          ),
        ],
      ),
    );
    name.dispose();
    latitude.dispose();
    longitude.dispose();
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
      _showMessage('Enter a location name and valid coordinates.');
      return;
    }

    await widget.settings.setLocation(
      name: values[0],
      latitude: lat,
      longitude: lon,
    );
    if (mounted) setState(() {});
  }

  Future<void> _finishSetup() async {
    if (!widget.settings.hasLocation) {
      _showMessage('Choose your location to calculate prayer times.');
      return;
    }
    await widget.settings.completeOnboarding();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 12),
              child: Row(
                children: [
                  if (_page > 0)
                    IconButton(
                      onPressed: () => _goToPage(_page - 1),
                      icon: const Icon(Icons.arrow_back),
                      tooltip: 'Back',
                    )
                  else
                    const SizedBox(width: 48),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        3,
                        (index) => AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: index == _page ? 28 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: index <= _page
                                ? theme.colorScheme.primary
                                : theme.colorScheme.outline.withValues(
                                    alpha: 0.35,
                                  ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Text(
                    '${_page + 1}/3',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _welcomePage(context),
                  _benefitsPage(context),
                  _setupPage(context),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _welcomePage(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 12, 28, 28),
      child: Column(
        children: [
          const Spacer(),
          Container(
            width: 116,
            height: 116,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: theme.colorScheme.tertiaryContainer,
              border: Border.all(color: theme.colorScheme.secondary, width: 2),
            ),
            child: Icon(
              Icons.nightlight_round,
              size: 58,
              color: theme.colorScheme.secondary,
            ),
          ),
          const SizedBox(height: 28),
          Text(
            'SUBHANI',
            style: theme.textTheme.headlineMedium?.copyWith(
              letterSpacing: 8,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'A companion for every prayer',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 32),
          Text(
            'إِنَّ الصَّلَاةَ كَانَتْ عَلَى الْمُؤْمِنِينَ كِتَابًا مَوْقُوتًا',
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.colorScheme.secondary,
              height: 1.8,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Prayer is prescribed for believers at appointed times.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontStyle: FontStyle.italic,
            ),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _goToPage(1),
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Begin your journey'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _benefitsPage(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Center(
              child: Container(
                height: 210,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Center(
                  child: Icon(
                    Icons.mosque_rounded,
                    size: 104,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ),
          ),
          _featureRow(
            context,
            Icons.notifications_active_outlined,
            'Intelligent Adhan Automation',
            'Choose how Adhan and Dua play at prayer time.',
          ),
          const SizedBox(height: 12),
          _featureRow(
            context,
            Icons.menu_book_outlined,
            'Automatic Dua After Adhan',
            'Keep the post-Adhan supplication close at hand.',
          ),
          const SizedBox(height: 24),
          Text(
            'Never Miss a Moment of Devotion',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Set your location and prayer preferences to make Subhani yours.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => _goToPage(2),
            icon: const Icon(Icons.arrow_forward),
            label: const Text('Continue'),
          ),
          TextButton(
            onPressed: _restoreSetup,
            child: const Text('Already configured? Restore settings'),
          ),
        ],
      ),
    );
  }

  Widget _featureRow(
    BuildContext context,
    IconData icon,
    String title,
    String body,
  ) {
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          foregroundColor: theme.colorScheme.primary,
          child: Icon(icon),
        ),
        title: Text(title, style: theme.textTheme.titleSmall),
        subtitle: Text(body),
      ),
    );
  }

  Widget _setupPage(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
      children: [
        Text(
          'Set Your Sacred Rhythm',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Prayer times and Qibla depend on your location and calculation preferences.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 20),
        _locationCard(context),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Calculation authority',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: widget.settings.calculationMethod,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Prayer calculation method',
                  ),
                  items: PrayerCalculator.methods.entries
                      .map(
                        (entry) => DropdownMenuItem(
                          value: entry.key,
                          child: Text(
                            entry.value,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) async {
                    if (value == null) return;
                    await widget.settings.setCalculationMethod(value);
                    if (mounted) setState(() {});
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Asr jurisprudence', style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  'Choose the shadow-length rule used for Asr.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('Hanafi')),
                    ButtonSegment(value: false, label: Text('Standard')),
                  ],
                  selected: {widget.settings.hanafiAsr},
                  onSelectionChanged: (selection) async {
                    await widget.settings.setHanafiAsr(selection.first);
                    if (mounted) setState(() {});
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: SwitchListTile(
            secondary: Icon(
              Icons.notifications_active_outlined,
              color: theme.colorScheme.secondary,
            ),
            title: const Text('Automatic Adhan playback'),
            subtitle: const Text(
              'Play your selected Adhan at each prayer time.',
            ),
            value: widget.settings.adhanEnabled,
            onChanged: (value) async {
              await widget.settings.setAdhanEnabled(value);
              if (mounted) setState(() {});
            },
          ),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _finishSetup,
          icon: const Icon(Icons.check),
          label: const Text('Complete setup & enter Subhani'),
        ),
        TextButton(
          onPressed: () => _goToPage(1),
          child: const Text('Back to introduction'),
        ),
      ],
    );
  }

  Widget _locationCard(BuildContext context) {
    final theme = Theme.of(context);
    final location = widget.settings.locationName;
    final coordinates = widget.settings.latitude == null
        ? null
        : '${widget.settings.latitude!.toStringAsFixed(4)}, '
              '${widget.settings.longitude!.toStringAsFixed(4)}';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text('Prayer location', style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              location ?? 'Location not set',
              style: theme.textTheme.titleSmall,
            ),
            if (coordinates != null)
              Text(
                coordinates,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _locating ? null : _useCurrentLocation,
                  icon: _locating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location),
                  label: Text(_locating ? 'Finding location' : 'Use GPS'),
                ),
                TextButton.icon(
                  onPressed: _enterLocationManually,
                  icon: const Icon(Icons.edit_location_alt_outlined),
                  label: const Text('Enter manually'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
