import 'package:flutter/material.dart';

import 'app_colours.dart';

abstract final class AppTheme {
  static ThemeData get light {
    const colourScheme = ColorScheme.light(
      primary: AppColours.signInYellow,
      onPrimary: AppColours.ink,
      primaryContainer: AppColours.paleYellow,
      onPrimaryContainer: AppColours.ink,
      secondary: AppColours.ink,
      onSecondary: Colors.white,
      surface: AppColours.background,
      onSurface: AppColours.ink,
      outline: AppColours.ink,
      error: AppColours.error,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Farsan',
      colorScheme: colourScheme,
      scaffoldBackgroundColor: AppColours.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColours.background,
        foregroundColor: AppColours.ink,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: AppColours.ink,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          color: AppColours.ink,
          fontWeight: FontWeight.w800,
        ),
        titleLarge: TextStyle(
          color: AppColours.ink,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(
          color: AppColours.ink,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(color: AppColours.ink),
        bodyMedium: TextStyle(color: AppColours.ink),
        bodySmall: TextStyle(color: AppColours.mutedText),
      ),
      cardTheme: CardThemeData(
        color: AppColours.white,
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.18),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColours.ink),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColours.ink),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColours.signInYellow,
            width: 2,
          ),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        cancelButtonStyle: TextButton.styleFrom(
          foregroundColor: AppColours.ink,
          textStyle: const TextStyle(
            fontFamily: 'Farsan',
            fontSize: 18,
            fontWeight: FontWeight.w400,
            letterSpacing: 0.5,
          ),
        ),
        confirmButtonStyle: TextButton.styleFrom(
          foregroundColor: AppColours.ink,
          textStyle: const TextStyle(
            fontFamily: 'Farsan',
            fontSize: 18,
            fontWeight: FontWeight.w400,
            letterSpacing: 0.5,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          foregroundColor: AppColours.ink,
          backgroundColor: AppColours.signInYellow,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColours.ink,
          minimumSize: const Size.fromHeight(48),
          side: const BorderSide(color: AppColours.ink),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      dividerTheme: const DividerThemeData(color: AppColours.ink),
      navigationBarTheme: const NavigationBarThemeData(
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(fontFamily: 'Farsan', fontSize: 18, letterSpacing: 0.5),
        ),
      ),
    );
  }
}
