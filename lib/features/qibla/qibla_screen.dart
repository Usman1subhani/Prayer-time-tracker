import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../core/app_settings.dart';
import '../prayer_times/prayer_calculator.dart';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({required this.settings, super.key});

  final AppSettings settings;

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  StreamSubscription<MagnetometerEvent>? _subscription;
  double _heading = 0;
  String _status = 'Starting compass';

  @override
  void initState() {
    super.initState();
    _subscription = magnetometerEventStream().listen(
      (event) {
        final heading =
            (math.atan2(event.x, event.y) * 180 / math.pi + 360) % 360;
        if (mounted) setState(() => _heading = heading);
      },
      onError: (_) {
        if (mounted) {
          setState(
            () => _status = 'This device has no usable magnetometer. Hold the phone flat and enable sensors.',
          );
        }
      },
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bearing =
        widget.settings.latitude == null || widget.settings.longitude == null
        ? null
        : qiblaBearing(widget.settings.latitude!, widget.settings.longitude!);
    final relative = bearing == null ? 0 : (bearing - _heading + 360) % 360;

    return CustomScrollView(
      slivers: [
        const SliverAppBar(title: Text('Qibla'), pinned: true),
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  bearing == null
                      ? 'Set a location first'
                      : 'Qibla ${bearing.toStringAsFixed(1)}°',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: 260,
                  height: 260,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Transform.rotate(
                        angle: -relative * math.pi / 180,
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Theme.of(context).colorScheme.outline,
                              width: 2,
                            ),
                          ),
                          child: const Align(
                            alignment: Alignment.topCenter,
                            child: Padding(
                              padding: EdgeInsets.only(top: 12),
                              child: Icon(Icons.navigation, size: 44),
                            ),
                          ),
                        ),
                      ),
                      Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  _status,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final serviceEnabled =
                        await Geolocator.isLocationServiceEnabled();
                    if (!serviceEnabled) {
                      setState(
                        () => _status = 'Turn on location services, then return to this screen.',
                      );
                      return;
                    }
                    setState(
                      () => _status = 'Move the phone in a figure-eight pattern to calibrate.',
                    );
                  },
                  icon: const Icon(Icons.tune),
                  label: const Text('Calibration help'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
