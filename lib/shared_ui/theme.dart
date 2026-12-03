import 'package:flutter/material.dart';

abstract final class AppColors {
  static const green = Color(0xFF012D1D);
  static const paper = Color(0xFFF5F0E6);
  static const surface = Color(0xFFFBF8F1);
  static const gold = Color(0xFFC6922E);
  static const goldText = Color(0xFF885B25);
  static const border = Color(0xFFD8CEBC);
  static const ink = Color(0xFF24231F);
  static const danger = Color(0xFF9A3025);
}

ThemeData appTheme() => ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: AppColors.green).copyWith(
    primary: AppColors.green, onPrimary: Colors.white, surface: AppColors.surface,
    onSurface: AppColors.ink, error: AppColors.danger,
    secondary: AppColors.goldText, outline: AppColors.border),
  scaffoldBackgroundColor: AppColors.paper,
  appBarTheme: const AppBarTheme(backgroundColor: AppColors.green,
    foregroundColor: Colors.white, centerTitle: false),
  inputDecorationTheme: InputDecorationTheme(
    filled: true, fillColor: AppColors.surface,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  ),
  filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
    minimumSize: const Size(64, 48),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
  navigationBarTheme: const NavigationBarThemeData(backgroundColor: AppColors.surface),
);
