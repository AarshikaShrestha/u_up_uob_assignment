import 'package:flutter/material.dart';

class AppTheme {
  static bool darkModeEnabled = true;

  static Color get background =>
      darkModeEnabled ? const Color(0xFF0F1019) : const Color(0xFFF6F4FB);
  static Color get surface =>
      darkModeEnabled ? const Color(0xFF181926) : const Color(0xFFFFFFFF);
  static Color get surfaceLight =>
      darkModeEnabled ? const Color(0xFF24263A) : const Color(0xFFFFFFFF);
  static Color get card =>
      darkModeEnabled ? const Color(0xFF1F2033) : const Color(0xFFFFFFFF);
  static Color get cardBorder =>
      darkModeEnabled ? const Color(0xFF2D304B) : const Color(0xFFE2DEEC);

  static const Color primary = Color(0xFF7B61FF);
  static Color get primaryLight =>
      darkModeEnabled ? const Color(0xFF9D86FF) : const Color(0xFF6348D8);
  static const Color primaryDark = Color(0xFF5D3FE8);

  static Color get accentPink =>
      darkModeEnabled ? const Color(0xFFFF5E8A) : const Color(0xFFC32F5D);
  static Color get accentCyan =>
      darkModeEnabled ? const Color(0xFF00E5FF) : const Color(0xFF00798A);
  static Color get accentAmber =>
      darkModeEnabled ? const Color(0xFFFFB300) : const Color(0xFF9A5E00);
  static Color get accentGreen =>
      darkModeEnabled ? const Color(0xFF10B981) : const Color(0xFF087A52);
  static Color get errorRed =>
      darkModeEnabled ? const Color(0xFFEF4444) : const Color(0xFFB3261E);

  static Color get textPrimary =>
      darkModeEnabled ? const Color(0xFFFFFFFF) : const Color(0xFF28243A);
  static Color get textSecondary =>
      darkModeEnabled ? const Color(0xFFA1A5B7) : const Color(0xFF625E70);
  static Color get textMuted =>
      darkModeEnabled ? const Color(0xFF6B7280) : const Color(0xFF777386);

  // Gradients
  static LinearGradient get primaryGradient => LinearGradient(
    colors: darkModeEnabled
        ? [const Color(0xFF8B5CF6), const Color(0xFFFF5E8A)]
        : [const Color(0xFF6348D8), const Color(0xFFC32F5D)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient get cardGradient => LinearGradient(
    colors: darkModeEnabled
        ? [const Color(0xFF202236), const Color(0xFF181927)]
        : [const Color(0xFFFFFFFF), const Color(0xFFF0EDF8)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient get accentCardGradient => LinearGradient(
    colors: darkModeEnabled
        ? [const Color(0xFF3B2B68), const Color(0xFF211D45)]
        : [const Color(0xFFE9E2FF), const Color(0xFFF5EAF0)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static ThemeData get darkTheme {
    final brightness = darkModeEnabled ? Brightness.dark : Brightness.light;
    final colorScheme = darkModeEnabled
        ? ColorScheme.dark(
            primary: primary,
            secondary: accentPink,
            surface: surface,
            error: errorRed,
            onPrimary: Colors.white,
            onSecondary: Colors.white,
            onSurface: textPrimary,
          )
        : ColorScheme.light(
            primary: primaryDark,
            secondary: accentPink,
            surface: surface,
            error: errorRed,
            onPrimary: Colors.white,
            onSecondary: Colors.white,
            onSurface: textPrimary,
          );
    return ThemeData(
      brightness: brightness,
      scaffoldBackgroundColor: background,
      primaryColor: primary,
      colorScheme: colorScheme,
      fontFamily: 'Roboto',
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        iconTheme: IconThemeData(color: textPrimary),
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 4,
        shadowColor: Colors.black.withValues(alpha: 0.3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: cardBorder, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(54),
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceLight,
        hintStyle: TextStyle(color: textMuted, fontSize: 14),
        labelStyle: TextStyle(color: textSecondary, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: cardBorder, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: cardBorder, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: primary, width: 1.8),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: primary,
        unselectedItemColor: textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
    );
  }
}
