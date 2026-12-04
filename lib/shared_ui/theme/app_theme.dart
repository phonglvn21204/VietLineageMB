import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_sizes.dart';

ThemeData appTheme() {
  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppSizes.radius),
    side: const BorderSide(color: AppColors.border),
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Be Vietnam Pro',
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.green).copyWith(
      primary: AppColors.green,
      onPrimary: Colors.white,
      primaryContainer: AppColors.greenSoft,
      onPrimaryContainer: AppColors.green,
      secondary: AppColors.goldText,
      secondaryContainer: AppColors.goldSoft,
      onSecondaryContainer: AppColors.goldText,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      surfaceTint: Colors.transparent,
      error: AppColors.danger,
      outline: AppColors.border,
    ),
    scaffoldBackgroundColor: AppColors.paper,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.green,
      foregroundColor: Colors.white,
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
          fontFamily: 'Be Vietnam Pro',
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: Colors.white),
    ),
    cardTheme: CardTheme(
      elevation: 0,
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: shape,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSizes.radius),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSizes.radius),
        borderSide: const BorderSide(color: AppColors.border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(AppSizes.buttonWidth, AppSizes.buttonHeight),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radius),
        ),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.greenSoft,
    ),
  );
}
