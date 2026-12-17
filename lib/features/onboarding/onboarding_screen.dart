import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/app_settings.dart';
import '../prayer_times/prayer_calculator.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({required this.settings, super.key});

  final AppSettings settings;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  static const _actionGradient = [Color(0xFFFFE58B), Color(0xFFD4AF37)];
  static const _actionForeground = Color(0xFF172018);

  final PageController _pages = PageController();
  Geocoding? _geocoding;
  late final AnimationController _locationAttentionController;
  late final Animation<double> _locationAttention;
  int _page = 0;
  bool _locating = false;

  Geocoding get _locationGeocoder => _geocoding ??= Geocoding();

  @override
  void initState() {
    super.initState();
    _locationAttentionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _locationAttention = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: 1), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 1, end: 0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 0, end: 1), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 1, end: 0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 0, end: 1), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 1, end: 0), weight: 1),
    ]).animate(_locationAttentionController);
  }

  @override
  void dispose() {
    _pages.dispose();
    _locationAttentionController.dispose();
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
      var locationName = 'Current location';
      String? geocodingMessage;
      try {
        final placemarks = await _locationGeocoder.placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );
        if (placemarks.isNotEmpty) {
          final placemark = placemarks.first;
          final nameParts =
              [
                    placemark.locality,
                    placemark.subAdministrativeArea,
                    placemark.administrativeArea,
                    placemark.country,
                  ]
                  .whereType<String>()
                  .map((part) => part.trim())
                  .where((part) => part.isNotEmpty)
                  .toSet()
                  .toList();
          if (nameParts.isNotEmpty) {
            locationName = nameParts.take(2).join(', ');
          } else {
            geocodingMessage =
                'GPS location was found, but no place name was available.';
          }
        } else {
          geocodingMessage =
              'GPS location was found, but no place name was available.';
        }
      } on PlatformException {
        geocodingMessage =
            'GPS location was found, but its place name could not be resolved.';
      }
      await widget.settings.setLocation(
        name: locationName,
        latitude: position.latitude,
        longitude: position.longitude,
      );
      if (mounted) {
        setState(() {});
        if (geocodingMessage != null) _showMessage(geocodingMessage);
      }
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
                decoration: const InputDecoration(
                  labelText: 'City or place',
                  helperText: 'Enter a city, or add coordinates below.',
                ),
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
            child: const Text('Search / save location'),
          ),
        ],
      ),
    );
    name.dispose();
    latitude.dispose();
    longitude.dispose();
    if (values == null) return;

    if (values[0].isEmpty) {
      _showMessage('Enter a city or place name.');
      return;
    }

    var lat = double.tryParse(values[1]);
    var lon = double.tryParse(values[2]);
    if (lat == null && lon == null) {
      try {
        final matches = await _locationGeocoder.locationFromAddress(values[0]);
        if (matches.isEmpty) {
          _showMessage('No matching location was found. Try another name.');
          return;
        }
        lat = matches.first.latitude;
        lon = matches.first.longitude;
      } on PlatformException catch (error) {
        _showMessage(
          error.message ?? 'The location search service is unavailable.',
        );
        return;
      }
    } else if (lat == null || lon == null) {
      _showMessage('Enter both latitude and longitude, or search by city.');
      return;
    }

    final double selectedLatitude = lat;
    final double selectedLongitude = lon;
    if (selectedLatitude < -90 ||
        selectedLatitude > 90 ||
        selectedLongitude < -180 ||
        selectedLongitude > 180) {
      _showMessage('Enter valid coordinates for the selected location.');
      return;
    }

    await widget.settings.setLocation(
      name: values[0],
      latitude: selectedLatitude,
      longitude: selectedLongitude,
    );
    if (mounted) setState(() {});
  }

  Future<void> _finishSetup() async {
    if (!widget.settings.hasLocation) {
      _locationAttentionController.forward(from: 0);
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
      body: Stack(
        children: [
          Positioned.fill(
            child: ColoredBox(color: theme.scaffoldBackgroundColor),
          ),
          if (_page == 0 || _page == 2)
            Positioned.fill(
              child: Opacity(
                opacity: theme.brightness == Brightness.dark ? 0.24 : 0.07,
                child: Image.asset(
                  'lib/assets/Images/onboarding_geometric_pattern.png',
                  fit: BoxFit.fitWidth,
                  repeat: ImageRepeat.repeatY,
                  alignment: Alignment.topCenter,
                ),
              ),
            ),
          SafeArea(
            child: Column(
              children: [
                if (_page != 1)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 18, 24, 12),
                    child: _page == 2
                        ? _setupProgressHeader(context)
                        : Row(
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
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    width: index == _page ? 28 : 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: index <= _page
                                          ? theme.colorScheme.primary
                                          : theme.colorScheme.outline
                                                .withValues(alpha: 0.35),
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
        ],
      ),
    );
  }

  Widget _setupProgressHeader(BuildContext context) {
    final theme = Theme.of(context);
    final gold = theme.colorScheme.secondary;
    return Column(
      children: [
        Row(
          children: [
            Icon(Icons.auto_awesome, size: 18, color: gold),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'STEP 2 OF 2 • PERSONALIZE YOUR SCHEDULE',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: gold,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '100%',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 5,
            child: Row(
              children: [
                Expanded(flex: 2, child: ColoredBox(color: gold)),
                Expanded(child: ColoredBox(color: theme.colorScheme.primary)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _welcomePage(BuildContext context) {
    final theme = Theme.of(context);
    final compact = MediaQuery.sizeOf(context).height < 740;
    final logoSize = compact ? 92.0 : 124.0;
    final gold = theme.colorScheme.secondary;
    final muted = theme.colorScheme.onSurfaceVariant;
    final isDark = theme.brightness == Brightness.dark;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(22, 0, 22, compact ? 14 : 20),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: logoSize * 1.65,
                        height: logoSize * 1.65,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              theme.colorScheme.primary.withValues(
                                alpha: isDark ? 0.28 : 0.12,
                              ),
                              gold.withValues(alpha: isDark ? 0.2 : 0.1),
                              gold.withValues(alpha: 0),
                            ],
                            stops: const [0, 0.56, 1],
                          ),
                        ),
                      ),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(26),
                        child: Image.asset(
                          isDark
                              ? 'lib/assets/Images/Azan&Dua_logo_dark.png'
                              : 'lib/assets/Images/Azan&Dua_logo_light.png',
                          width: logoSize,
                          height: logoSize,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: compact ? 8 : 14),
                  Text(
                    'AZAN PLUS DUA',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontSize: compact ? 26 : 30,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: _goldRule(gold)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'Azan + Dua',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: gold,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                      Expanded(child: _goldRule(gold)),
                    ],
                  ),
                ],
              ),
              _verseCard(context, gold, compact: compact),
              SizedBox(height: compact ? 10 : 16),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: _actionGradient,
                    ),
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: [
                      BoxShadow(
                        color: gold.withValues(alpha: 0.24),
                        blurRadius: 22,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _goToPage(1),
                      borderRadius: BorderRadius.circular(32),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'BEGIN YOUR JOURNEY',
                                  maxLines: 1,
                                  softWrap: false,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: _actionForeground,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 2,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              color: _actionForeground,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(height: compact ? 12 : 18),
              Container(
                width: 140,
                height: 3,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      theme.colorScheme.primary.withValues(alpha: 0),
                      theme.colorScheme.primary,
                      theme.colorScheme.primary.withValues(alpha: 0),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(3),
                  boxShadow: [
                    BoxShadow(
                      color: theme.colorScheme.primary.withValues(alpha: 0.35),
                      blurRadius: 10,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'v2.4.0 • Enterprise Spiritual Suite',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: muted,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _verseCard(BuildContext context, Color gold, {required bool compact}) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 18 : 24,
            vertical: compact ? 14 : 20,
          ),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : theme.colorScheme.outline.withValues(alpha: 0.24),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'إِنَّ الصَّلَاةَ كَانَتْ عَلَى الْمُؤْمِنِينَ\nكِتَابًا مَوْقُوتًا',
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: gold,
                  fontSize: compact ? 23 : 27,
                  height: 1.55,
                ),
              ),
              SizedBox(height: compact ? 8 : 14),
              Row(
                children: [
                  Expanded(child: _goldRule(gold.withValues(alpha: 0.42))),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Icon(Icons.star, size: 12, color: gold),
                  ),
                  Expanded(child: _goldRule(gold.withValues(alpha: 0.42))),
                ],
              ),
              SizedBox(height: compact ? 8 : 12),
              Text(
                '“Indeed, prayer has been decreed upon the believers a decree of specified times.”',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.82),
                  fontStyle: FontStyle.italic,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'SURAH AN-NISA • 4:103',
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.brightness == Brightness.dark
                      ? const Color(0xFFB7D2C7)
                      : theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _goldRule(Color color) => Container(height: 1, color: color);

  Widget _benefitsPage(BuildContext context) {
    final theme = Theme.of(context);
    final compact = MediaQuery.sizeOf(context).height < 740;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.only(bottom: compact ? 8 : 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _mosqueBanner(context, height: compact ? 128 : 150),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(height: compact ? 12 : 16),
                      _featureRow(
                        context,
                        Icons.volume_up_rounded,
                        'Intelligent Azan Automation',
                        'Adaptive volume & dignified acoustic pacing',
                      ),
                      SizedBox(height: compact ? 10 : 12),
                      _duaFeatureCard(context),
                      SizedBox(height: compact ? 14 : 18),
                      Text(
                        'Never Miss a Moment of Devotion',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          height: 1.55,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Experience punctual, automated Azan recitations followed '
                        'seamlessly by the traditional Dua after Azan, tailored to your '
                        'precise geographic coordinates.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _gradientContinueButton(context),
              TextButton(
                onPressed: _restoreSetup,
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Icon(
                      Icons.history_rounded,
                      size: 18,
                      color: theme.colorScheme.secondary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Already configured? ',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      'Restore settings',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.secondary,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _mosqueBanner(BuildContext context, {required double height}) {
    final theme = Theme.of(context);
    return SizedBox(
      key: const ValueKey('onboarding-mosque-banner'),
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'lib/assets/Images/onboarding_mosque_interior.jpg',
            fit: BoxFit.cover,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  theme.scaffoldBackgroundColor.withValues(alpha: 0.78),
                ],
                stops: const [0.52, 1],
              ),
            ),
          ),
          Positioned(
            left: 14,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor.withValues(alpha: 0.82),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 3,
                    backgroundColor: theme.brightness == Brightness.dark
                        ? const Color(0xFF4ADEB0)
                        : theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'SANCTUARY SYNC • ACTIVE',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                    ),
                  ),
                ],
              ),
            ),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: theme.colorScheme.secondary.withValues(alpha: 0.2),
            foregroundColor: theme.colorScheme.secondary,
            child: Icon(icon, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  body,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 3,
            height: 22,
            decoration: BoxDecoration(
              color: theme.colorScheme.secondary,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _duaFeatureCard(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: primary.withValues(alpha: 0.2),
                foregroundColor: primary,
                child: const Icon(Icons.menu_book_rounded, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Automatic Dua After Azan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Seamless spiritual transition',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.verified_outlined, color: theme.colorScheme.secondary),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'DUA AL-\nWASILAH',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.secondary,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: Text(
                        'اللَّهُمَّ رَبَّ هَذِهِ الدَّعْوَةِ التَّامَّةِ',
                        textAlign: TextAlign.right,
                        textDirection: TextDirection.rtl,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: primary,
                          fontSize: 20,
                          height: 1.6,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '“O Allah, Lord of this perfect call and established prayer...”',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _gradientContinueButton(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 54),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: _actionGradient,
          ),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _goToPage(2),
            borderRadius: BorderRadius.circular(30),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'CONTINUE',
                        maxLines: 1,
                        softWrap: false,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: _actionForeground,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: _actionForeground,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _setupPage(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Set Your Sacred Rhythm',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'مواقيت',
              textDirection: TextDirection.rtl,
              style: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.secondary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Prayer timings and Qibla accuracy require your geographic '
          'coordinates and preferred calculation jurisprudence.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 16),
        _locationCard(context),
        const SizedBox(height: 16),
        Row(
          children: [
            Icon(Icons.menu_book_rounded, color: theme.colorScheme.secondary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Calculation Authority',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              'STANDARD SETUP',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _calculationAuthorityCard(context),
        const SizedBox(height: 16),
        _jurisprudenceCard(context),
        const SizedBox(height: 16),
        _adhanPlaybackCard(context),
        const SizedBox(height: 20),
        _premiumSetupButton(context),
        const SizedBox(height: 4),
        TextButton.icon(
          onPressed: () => _goToPage(1),
          icon: const Icon(Icons.arrow_back_rounded),
          label: const Text('Back to previous step'),
          style: TextButton.styleFrom(
            foregroundColor: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _locationCard(BuildContext context) {
    final theme = Theme.of(context);
    final latitude = widget.settings.latitude;
    final longitude = widget.settings.longitude;
    final coordinates = latitude == null || longitude == null
        ? null
        : '${latitude.abs().toStringAsFixed(4)}° '
              '${latitude >= 0 ? 'N' : 'S'}, '
              '${longitude.abs().toStringAsFixed(4)}° '
              '${longitude >= 0 ? 'E' : 'W'}';
    final bearing = latitude == null || longitude == null
        ? null
        : qiblaBearing(latitude, longitude);
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: AnimatedBuilder(
          animation: _locationAttentionController,
          builder: (context, child) {
            final attention = _locationAttention.value;
            return Container(
              key: const ValueKey('onboarding-location-card'),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Color.lerp(
                  theme.colorScheme.surface.withValues(alpha: 0.82),
                  theme.colorScheme.errorContainer.withValues(alpha: 0.82),
                  attention,
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Color.lerp(
                    theme.colorScheme.outline.withValues(alpha: 0.22),
                    theme.colorScheme.error,
                    attention,
                  )!,
                  width: 1 + attention,
                ),
              ),
              child: child,
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  InkWell(
                    onTap: _locating ? null : _useCurrentLocation,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.14,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_locating)
                            SizedBox(
                              width: 8,
                              height: 8,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.5,
                                color: theme.colorScheme.primary,
                              ),
                            )
                          else
                            CircleAvatar(
                              radius: 3,
                              backgroundColor: theme.colorScheme.primary,
                            ),
                          const SizedBox(width: 7),
                          Text(
                            _locating ? 'LOCATING...' : 'HIGH ACCURACY GPS',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (bearing != null) ...[
                    Icon(
                      Icons.explore_outlined,
                      size: 15,
                      color: theme.colorScheme.secondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'QIBLA ${bearing.toStringAsFixed(1)}°',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  key: const ValueKey('onboarding-location-action'),
                  onTap: _locating ? null : _useCurrentLocation,
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: theme.colorScheme.primary.withValues(
                            alpha: 0.16,
                          ),
                          foregroundColor: theme.colorScheme.primary,
                          child: const Icon(
                            Icons.location_on_outlined,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'CURRENT DETECTED LOCATION',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                widget.settings.locationName ??
                                    'Location not set',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (coordinates != null)
                                Text(
                                  coordinates,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                )
                              else
                                Text(
                                  'Tap to detect your location or search for a city.',
                                  style: theme.textTheme.bodySmall?.copyWith(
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
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 46,
                child: OutlinedButton.icon(
                  onPressed: _enterLocationManually,
                  icon: Icon(
                    Icons.search_rounded,
                    color: theme.colorScheme.secondary,
                  ),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Change City or Manual Search',
                      maxLines: 1,
                      softWrap: false,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.onSurface,
                    backgroundColor: theme.colorScheme.surfaceContainerHigh,
                    side: BorderSide.none,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _calculationAuthorityCard(BuildContext context) {
    final theme = Theme.of(context);
    final authority =
        PrayerCalculator.methods[widget.settings.calculationMethod];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PRESET AUTHORITY',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.secondary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  authority ?? 'Choose a calculation authority',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Fajr and Isha times follow this authority’s calculation method.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: _selectCalculationAuthority,
            tooltip: 'Change calculation authority',
            icon: Icon(Icons.edit_outlined, color: theme.colorScheme.secondary),
          ),
        ],
      ),
    );
  }

  Future<void> _selectCalculationAuthority() async {
    final selectedMethod = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        return AlertDialog(
          title: const Text('Calculation authority'),
          content: SizedBox(
            width: double.maxFinite,
            height: MediaQuery.sizeOf(dialogContext).height * 0.55,
            child: ListView(
              children: PrayerCalculator.methods.entries.map((entry) {
                final selected = entry.key == widget.settings.calculationMethod;
                return ListTile(
                  title: Text(entry.value),
                  leading: Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: selected
                        ? theme.colorScheme.secondary
                        : theme.colorScheme.outline,
                  ),
                  onTap: () => Navigator.pop(dialogContext, entry.key),
                );
              }).toList(),
            ),
          ),
        );
      },
    );
    if (selectedMethod == null) return;
    await widget.settings.setCalculationMethod(selectedMethod);
    if (mounted) setState(() {});
  }

  Widget _jurisprudenceCard(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Jurisprudence for Asr Prayer',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              'SHADOW RATIO',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.secondary,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _asrOption(
          context,
          hanafi: true,
          title: 'Hanafi',
          description:
              'Asr begins when shadow length is twice object height (2x).',
        ),
        const SizedBox(height: 8),
        _asrOption(
          context,
          hanafi: false,
          title: "Shafi'i, Maliki, Ja'fari & Hanbali",
          description: 'Asr begins when shadow equals object height (1x).',
        ),
      ],
    );
  }

  Widget _asrOption(
    BuildContext context, {
    required bool hanafi,
    required String title,
    required String description,
  }) {
    final theme = Theme.of(context);
    final selected = widget.settings.hanafiAsr == hanafi;
    return Semantics(
      button: true,
      selected: selected,
      label: '$title. $description',
      child: InkWell(
        onTap: () async {
          await widget.settings.setHanafiAsr(hanafi);
          if (mounted) setState(() {});
        },
        borderRadius: BorderRadius.circular(22),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: selected
                ? theme.colorScheme.primary.withValues(alpha: 0.13)
                : theme.colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected
                  ? theme.colorScheme.primary.withValues(alpha: 0.5)
                  : theme.colorScheme.outline.withValues(alpha: 0.12),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: selected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outline,
                size: 21,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (selected && hanafi) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.secondary.withValues(
                                alpha: 0.14,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'REGIONAL STANDARD',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.secondary,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _adhanPlaybackCard(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 21,
            backgroundColor: theme.colorScheme.secondary.withValues(
              alpha: 0.16,
            ),
            foregroundColor: theme.colorScheme.secondary,
            child: const Icon(Icons.volume_up_rounded, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Uninterrupted Azan Playback',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Play your selected Azan automatically at each prayer time.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            value: widget.settings.adhanEnabled,
            onChanged: (value) async {
              await widget.settings.setAdhanEnabled(value);
              if (mounted) setState(() {});
            },
          ),
        ],
      ),
    );
  }

  Widget _premiumSetupButton(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: _actionGradient,
          ),
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: _actionGradient.last.withValues(alpha: 0.24),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _finishSetup,
            borderRadius: BorderRadius.circular(32),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  const Icon(Icons.check_rounded, color: _actionForeground),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'COMPLETE SETUP & ENTER',
                        maxLines: 1,
                        softWrap: false,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: _actionForeground,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: _actionForeground,
                    size: 19,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
