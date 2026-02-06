import 'package:flutter/material.dart';

class AppTheme {
  static ThemeData light() {
    return _buildTheme(_ThemeTokens.light);
  }

  static ThemeData dark() {
    return _buildTheme(_ThemeTokens.dark);
  }

  static ThemeData _buildTheme(_ThemeTokens tokens) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: tokens.brightness,
    );

    final scheme = ColorScheme.fromSeed(
      seedColor: tokens.primary,
      brightness: tokens.brightness,
    ).copyWith(
      primary: tokens.primary,
      onPrimary: tokens.onPrimary,
      secondary: tokens.secondary,
      onSecondary: tokens.onSecondary,
      background: tokens.background,
      onBackground: tokens.textPrimary,
      surface: tokens.surface,
      onSurface: tokens.textPrimary,
      surfaceVariant: tokens.surfaceVariant,
      onSurfaceVariant: tokens.textSecondary,
      error: tokens.error,
      onError: tokens.onError,
      outline: tokens.border,
    );

    final textTheme = base.textTheme.apply(
      bodyColor: tokens.textPrimary,
      displayColor: tokens.textPrimary,
      fontFamily: tokens.fontFamily,
    );

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: tokens.background,
      cardColor: tokens.surface,
      dividerColor: tokens.border,
      dialogBackgroundColor: tokens.surface,
      shadowColor: tokens.shadow,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.surface,
        foregroundColor: tokens.textPrimary,
        elevation: 0,
        titleTextStyle: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: tokens.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: tokens.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
      cardTheme: CardThemeData(
        color: tokens.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: tokens.border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: tokens.surface,
        selectedIconTheme: IconThemeData(color: scheme.primary),
        unselectedIconTheme: IconThemeData(color: tokens.textSecondary),
        selectedLabelTextStyle: textTheme.labelMedium?.copyWith(color: scheme.primary),
        unselectedLabelTextStyle: textTheme.labelMedium?.copyWith(color: tokens.textSecondary),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: tokens.surface,
        selectedItemColor: scheme.primary,
        unselectedItemColor: tokens.textSecondary,
        showSelectedLabels: true,
        showUnselectedLabels: true,
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        side: BorderSide(color: tokens.border),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: MaterialStateProperty.resolveWith(
          (states) => states.contains(MaterialState.selected) ? scheme.primary : tokens.border,
        ),
        trackColor: MaterialStateProperty.resolveWith(
          (states) => states.contains(MaterialState.selected)
              ? scheme.primary.withOpacity(0.4)
              : tokens.surfaceVariant,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: tokens.surfaceVariant,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class _ThemeTokens {
  const _ThemeTokens({
    required this.brightness,
    required this.primary,
    required this.onPrimary,
    required this.secondary,
    required this.onSecondary,
    required this.background,
    required this.surface,
    required this.surfaceVariant,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.error,
    required this.onError,
    required this.shadow,
    required this.fontFamily,
  });

  final Brightness brightness;
  final Color primary;
  final Color onPrimary;
  final Color secondary;
  final Color onSecondary;
  final Color background;
  final Color surface;
  final Color surfaceVariant;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color error;
  final Color onError;
  final Color shadow;
  final String fontFamily;

  static const light = _ThemeTokens(
    brightness: Brightness.light,
    primary: Color(0xFF2B6F3E),
    onPrimary: Colors.white,
    secondary: Color(0xFF1F4D2C),
    onSecondary: Colors.white,
    background: Color(0xFFF6F7FB),
    surface: Colors.white,
    surfaceVariant: Color(0xFFF0F3F7),
    border: Color(0xFFD9E2EC),
    textPrimary: Color(0xFF102A43),
    textSecondary: Color(0xFF52606D),
    error: Color(0xFFD64545),
    onError: Colors.white,
    shadow: Color(0x1A1F2933),
    fontFamily: 'Roboto',
  );

  static const dark = _ThemeTokens(
    brightness: Brightness.dark,
    primary: Color(0xFF53C57E),
    onPrimary: Color(0xFF0B1B12),
    secondary: Color(0xFF3FA56A),
    onSecondary: Color(0xFF0B1B12),
    background: Color(0xFF0B1118),
    surface: Color(0xFF111A24),
    surfaceVariant: Color(0xFF1B2633),
    border: Color(0xFF2A3A4A),
    textPrimary: Color(0xFFE5E7EB),
    textSecondary: Color(0xFF9AA5B1),
    error: Color(0xFFF97070),
    onError: Color(0xFF2A0B0B),
    shadow: Color(0x66000000),
    fontFamily: 'Roboto',
  );
}
