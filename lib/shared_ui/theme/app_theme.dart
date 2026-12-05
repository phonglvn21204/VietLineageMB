import 'package:flutter/material.dart';
import '../constants/app_assets.dart';
import '../constants/app_colors.dart';
import '../constants/app_sizes.dart';

ThemeData appTheme() {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppSizes.controlRadius),
    borderSide: const BorderSide(color: AppColors.controlBorder),
  );
  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppSizes.radius),
  );
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.green).copyWith(
    primary: AppColors.green,
    onPrimary: Colors.white,
    primaryContainer: AppColors.greenSoft,
    onPrimaryContainer: AppColors.green,
    surface: AppColors.surface,
    surfaceTint: Colors.transparent,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.secondaryText,
    error: AppColors.danger,
    secondary: AppColors.goldText,
    secondaryContainer: AppColors.goldSoft,
    onSecondaryContainer: AppColors.goldText,
    outline: AppColors.controlBorder,
    outlineVariant: AppColors.border,
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: AppAssets.fontFamily,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.paper,
    textTheme: const TextTheme(
      headlineSmall: TextStyle(
        fontSize: AppSizes.titleSize,
        fontWeight: FontWeight.w700,
        color: AppColors.green,
      ),
      titleLarge: TextStyle(fontWeight: FontWeight.w700),
      titleMedium: TextStyle(fontWeight: FontWeight.w600),
      bodyLarge: TextStyle(fontSize: AppSizes.bodySize),
      labelLarge: TextStyle(fontWeight: FontWeight.w600),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.green,
      foregroundColor: Colors.white,
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      shadowColor: AppColors.heritageShadow,
      margin: const EdgeInsets.only(bottom: AppSizes.small),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radius),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColors.goldText, width: 2),
      ),
      errorBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColors.danger),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(AppSizes.buttonWidth, AppSizes.buttonHeight),
        shape: shape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(AppSizes.buttonWidth, AppSizes.buttonHeight),
        shape: shape,
        side: const BorderSide(color: AppColors.controlBorder),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(AppSizes.buttonWidth, AppSizes.buttonHeight),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.green,
      indicatorColor: AppColors.goldLight,
      elevation: 0,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? AppColors.green : AppColors.goldSoft,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          color: selected ? Colors.white : AppColors.goldSoft,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          fontSize: AppSizes.labelSize,
        );
      }),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.greenSoft,
      selectedColor: AppColors.goldSoft,
      labelStyle: const TextStyle(color: AppColors.green),
      side: const BorderSide(color: AppColors.border),
      shape: shape,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: shape,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
    ),
  );
}
