import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_typography.dart';
import 'app_spacing.dart';

/// Padel Manager Theme Data Generator
///
/// Generates Flutter ThemeData from our custom color palettes.

class AppThemeData {
  /// Generate dark theme from a color palette
  static ThemeData darkTheme(ColorPalette palette) {
    return ThemeData.dark().copyWith(
      scaffoldBackgroundColor: palette.backgroundDark,
      primaryColor: palette.primary,
      colorScheme: ColorScheme.dark(
        primary: palette.primary,
        secondary: palette.primary,
        surface: palette.surfaceDark,
        error: palette.error,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: palette.textPrimaryDark,
        onError: Colors.white,
      ),
      cardTheme: CardTheme(
        color: palette.cardDark,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.radiusBase),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.surfaceDark,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: palette.textPrimaryDark),
        titleTextStyle: TextStyle(
          fontSize: AppFontSize.lg,
          fontWeight: AppFontWeight.bold,
          color: palette.textPrimaryDark,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: palette.primary,
          foregroundColor: Colors.white,
          padding: AppSpacing.buttonPadding,
          shape: RoundedRectangleBorder(borderRadius: AppRadius.radiusMd),
          textStyle: TextStyle(
            fontSize: AppFontSize.md,
            fontWeight: AppFontWeight.semiBold,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.primary,
          textStyle: TextStyle(
            fontSize: AppFontSize.md,
            fontWeight: AppFontWeight.semiBold,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.primary,
          side: BorderSide(color: palette.primary, width: AppBorderWidth.base),
          padding: AppSpacing.buttonPadding,
          shape: RoundedRectangleBorder(borderRadius: AppRadius.radiusMd),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surfaceDark,
        border: OutlineInputBorder(
          borderRadius: AppRadius.radiusMd,
          borderSide: BorderSide(
            color: palette.borderDark,
            width: AppBorderWidth.thin,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.radiusMd,
          borderSide: BorderSide(
            color: palette.borderDark,
            width: AppBorderWidth.thin,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.radiusMd,
          borderSide: BorderSide(
            color: palette.primary,
            width: AppBorderWidth.medium,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.radiusMd,
          borderSide: BorderSide(
            color: palette.error,
            width: AppBorderWidth.thin,
          ),
        ),
        labelStyle: TextStyle(
          color: palette.textSecondaryDark,
          fontSize: AppFontSize.md,
        ),
        hintStyle: TextStyle(
          color: palette.textSecondaryDark,
          fontSize: AppFontSize.md,
        ),
        contentPadding: AppSpacing.inputPadding,
      ),
      dividerTheme: DividerThemeData(color: palette.borderDark),
      iconTheme: IconThemeData(color: palette.textPrimaryDark),
      textTheme: TextTheme(
        displayLarge: TextStyle(color: palette.textPrimaryDark),
        displayMedium: TextStyle(color: palette.textPrimaryDark),
        displaySmall: TextStyle(color: palette.textPrimaryDark),
        headlineLarge: TextStyle(color: palette.textPrimaryDark),
        headlineMedium: TextStyle(color: palette.textPrimaryDark),
        headlineSmall: TextStyle(color: palette.textPrimaryDark),
        titleLarge: TextStyle(color: palette.textPrimaryDark),
        titleMedium: TextStyle(color: palette.textPrimaryDark),
        titleSmall: TextStyle(color: palette.textPrimaryDark),
        bodyLarge: TextStyle(color: palette.textPrimaryDark),
        bodyMedium: TextStyle(color: palette.textPrimaryDark),
        bodySmall: TextStyle(color: palette.textSecondaryDark),
        labelLarge: TextStyle(color: palette.textPrimaryDark),
        labelMedium: TextStyle(color: palette.textSecondaryDark),
        labelSmall: TextStyle(color: palette.textSecondaryDark),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.surfaceDark,
        contentTextStyle: TextStyle(color: palette.textPrimaryDark),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.radiusMd),
        behavior: SnackBarBehavior.floating,
      ),
      dialogTheme: DialogTheme(
        backgroundColor: palette.cardDark,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.radiusLg),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surfaceDark,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.radiusTopBase),
      ),
      tabBarTheme: TabBarTheme(
        labelColor: palette.primary,
        unselectedLabelColor: palette.textSecondaryDark,
        indicatorColor: palette.primary,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.primary;
          }
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(Colors.white),
        side: BorderSide(color: palette.borderDark, width: AppBorderWidth.base),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.primary;
          }
          return palette.borderDark;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.primary.withOpacity(0.5);
          }
          return palette.surfaceDark;
        }),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: palette.primary,
        linearTrackColor: palette.borderDark,
      ),
    );
  }

  /// Generate light theme from a color palette
  static ThemeData lightTheme(ColorPalette palette) {
    return ThemeData.light().copyWith(
      scaffoldBackgroundColor: palette.backgroundLight,
      primaryColor: palette.primary,
      colorScheme: ColorScheme.light(
        primary: palette.primary,
        secondary: palette.primary,
        surface: palette.surfaceLight,
        error: palette.error,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: palette.textPrimaryLight,
        onError: Colors.white,
      ),
      cardTheme: CardTheme(
        color: palette.cardLight,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.radiusBase),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.surfaceLight,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: palette.textPrimaryLight),
        titleTextStyle: TextStyle(
          fontSize: AppFontSize.lg,
          fontWeight: AppFontWeight.bold,
          color: palette.textPrimaryLight,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: palette.primary,
          foregroundColor: Colors.white,
          padding: AppSpacing.buttonPadding,
          shape: RoundedRectangleBorder(borderRadius: AppRadius.radiusMd),
          textStyle: TextStyle(
            fontSize: AppFontSize.md,
            fontWeight: AppFontWeight.semiBold,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.primary,
          textStyle: TextStyle(
            fontSize: AppFontSize.md,
            fontWeight: AppFontWeight.semiBold,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.primary,
          side: BorderSide(color: palette.primary, width: AppBorderWidth.base),
          padding: AppSpacing.buttonPadding,
          shape: RoundedRectangleBorder(borderRadius: AppRadius.radiusMd),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.cardLight,
        border: OutlineInputBorder(
          borderRadius: AppRadius.radiusMd,
          borderSide: BorderSide(
            color: palette.borderLight,
            width: AppBorderWidth.thin,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.radiusMd,
          borderSide: BorderSide(
            color: palette.borderLight,
            width: AppBorderWidth.thin,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.radiusMd,
          borderSide: BorderSide(
            color: palette.primary,
            width: AppBorderWidth.medium,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.radiusMd,
          borderSide: BorderSide(
            color: palette.error,
            width: AppBorderWidth.thin,
          ),
        ),
        labelStyle: TextStyle(
          color: palette.textSecondaryLight,
          fontSize: AppFontSize.md,
        ),
        hintStyle: TextStyle(
          color: palette.textSecondaryLight,
          fontSize: AppFontSize.md,
        ),
        contentPadding: AppSpacing.inputPadding,
      ),
      dividerTheme: DividerThemeData(color: palette.borderLight),
      iconTheme: IconThemeData(color: palette.textPrimaryLight),
      textTheme: TextTheme(
        displayLarge: TextStyle(color: palette.textPrimaryLight),
        displayMedium: TextStyle(color: palette.textPrimaryLight),
        displaySmall: TextStyle(color: palette.textPrimaryLight),
        headlineLarge: TextStyle(color: palette.textPrimaryLight),
        headlineMedium: TextStyle(color: palette.textPrimaryLight),
        headlineSmall: TextStyle(color: palette.textPrimaryLight),
        titleLarge: TextStyle(color: palette.textPrimaryLight),
        titleMedium: TextStyle(color: palette.textPrimaryLight),
        titleSmall: TextStyle(color: palette.textPrimaryLight),
        bodyLarge: TextStyle(color: palette.textPrimaryLight),
        bodyMedium: TextStyle(color: palette.textPrimaryLight),
        bodySmall: TextStyle(color: palette.textSecondaryLight),
        labelLarge: TextStyle(color: palette.textPrimaryLight),
        labelMedium: TextStyle(color: palette.textSecondaryLight),
        labelSmall: TextStyle(color: palette.textSecondaryLight),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.textPrimaryLight,
        contentTextStyle: TextStyle(color: palette.surfaceLight),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.radiusMd),
        behavior: SnackBarBehavior.floating,
      ),
      dialogTheme: DialogTheme(
        backgroundColor: palette.surfaceLight,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.radiusLg),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surfaceLight,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.radiusTopBase),
      ),
      tabBarTheme: TabBarTheme(
        labelColor: palette.primary,
        unselectedLabelColor: palette.textSecondaryLight,
        indicatorColor: palette.primary,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.primary;
          }
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(Colors.white),
        side: BorderSide(
          color: palette.borderLight,
          width: AppBorderWidth.base,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.primary;
          }
          return palette.borderLight;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.primary.withOpacity(0.5);
          }
          return palette.cardLight;
        }),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: palette.primary,
        linearTrackColor: palette.borderLight,
      ),
    );
  }

  /// Get current dark theme
  static ThemeData get currentDarkTheme => darkTheme(AppColors.current);

  /// Get current light theme
  static ThemeData get currentLightTheme => lightTheme(AppColors.current);
}
