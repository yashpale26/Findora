import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Core Logo Colors
  static const Color cyan = Color(0xFF2EC4F6);
  static const Color coral = Color(0xFFF27677);
  static const Color amber = Color(0xFFF59B2D);
  static const Color peachCoral = Color(0xFFE58E7A);
  static const Color roseMist = Color(0xFFD4989E);
  static const Color ivory = Color(0xFFF8F2EE);
  static const Color black = Color(0xFF000000);

  // Cyan Shades
  static const Color cyanLight = Color(0xFFE0F6FE);
  static const Color cyanSoft = Color(0xFF8CE0FC);
  static const Color cyanDark = Color(0xFF0C8AC4);
  static const Color cyanDarkest = Color(0xFF064E73);

  // Coral Shades
  static const Color coralLight = Color(0xFFFDE8E8);
  static const Color coralSoft = Color(0xFFF9B4B5);
  static const Color coralDark = Color(0xFFC94A4B);
  static const Color coralDarkest = Color(0xFF732223);

  // Amber Shades
  static const Color amberLight = Color(0xFFFFF0D6);
  static const Color amberSoft = Color(0xFFFBC87E);
  static const Color amberDark = Color(0xFFC76E08);
  static const Color amberDarkest = Color(0xFF6E3B02);

  // Neutrals
  static const Color surfaceLight = Color(0xFFFCFBF9);
  static const Color borderLight = Color(0xFFEAE5E1);
  static const Color textMuted = Color(0xFF6E6A68);
  static const Color surfaceDark = Color(0xFF161515);

  // Logo Gradient
  static const LinearGradient logoGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      cyan,
      roseMist,
      coral,
      amber,
    ],
    stops: [0.0, 0.38, 0.72, 1.0],
  );

  // Dark Background Gradient (Splash, Login, Register, Forgot Password)
  static const LinearGradient darkBackgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      surfaceDark,
      cyanDarkest,
      surfaceDark,
      coralDarkest,
    ],
    stops: [0.0, 0.36, 0.72, 1.0],
  );

  // Light Gradient Background (Welcome Screen & Dashboard Screens)
  static const LinearGradient lightBackgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      surfaceLight,
      cyanLight,
      coralLight,
      amberLight,
    ],
    stops: [0.0, 0.38, 0.74, 1.0],
  );

  // Light Tint Card Decoration (Login, Register, Forgot Password Cards)
  static BoxDecoration lightTintCardDecoration({double radius = 24}) {
    return BoxDecoration(
      color: ivory.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderLight,
        width: 1.2,
      ),
      boxShadow: [
        BoxShadow(
          color: black.withValues(alpha: 0.22),
          blurRadius: 24,
          offset: const Offset(0, 12),
        ),
      ],
    );
  }
}

class AppTheme {
  static ThemeData get lightTheme {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: AppColors.coral,
      brightness: Brightness.light,
      primary: AppColors.coral,
      onPrimary: AppColors.ivory,
      primaryContainer: AppColors.coralLight,
      onPrimaryContainer: AppColors.coralDarkest,
      secondary: AppColors.cyan,
      onSecondary: AppColors.black,
      secondaryContainer: AppColors.cyanLight,
      onSecondaryContainer: AppColors.cyanDarkest,
      tertiary: AppColors.amber,
      onTertiary: AppColors.black,
      tertiaryContainer: AppColors.amberLight,
      onTertiaryContainer: AppColors.amberDarkest,
      surface: AppColors.surfaceLight,
      onSurface: AppColors.black,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
    );
  }

  static ThemeData get darkTheme {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: AppColors.coral,
      brightness: Brightness.dark,
      primary: AppColors.coralSoft,
      onPrimary: AppColors.coralDarkest,
      primaryContainer: AppColors.coralDark,
      onPrimaryContainer: AppColors.coralLight,
      secondary: AppColors.cyanSoft,
      onSecondary: AppColors.cyanDarkest,
      secondaryContainer: AppColors.cyanDark,
      onSecondaryContainer: AppColors.cyanLight,
      tertiary: AppColors.amberSoft,
      onTertiary: AppColors.amberDarkest,
      tertiaryContainer: AppColors.amberDark,
      onTertiaryContainer: AppColors.amberLight,
      surface: AppColors.surfaceDark,
      onSurface: AppColors.ivory,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
    );
  }
}