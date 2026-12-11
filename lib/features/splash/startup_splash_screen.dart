import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/app_settings.dart';
import '../navigation/app_shell.dart';
import '../onboarding/onboarding_screen.dart';

class StartupSplashScreen extends StatefulWidget {
  const StartupSplashScreen({required this.settings, super.key});

  final AppSettings settings;

  @override
  State<StartupSplashScreen> createState() => _StartupSplashScreenState();
}

class _StartupSplashScreenState extends State<StartupSplashScreen> {
  static const _splashDuration = Duration(milliseconds: 2400);

  Timer? _timer;
  bool _showApp = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_splashDuration, () {
      if (!mounted) return;
      setState(() => _showApp = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      child: _showApp
          ? widget.settings.onboardingCompleted
                ? AppShell(
                    key: const ValueKey('app-shell'),
                    settings: widget.settings,
                  )
                : OnboardingScreen(
                    key: const ValueKey('onboarding'),
                    settings: widget.settings,
                  )
          : _buildSplash(context),
    );
  }

  Widget _buildSplash(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final size = MediaQuery.sizeOf(context).width;
    final markSize = (size * 0.82).clamp(240.0, 360.0);
    final logoAsset = isLight
        ? 'lib/assets/Images/Azan&Dua_logo_light.png'
        : 'lib/assets/Images/subhani_logo_dark.png';
    return Scaffold(
      key: const ValueKey('startup-splash'),
      backgroundColor: isLight
          ? const Color(0xFFF9FAF6)
          : const Color(0xFF061117),
      body: ColoredBox(
        color: isLight ? const Color(0xFFF9FAF6) : const Color(0xFF061117),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 32,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox.square(
                          dimension: markSize,
                          child: Image.asset(
                            logoAsset,
                            key: const ValueKey('splash-logo'),
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(height: 18),
                        ShaderMask(
                          blendMode: BlendMode.srcIn,
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [Color(0xFFFFE58B), Color(0xFFD4AF37)],
                          ).createShader(bounds),
                          child: const Text(
                            'AZAN PLUS DUA',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w300,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        ShaderMask(
                          blendMode: BlendMode.srcIn,
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [Color(0xFF21A978), Color(0xFFD6AE55)],
                          ).createShader(bounds),
                          child: const Text(
                            'Automated Azan & Sacred Hours',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
