import 'package:material_ui/material_ui.dart';

/// Warm, playful "game map" palette. Placeholder colors, not the operator's
/// brand; revisit when the final illustration arrives (phase 5).
abstract final class AppColors {
  static const sunset = Color(0xFFE8833A); // primary: warm orange
  static const pine = Color(0xFF3F7D58); // secondary: forest green
  static const sky = Color(0xFF4A90C2); // tertiary: mountain sky
  static const parchment = Color(0xFFFFF6E8); // background
  static const bark = Color(0xFF4A3426); // text on light surfaces
}

const _radius = 20.0;

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.sunset,
    primary: AppColors.sunset,
    secondary: AppColors.pine,
    tertiary: AppColors.sky,
    surface: AppColors.parchment,
    onSurface: AppColors.bark,
  );
  final rounded = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(_radius),
  );

  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.parchment,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.parchment,
      foregroundColor: AppColors.bark,
      centerTitle: true,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: AppColors.bark,
        fontSize: 22,
        fontWeight: FontWeight.w800,
      ),
    ),
    cardTheme: CardThemeData(
      shape: rounded,
      elevation: 3,
      color: Colors.white,
      margin: const EdgeInsets.all(8),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(shape: const StadiumBorder()),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(shape: rounded),
    chipTheme: const ChipThemeData(shape: StadiumBorder()),
    bottomSheetTheme: const BottomSheetThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(_radius)),
      ),
    ),
  );
}
