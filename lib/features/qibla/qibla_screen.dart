import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../core/app_settings.dart';
import '../prayer_times/prayer_calculator.dart';
import 'compass_heading.dart';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({
    required this.settings,
    required this.onChangeLocation,
    super.key,
  });

  final AppSettings settings;
  final VoidCallback onChangeLocation;

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  static const _compassChannel = MethodChannel(
    'com.usman1subhani.subhani/qibla_compass',
  );

  StreamSubscription<MagnetometerEvent>? _magnetometerSubscription;
  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;
  MagnetometerEvent? _magnetometer;
  double? _gravityX;
  double? _gravityY;
  double? _gravityZ;
  double? _heading;
  double? _magneticDeclination;
  String? _declinationLocationKey;
  String? _declinationError;
  bool _declinationResolved = false;
  double? _magneticField;
  double? _tilt;
  String _sensorMessage = 'Calibrating compass sensor';
  bool _wasAligned = false;

  @override
  void initState() {
    super.initState();
    _magnetometerSubscription = magnetometerEventStream().listen(
      _onMagnetometer,
      onError: (Object error) {
        if (mounted) {
          setState(() {
            _heading = null;
            _sensorMessage =
                'Compass sensor is unavailable. Check device sensors.';
          });
        }
      },
    );
    _accelerometerSubscription = accelerometerEventStream().listen(
      _onAccelerometer,
      onError: (Object error) {
        if (mounted) {
          setState(() {
            _tilt = null;
            _heading = null;
            _sensorMessage = 'Accelerometer unavailable. Hold the phone level to use the compass.';
          });
        }
      },
    );
  }

  void _onAccelerometer(AccelerometerEvent event) {
    const filter = 0.2;
    _gravityX = _gravityX == null
        ? event.x
        : _gravityX! * (1 - filter) + event.x * filter;
    _gravityY = _gravityY == null
        ? event.y
        : _gravityY! * (1 - filter) + event.y * filter;
    _gravityZ = _gravityZ == null
        ? event.z
        : _gravityZ! * (1 - filter) + event.z * filter;

    final magnitude = math.sqrt(
      _gravityX! * _gravityX! +
          _gravityY! * _gravityY! +
          _gravityZ! * _gravityZ!,
    );
    if (magnitude == 0 || !mounted) return;
    final heading = _calculateHeading();
    final aligned = _isAligned(heading);
    setState(() {
      _tilt =
          math.acos((_gravityZ!.abs() / magnitude).clamp(0.0, 1.0)) *
          180 /
          math.pi;
      if (heading != null) {
        _heading = heading;
        _sensorMessage = 'Compass sensor active';
      } else {
        _sensorMessage = _headingUnavailableMessage();
      }
    });
    _notifyIfAligned(aligned);
  }

  void _onMagnetometer(MagnetometerEvent event) {
    _magnetometer = event;
    final field = math.sqrt(
      event.x * event.x + event.y * event.y + event.z * event.z,
    );
    final heading = _calculateHeading();
    final aligned = _isAligned(heading);
    if (!mounted) return;
    setState(() {
      _magneticField = field;
      if (heading != null) {
        _heading = heading;
        _sensorMessage = 'Compass sensor active';
      } else {
        _sensorMessage = _headingUnavailableMessage();
      }
    });
    _notifyIfAligned(aligned);
  }

  String _headingUnavailableMessage() {
    if (_declinationError != null) return _declinationError!;
    if (!_declinationResolved) return 'Preparing compass for your location';

    if (_magnetometer == null ||
        _gravityX == null ||
        _gravityY == null ||
        _gravityZ == null) {
      return 'Waiting for compass sensor readings';
    }

    return 'Compass reading is unstable. Move away from magnets and move the '
        'phone slowly in a figure-eight.';
  }

  double? _calculateHeading() {
    final magnetic = _magnetometer;
    final gravityX = _gravityX;
    final gravityY = _gravityY;
    final gravityZ = _gravityZ;
    if (magnetic == null ||
        gravityX == null ||
        gravityY == null ||
        gravityZ == null) {
      return null;
    }
    final magneticHeading = tiltCompensatedCompassHeading(
      magneticX: magnetic.x,
      magneticY: magnetic.y,
      magneticZ: magnetic.z,
      gravityX: gravityX,
      gravityY: gravityY,
      gravityZ: gravityZ,
    );
    final declination = _magneticDeclination;
    if (magneticHeading == null || declination == null) return null;
    return trueNorthHeading(
      magneticHeading: magneticHeading,
      declination: declination,
    );
  }

  bool _isAligned(double? heading) {
    final bearing = _qiblaBearing;
    return heading != null &&
        bearing != null &&
        _angularDifference(heading, bearing) < 3;
  }

  void _notifyIfAligned(bool aligned) {
    if (aligned && !_wasAligned && widget.settings.qiblaHapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    _wasAligned = aligned;
  }

  double? get _qiblaBearing {
    final latitude = widget.settings.latitude;
    final longitude = widget.settings.longitude;
    if (latitude == null || longitude == null) return null;
    return qiblaBearing(latitude, longitude);
  }

  void _ensureDeclinationForLocation() {
    final latitude = widget.settings.latitude;
    final longitude = widget.settings.longitude;
    final locationKey = latitude == null || longitude == null
        ? ''
        : '$latitude,$longitude';
    if (_declinationLocationKey == locationKey) return;

    _declinationLocationKey = locationKey;
    _declinationError = null;
    _declinationResolved = false;
    _magneticDeclination = null;
    _heading = null;
    if (locationKey.isEmpty ||
        defaultTargetPlatform != TargetPlatform.android) {
      _magneticDeclination = 0;
      _declinationResolved = true;
      return;
    }

    unawaited(_loadMagneticDeclination(locationKey, latitude, longitude));
  }

  Future<void> _loadMagneticDeclination(
    String locationKey,
    double? latitude,
    double? longitude,
  ) async {
    if (latitude == null || longitude == null) return;
    try {
      final declination = await _compassChannel.invokeMethod<double>(
        'magneticDeclination',
        {'latitude': latitude, 'longitude': longitude},
      );
      if (!mounted || _declinationLocationKey != locationKey) return;
      if (declination == null || !declination.isFinite) {
        _setDeclinationError(
          locationKey,
          'Could not calculate true north for this location.',
        );
        return;
      }
      setState(() {
        _magneticDeclination = declination;
        _declinationResolved = true;
        _heading = _calculateHeading();
        _sensorMessage = _heading == null
            ? _headingUnavailableMessage()
            : 'Compass sensor active';
      });
    } on PlatformException catch (error) {
      _setDeclinationError(
        locationKey,
        error.message ?? 'Could not calculate true north for this location.',
      );
    } on MissingPluginException {
      _setDeclinationError(
        locationKey,
        'True-north correction is unavailable on this device.',
      );
    }
  }

  void _setDeclinationError(String locationKey, String message) {
    if (!mounted || _declinationLocationKey != locationKey) return;
    setState(() {
      _declinationError = message;
      _sensorMessage = message;
      _heading = null;
    });
  }

  @override
  void dispose() {
    _magnetometerSubscription?.cancel();
    _accelerometerSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _ensureDeclinationForLocation();
    final theme = Theme.of(context);
    final bearing = _qiblaBearing;
    final heading = _heading;
    final relative = bearing == null
        ? 0.0
        : heading == null
        ? 0.0
        : _angularDifferenceSigned(bearing, heading);
    final aligned = bearing != null && heading != null && relative.abs() < 3;

    return CustomScrollView(
      slivers: [
        const SliverAppBar(
          title: Text(
            'Qibla Direction',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          pinned: true,
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
                  child: Column(
                    children: [
                      Text(
                        'اتِّجَاهُ الْقِبْلَةِ الشَّرِيفَةِ',
                        textDirection: TextDirection.rtl,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: theme.colorScheme.secondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'ORIENT TOWARD THE KAABA IN MAKKAH',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelSmall?.copyWith(
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 18),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final diameter = math.min(
                            constraints.maxWidth,
                            340.0,
                          );
                          return SizedBox.square(
                            dimension: diameter,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                CustomPaint(
                                  size: Size.square(diameter),
                                  painter: _CompassPainter(
                                    heading: heading ?? 0,
                                    bearing: bearing,
                                    backgroundColor:
                                        theme.colorScheme.surfaceContainerLow,
                                    ringColor: theme.colorScheme.outline
                                        .withValues(alpha: 0.45),
                                    primaryColor: theme.colorScheme.primary,
                                    accentColor: theme.colorScheme.secondary,
                                    textColor: theme.colorScheme.onSurface,
                                  ),
                                ),
                                Container(
                                  width: diameter * 0.4,
                                  height: diameter * 0.4,
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.surface,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha:
                                              theme.brightness ==
                                                  Brightness.dark
                                              ? 0.3
                                              : 0.1,
                                        ),
                                        blurRadius: 18,
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        aligned
                                            ? Icons.gps_fixed
                                            : heading == null
                                            ? Icons.sensors_off_outlined
                                            : Icons.explore_outlined,
                                        size: 20,
                                        color: theme.colorScheme.primary,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        bearing == null
                                            ? 'SET LOCATION'
                                            : '${bearing.toStringAsFixed(1)}°',
                                        style: theme.textTheme.headlineSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                      Text(
                                        bearing == null
                                            ? 'to find Qibla'
                                            : '${_cardinalDirection(bearing)} • Kaaba',
                                        style: theme.textTheme.labelSmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              aligned
                                  ? Icons.check_circle_outline
                                  : Icons.screen_rotation_alt_outlined,
                              size: 18,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                bearing == null
                                    ? 'Set a location to calculate direction'
                                    : heading == null
                                    ? _sensorMessage
                                    : aligned
                                    ? 'Near Qibla direction'
                                    : 'Turn phone toward the Qibla marker',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Hold flat with the screen facing up, or hold upright '
                        'and point the back toward the Qibla marker. Move the '
                        'phone in a figure-eight to recalibrate.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _locationCard(context, bearing),
              const SizedBox(height: 14),
              _sensorCard(context),
              const SizedBox(height: 14),
              _verseCard(context),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: bearing == null
                          ? null
                          : () => _copyBearing(context, bearing),
                      icon: const Icon(Icons.copy_outlined),
                      label: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Copy bearing',
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: widget.onChangeLocation,
                      icon: const Icon(Icons.my_location),
                      label: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Change location',
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _locationCard(BuildContext context, double? bearing) {
    final theme = Theme.of(context);
    final latitude = widget.settings.latitude;
    final longitude = widget.settings.longitude;
    final distance = latitude == null || longitude == null
        ? null
        : _distanceToKaaba(latitude, longitude);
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
                  color: theme.colorScheme.secondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Observer location',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: widget.onChangeLocation,
                  child: const Text('Change'),
                ),
              ],
            ),
            Text(
              widget.settings.locationName ?? 'Location not set',
              style: theme.textTheme.titleMedium,
            ),
            if (latitude != null && longitude != null) ...[
              const SizedBox(height: 3),
              Text(
                '${latitude.toStringAsFixed(3)}°, '
                '${longitude.toStringAsFixed(3)}°',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _metric(
                      context,
                      'Distance to Kaaba',
                      '${distance!.toStringAsFixed(0)} km',
                      Icons.straighten,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _metric(
                      context,
                      'Qibla bearing',
                      bearing == null ? '—' : '${bearing.toStringAsFixed(1)}°',
                      Icons.explore_outlined,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _sensorCard(BuildContext context) {
    final theme = Theme.of(context);
    final tilt = _tilt;
    final field = _magneticField;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.tune, color: theme.colorScheme.secondary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Sensor precision & level',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(_sensorMessage, style: theme.textTheme.bodySmall),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _metric(
                    context,
                    'Phone tilt',
                    tilt == null
                        ? 'Unavailable'
                        : '${tilt.toStringAsFixed(1)}°',
                    Icons.screen_rotation_outlined,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _metric(
                    context,
                    'Magnetic field',
                    field == null
                        ? 'Unavailable'
                        : '${field.toStringAsFixed(1)} µT',
                    Icons.sensors_outlined,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Haptic alignment pulse'),
              subtitle: const Text('Vibrate briefly when close to Qibla'),
              value: widget.settings.qiblaHapticsEnabled,
              onChanged: widget.settings.setQiblaHapticsEnabled,
            ),
          ],
        ),
      ),
    );
  }

  Widget _verseCard(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.menu_book_outlined,
                  color: theme.colorScheme.secondary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Sacred scripture',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.secondary,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'قَدْ نَرَىٰ تَقَلُّبَ وَجْهِكَ فِي السَّمَاءِ ۖ '
              'فَلَنُوَلِّيَنَّكَ قِبْلَةً تَرْضَاهَا ۚ '
              'فَوَلِّ وَجْهَكَ شَطْرَ الْمَسْجِدِ الْحَرَامِ',
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 24, height: 1.9),
            ),
            const SizedBox(height: 14),
            Text(
              '“So turn your face toward al-Masjid al-Haram. And wherever you '
              'are, turn your faces toward it in prayer.”',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontStyle: FontStyle.italic,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                'Surah Al-Baqarah • 2:144',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.secondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metric(
    BuildContext context,
    String title,
    String value,
    IconData icon,
  ) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.secondary),
          const SizedBox(height: 6),
          Text(title, style: theme.textTheme.labelSmall),
          const SizedBox(height: 2),
          Text(
            value,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _copyBearing(BuildContext context, double bearing) async {
    await Clipboard.setData(
      ClipboardData(
        text:
            'Qibla bearing: ${bearing.toStringAsFixed(1)}° '
            '(${_cardinalDirection(bearing)})',
      ),
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Qibla bearing copied.')));
  }

  static double _distanceToKaaba(double latitude, double longitude) {
    const earthRadiusKm = 6371.0;
    const kaabaLatitude = 21.4225;
    const kaabaLongitude = 39.8262;
    final lat1 = latitude * math.pi / 180;
    final lat2 = kaabaLatitude * math.pi / 180;
    final deltaLat = (kaabaLatitude - latitude) * math.pi / 180;
    final deltaLon = (kaabaLongitude - longitude) * math.pi / 180;
    final haversine =
        math.pow(math.sin(deltaLat / 2), 2) +
        math.cos(lat1) * math.cos(lat2) * math.pow(math.sin(deltaLon / 2), 2);
    return earthRadiusKm * 2 * math.asin(math.sqrt(haversine));
  }

  static double _angularDifference(double first, double second) =>
      _angularDifferenceSigned(first, second).abs();

  static double _angularDifferenceSigned(double first, double second) =>
      ((first - second + 540) % 360) - 180;

  static String _cardinalDirection(double bearing) {
    const directions = [
      'N',
      'NNE',
      'NE',
      'ENE',
      'E',
      'ESE',
      'SE',
      'SSE',
      'S',
      'SSW',
      'SW',
      'WSW',
      'W',
      'WNW',
      'NW',
      'NNW',
    ];
    return directions[((bearing / 22.5).round()) % directions.length];
  }
}

class _CompassPainter extends CustomPainter {
  const _CompassPainter({
    required this.heading,
    required this.bearing,
    required this.backgroundColor,
    required this.ringColor,
    required this.primaryColor,
    required this.accentColor,
    required this.textColor,
  });

  final double heading;
  final double? bearing;
  final Color backgroundColor;
  final Color ringColor;
  final Color primaryColor;
  final Color accentColor;
  final Color textColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    canvas.drawCircle(center, radius, Paint()..color = backgroundColor);
    canvas.drawCircle(
      center,
      radius - 1,
      Paint()
        ..color = ringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    for (var index = 0; index < 72; index++) {
      final direction = index * 5.0;
      final radians = (direction - heading) * math.pi / 180;
      final major = index % 18 == 0;
      final startRadius = radius * (major ? 0.81 : 0.86);
      final endRadius = radius * 0.91;
      canvas.drawLine(
        Offset(
          center.dx + math.sin(radians) * startRadius,
          center.dy - math.cos(radians) * startRadius,
        ),
        Offset(
          center.dx + math.sin(radians) * endRadius,
          center.dy - math.cos(radians) * endRadius,
        ),
        Paint()
          ..color = ringColor
          ..strokeWidth = major ? 2 : 1,
      );
    }

    const directions = ['N', 'E', 'S', 'W'];
    for (var index = 0; index < directions.length; index++) {
      final direction = index * 90.0;
      final radians = (direction - heading) * math.pi / 180;
      final position = Offset(
        center.dx + math.sin(radians) * radius * 0.68,
        center.dy - math.cos(radians) * radius * 0.68,
      );
      final painter = TextPainter(
        text: TextSpan(
          text: directions[index],
          style: TextStyle(
            color: index == 0 ? accentColor : textColor,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        Offset(
          position.dx - painter.width / 2,
          position.dy - painter.height / 2,
        ),
      );
    }

    final qibla = bearing;
    if (qibla == null) return;
    final radians = (qibla - heading) * math.pi / 180;
    final marker = Offset(
      center.dx + math.sin(radians) * radius * 0.77,
      center.dy - math.cos(radians) * radius * 0.77,
    );
    canvas.drawLine(
      center,
      marker,
      Paint()
        ..color = primaryColor.withValues(alpha: 0.75)
        ..strokeWidth = 2,
    );
    canvas.drawCircle(marker, 11, Paint()..color = primaryColor);
    canvas.drawCircle(marker, 4, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _CompassPainter oldDelegate) =>
      oldDelegate.heading != heading ||
      oldDelegate.bearing != bearing ||
      oldDelegate.backgroundColor != backgroundColor ||
      oldDelegate.ringColor != ringColor ||
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.textColor != textColor;
}
