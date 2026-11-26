import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  static const darkPrimary = Color(0xFF10B981);
  static const darkSecondary = Color(0xFFD4AF37);
  static const darkTertiary = Color(0xFF0D261C);
  static const darkNeutral = Color(0xFF070E14);

  static const lightPrimary = Color(0xFF0B6B4E);
  static const lightSecondary = Color(0xFFB48608);
  static const lightTertiary = Color(0xFF924843);
  static const lightNeutral = Color(0xFF1C2522);

  static ThemeData light() => _buildTheme(
    brightness: Brightness.light,
    primary: lightPrimary,
    secondary: lightSecondary,
    tertiary: lightTertiary,
    neutral: lightNeutral,
    background: const Color(0xFFEAF1ED),
    surface: const Color(0xFFF7FAF8),
    surfaceHigh: const Color(0xFFE2ECE7),
    onSurface: lightNeutral,
    outline: const Color(0xFF9EADA5),
  );

  static ThemeData dark() => _buildTheme(
    brightness: Brightness.dark,
    primary: darkPrimary,
    secondary: darkSecondary,
    tertiary: darkTertiary,
    neutral: darkNeutral,
    background: darkNeutral,
    surface: const Color(0xFF111A20),
    surfaceHigh: const Color(0xFF1B272D),
    onSurface: const Color(0xFFE4ECE8),
    outline: const Color(0xFF53615C),
  );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color primary,
    required Color secondary,
    required Color tertiary,
    required Color neutral,
    required Color background,
    required Color surface,
    required Color surfaceHigh,
    required Color onSurface,
    required Color outline,
  }) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: brightness,
        ).copyWith(
          primary: primary,
          onPrimary: brightness == Brightness.dark
              ? const Color(0xFF06241A)
              : Colors.white,
          secondary: secondary,
          onSecondary: neutral,
          tertiary: tertiary,
          surface: surface,
          onSurface: onSurface,
          outline: outline,
          surfaceContainerLowest: surface,
          surfaceContainerLow: surface,
          surfaceContainer: surfaceHigh,
          surfaceContainerHigh: surfaceHigh,
          surfaceContainerHighest: surfaceHigh,
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: background,
        foregroundColor: onSurface,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceHigh,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: outline),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: primary,
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(color: onSurface, fontWeight: FontWeight.w600),
        ),
      ),
      dividerTheme: DividerThemeData(color: outline.withValues(alpha: 0.3)),
      textTheme: ThemeData(brightness: brightness).textTheme
          .apply(bodyColor: onSurface, displayColor: onSurface),
      iconTheme: IconThemeData(color: onSurface),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: secondary,
        foregroundColor: neutral,
      ),
    );
  }
}
