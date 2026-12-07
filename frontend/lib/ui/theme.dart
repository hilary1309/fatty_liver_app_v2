import 'package:flutter/material.dart';

/// Design tokens. One neutral palette and one accent; status colours are used only for results.
class AppColors {
  AppColors._();

  static const ink = Color(0xFF16191D); // primary text
  static const inkMuted = Color(0xFF5B636D); // secondary text
  static const inkFaint = Color(0xFF8A929B); // captions, hints
  static const line = Color(0xFFE2E4E7); // borders and dividers
  static const canvas = Color(0xFFF6F6F4); // page background
  static const surface = Color(0xFFFFFFFF); // panels

  static const accent = Color(0xFF1F4E5F); // buttons, selected states
  static const accentSoft = Color(0xFFE6EEF0);

  static const positive = Color(0xFFA14B12); // fatty liver suspected
  static const positiveSoft = Color(0xFFFBEEE4);
  static const negative = Color(0xFF2E6A4E); // no fatty liver detected
  static const negativeSoft = Color(0xFFE7F1EC);
  static const caution = Color(0xFF8A6A00);
  static const cautionSoft = Color(0xFFFBF5E1);
  static const danger = Color(0xFFB3261E);
}

class Space {
  Space._();
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const radius = 10.0;
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.accent,
    brightness: Brightness.light,
  ).copyWith(
    primary: AppColors.accent,
    onPrimary: Colors.white,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    error: AppColors.danger,
    outline: AppColors.line,
    outlineVariant: AppColors.line,
  );

  const base = TextTheme(
    headlineSmall: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, height: 1.25, letterSpacing: -0.2),
    titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, height: 1.3),
    titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.35),
    titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, height: 1.35),
    bodyLarge: TextStyle(fontSize: 16, height: 1.5),
    bodyMedium: TextStyle(fontSize: 14, height: 1.5),
    bodySmall: TextStyle(fontSize: 12.5, height: 1.45),
    labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.6),
    labelSmall: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, letterSpacing: 0.4),
  );
  final text = base.apply(bodyColor: AppColors.ink, displayColor: AppColors.ink);

  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(Space.radius));

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.canvas,
    textTheme: text,
    splashFactory: InkRipple.splashFactory,
    dividerColor: AppColors.line,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.canvas,
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.ink),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.accentSoft,
      elevation: 0,
      height: 64,
      labelTextStyle: MaterialStateProperty.resolveWith((states) => TextStyle(
            fontSize: 12,
            fontWeight: states.contains(MaterialState.selected) ? FontWeight.w600 : FontWeight.w500,
            color: states.contains(MaterialState.selected) ? AppColors.ink : AppColors.inkMuted,
          )),
      iconTheme: MaterialStateProperty.resolveWith((states) => IconThemeData(
            size: 22,
            color: states.contains(MaterialState.selected) ? AppColors.accent : AppColors.inkMuted,
          )),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.line,
        disabledForegroundColor: AppColors.inkFaint,
        shape: shape,
        textStyle: text.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        foregroundColor: AppColors.ink,
        side: const BorderSide(color: AppColors.line),
        shape: shape,
        textStyle: text.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.accent, textStyle: text.labelLarge),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.accent),
  );
}
