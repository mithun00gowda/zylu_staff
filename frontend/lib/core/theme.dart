import 'package:flutter/material.dart';

/// SPEC "Colour palette (v2)". Green is reserved for "active & more than 5 years".
class AppColors {
  // Brand & chrome
  static const brand = Color(0xFF5B3CC4);
  static const brandSoft = Color(0xFFEDE8FB);
  static const sidebar = Color(0xFF17142B);
  static const sidebarMuted = Color(0xFF9C97B8);
  static const page = Color(0xFFF5F4FA);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFE6E4EE);
  static const textPrimary = Color(0xFF191919);
  static const textSecondary = Color(0xFF666666);

  // Reserved highlight (FR-7)
  static const highlightBackground = Color(0xFFE8F5E9);
  static const highlightBorder = Color(0xFF2E7D32);
  static const highlightText = Color(0xFF1B5E20);

  // Chart series (validated with the dataviz palette checker)
  static const seriesOther = Color(0xFF6A4CE2);
  static const seriesLongServing = Color(0xFF2E7D32);
  static const gridline = Color(0xFFE7E7E7);
  static const axis = Color(0xFFC2C2C2);

  // Status, always paired with an icon and a label
  static const good = Color(0xFF0AAC23);
  static const warning = Color(0xFFFBB315);
  static const critical = Color(0xFFDC3C3D);

  // Kept for compatibility with earlier code
  static const seed = brand;
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.brand, primary: AppColors.brand, surface: AppColors.surface);
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.page,
    textTheme: base.textTheme.apply(bodyColor: AppColors.textPrimary, displayColor: AppColors.textPrimary),
    appBarTheme: const AppBarTheme(
      centerTitle: false,
      backgroundColor: AppColors.page,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      isDense: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      side: const BorderSide(color: AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border, space: 1),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: AppColors.sidebar, borderRadius: BorderRadius.circular(8)),
      textStyle: const TextStyle(color: Colors.white, fontSize: 12),
      waitDuration: const Duration(milliseconds: 150),
    ),
  );
}
