import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_sizes.dart';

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
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppSizes.radius)),
  ),
  filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
    minimumSize: const Size(AppSizes.buttonWidth, AppSizes.buttonHeight),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radius)))),
  navigationBarTheme: const NavigationBarThemeData(backgroundColor: AppColors.surface),
);
