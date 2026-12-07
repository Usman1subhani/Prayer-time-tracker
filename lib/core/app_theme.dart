import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  static const darkPrimary = Color(0xFF10B981);
  static const darkSecondary = Color(0xFFD4AF37);
  static const darkTertiary = Color(0xFF0D261C);
  static const darkNeutral = Color(0xFF070E14);

  static const lightPrimary = Color(0xFF0B6B4E);
  static const lightSecondary = Color(0xFF8A6A00);
  static const lightTertiary = Color(0xFF4E6A58);
  static const lightNeutral = Color(0xFF18261F);

  static ThemeData light() => _buildTheme(
    brightness: Brightness.light,
    primary: lightPrimary,
    secondary: lightSecondary,
    tertiary: lightTertiary,
    neutral: lightNeutral,
    background: const Color(0xFFF3F5EF),
    surface: const Color(0xFFFFFEFA),
    surfaceHigh: const Color(0xFFE8EEE6),
    onSurface: lightNeutral,
    outline: const Color(0xFFA1AEA4),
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
    final isLight = brightness == Brightness.light;
    final scheme = ColorScheme.fromSeed(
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
          primaryContainer: isLight
              ? const Color(0xFFDCEDE3)
              : null,
          onPrimaryContainer: isLight
              ? const Color(0xFF174A36)
              : null,
          secondaryContainer: isLight
              ? const Color(0xFFF2E9C9)
              : null,
          onSecondaryContainer: isLight
              ? const Color(0xFF514000)
              : null,
          tertiaryContainer: isLight
              ? const Color(0xFFE4ECE4)
              : null,
          surface: surface,
          onSurface: onSurface,
          outline: outline,
          surfaceContainerLowest: surface,
          surfaceContainerLow: isLight
              ? const Color(0xFFF9FAF6)
              : surface,
          surfaceContainer: isLight
              ? const Color(0xFFF0F3EC)
              : surfaceHigh,
          surfaceContainerHigh: surfaceHigh,
          surfaceContainerHighest: isLight
              ? const Color(0xFFE1E9E0)
              : surfaceHigh,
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
        indicatorColor: isLight ? scheme.primaryContainer : primary,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            color: isLight
                ? (states.contains(WidgetState.selected)
                      ? primary
                      : scheme.onSurfaceVariant)
                : onSurface,
            fontWeight: FontWeight.w600,
          ),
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
