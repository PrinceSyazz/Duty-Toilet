import 'package:flutter/material.dart';

abstract final class DutyColors {
  static const sunshine = Color(0xFFF6C94D);
  static const orange = Color(0xFFE99438);
  static const brown = Color(0xFF8B5938);
  static const ink = Color(0xFF493322);
  static const cream = Color(0xFFFFF5DC);
  static const paper = Color(0xFFFFFCF4);
  static const muted = Color(0xFF9B866F);
  static const line = Color(0xFFEEDFC4);
  static const green = Color(0xFF6D8F62);
}

abstract final class AppTheme {
  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: DutyColors.orange,
      brightness: Brightness.light,
      surface: DutyColors.paper,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme.copyWith(
        primary: DutyColors.brown,
        onPrimary: Colors.white,
        secondary: DutyColors.orange,
        onSecondary: DutyColors.ink,
        surface: DutyColors.paper,
      ),
      scaffoldBackgroundColor: DutyColors.cream,
      fontFamily: 'Roboto',
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          color: DutyColors.ink,
          fontSize: 32,
          fontWeight: FontWeight.w800,
          height: 1.12,
          letterSpacing: -0.8,
        ),
        headlineMedium: TextStyle(
          color: DutyColors.ink,
          fontSize: 25,
          fontWeight: FontWeight.w800,
          height: 1.15,
        ),
        titleLarge: TextStyle(
          color: DutyColors.ink,
          fontSize: 19,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(
          color: DutyColors.ink,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
        bodyLarge: TextStyle(color: DutyColors.ink, fontSize: 16, height: 1.45),
        bodyMedium: TextStyle(
          color: DutyColors.muted,
          fontSize: 14,
          height: 1.45,
        ),
        labelLarge: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: DutyColors.paper,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        hintStyle: const TextStyle(color: DutyColors.muted),
        labelStyle: const TextStyle(color: DutyColors.brown),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: DutyColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: DutyColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: DutyColors.orange, width: 1.6),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: DutyColors.paper,
        indicatorColor: DutyColors.sunshine.withValues(alpha: 0.45),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            color: selected ? DutyColors.brown : DutyColors.muted,
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: DutyColors.ink,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
