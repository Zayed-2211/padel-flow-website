import 'package:flutter/material.dart';

/// Padel Manager Color System
///
/// This file defines all color palettes for the app.
/// Each theme has dark and light mode variants.
///
/// Usage:
/// ```dart
/// final colors = AppColors.current; // Gets active theme
/// final bg = colors.background(context); // Theme-aware color
/// ```

// ============================================
// THEME ENUM
// ============================================

enum AppThemeType {
  legacy, // Original colors (for backward compatibility)
  ocean, // Teal/Cyan focused (default new theme)
  midnight, // Deep blue/purple
  forest, // Green/emerald
}

// ============================================
// COLOR PALETTE BASE CLASS
// ============================================

abstract class ColorPalette {
  // Primary brand color
  Color get primary;
  Color get primaryDark;

  // Background colors
  Color get backgroundDark;
  Color get backgroundLight;

  // Surface colors (cards, dialogs)
  Color get surfaceDark;
  Color get surfaceLight;

  // Card colors (elevated surfaces)
  Color get cardDark;
  Color get cardLight;

  // Border colors
  Color get borderDark;
  Color get borderLight;

  // Text colors
  Color get textPrimaryDark;
  Color get textPrimaryLight;
  Color get textSecondaryDark;
  Color get textSecondaryLight;

  // Semantic colors (same across themes)
  Color get success => const Color(0xFF22C55E);
  Color get error => const Color(0xFFEF4444);
  Color get warning => const Color(0xFFFBBF24);
  Color get info => const Color(0xFF3B82F6);

  // Status colors (same across themes)
  Color get statusTbd => const Color(0xFF6B7280);
  Color get statusScheduled => const Color(0xFF3B82F6);
  Color get statusPlaying => const Color(0xFFF59E0B);
  Color get statusFinished => const Color(0xFF22C55E);
  Color get statusCancelled => const Color(0xFFEF4444);

  // Match result colors
  Color get winner => const Color(0xFF22C55E);
  Color get loser => const Color(0xFFEF4444);
  Color get draw => const Color(0xFFF59E0B);

  // Special colors
  Color get gold => const Color(0xFFFFD700);
  Color get silver => const Color(0xFFC0C0C0);
  Color get bronze => const Color(0xFFCD7F32);

  // Theme-aware getters
  Color background(BuildContext context) =>
      _isDark(context) ? backgroundDark : backgroundLight;

  Color surface(BuildContext context) =>
      _isDark(context) ? surfaceDark : surfaceLight;

  Color card(BuildContext context) => _isDark(context) ? cardDark : cardLight;

  Color border(BuildContext context) =>
      _isDark(context) ? borderDark : borderLight;

  Color textPrimary(BuildContext context) =>
      _isDark(context) ? textPrimaryDark : textPrimaryLight;

  Color textSecondary(BuildContext context) =>
      _isDark(context) ? textSecondaryDark : textSecondaryLight;

  bool _isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;
}

// ============================================
// LEGACY THEME (Original Colors)
// ============================================

class LegacyPalette extends ColorPalette {
  @override
  Color get primary => const Color(0xFF06B6D4);
  @override
  Color get primaryDark => const Color(0xFF0891B2);

  @override
  Color get backgroundDark => const Color(0xFF0F172A);
  @override
  Color get backgroundLight => const Color(0xFFF8FAFC);

  @override
  Color get surfaceDark => const Color(0xFF1E293B);
  @override
  Color get surfaceLight => const Color(0xFFFFFFFF);

  @override
  Color get cardDark => const Color(0xFF334155);
  @override
  Color get cardLight => const Color(0xFFF1F5F9);

  @override
  Color get borderDark => const Color(0xFF64748B);
  @override
  Color get borderLight => const Color(0xFFE2E8F0);

  @override
  Color get textPrimaryDark => const Color(0xFFFFFFFF);
  @override
  Color get textPrimaryLight => const Color(0xFF0F172A);

  @override
  Color get textSecondaryDark => const Color(0xFFCBD5E1);
  @override
  Color get textSecondaryLight => const Color(0xFF64748B);
}

// ============================================
// OCEAN THEME (Teal/Cyan - Default New Theme)
// ============================================

class OceanPalette extends ColorPalette {
  @override
  Color get primary => const Color(0xFF0EA5E9); // Sky-500
  @override
  Color get primaryDark => const Color(0xFF0284C7); // Sky-600

  @override
  Color get backgroundDark => const Color(0xFF0C1222); // Deeper, richer dark
  @override
  Color get backgroundLight => const Color(0xFFF0F9FF); // Sky-50

  @override
  Color get surfaceDark => const Color(0xFF1E293B); // Slate-800
  @override
  Color get surfaceLight => const Color(0xFFFFFFFF);

  @override
  Color get cardDark => const Color(0xFF1E3A5F); // Custom blue-gray
  @override
  Color get cardLight => const Color(0xFFE0F2FE); // Sky-100

  @override
  Color get borderDark => const Color(0xFF475569); // Slate-600
  @override
  Color get borderLight => const Color(0xFFBAE6FD); // Sky-200

  @override
  Color get textPrimaryDark => const Color(0xFFF0F9FF); // Sky-50
  @override
  Color get textPrimaryLight => const Color(0xFF0C4A6E); // Sky-900

  @override
  Color get textSecondaryDark => const Color(0xFF7DD3FC); // Sky-300
  @override
  Color get textSecondaryLight => const Color(0xFF0369A1); // Sky-700
}

// ============================================
// MIDNIGHT THEME (Deep Blue/Purple)
// ============================================

class MidnightPalette extends ColorPalette {
  @override
  Color get primary => const Color(0xFF8B5CF6); // Violet-500
  @override
  Color get primaryDark => const Color(0xFF7C3AED); // Violet-600

  @override
  Color get backgroundDark => const Color(0xFF0F0A1A); // Deep purple-black
  @override
  Color get backgroundLight => const Color(0xFFFAF5FF); // Violet-50

  @override
  Color get surfaceDark => const Color(0xFF1E1B2E); // Dark purple
  @override
  Color get surfaceLight => const Color(0xFFFFFFFF);

  @override
  Color get cardDark => const Color(0xFF2D2640); // Purple-gray
  @override
  Color get cardLight => const Color(0xFFF3E8FF); // Violet-100

  @override
  Color get borderDark => const Color(0xFF6B5B7A); // Muted purple
  @override
  Color get borderLight => const Color(0xFFDDD6FE); // Violet-200

  @override
  Color get textPrimaryDark => const Color(0xFFFAF5FF); // Violet-50
  @override
  Color get textPrimaryLight => const Color(0xFF4C1D95); // Violet-900

  @override
  Color get textSecondaryDark => const Color(0xFFC4B5FD); // Violet-300
  @override
  Color get textSecondaryLight => const Color(0xFF6D28D9); // Violet-700
}

// ============================================
// FOREST THEME (Green/Emerald)
// ============================================

class ForestPalette extends ColorPalette {
  @override
  Color get primary => const Color(0xFF10B981); // Emerald-500
  @override
  Color get primaryDark => const Color(0xFF059669); // Emerald-600

  @override
  Color get backgroundDark => const Color(0xFF0A1410); // Deep forest
  @override
  Color get backgroundLight => const Color(0xFFECFDF5); // Emerald-50

  @override
  Color get surfaceDark => const Color(0xFF1A2E26); // Dark green
  @override
  Color get surfaceLight => const Color(0xFFFFFFFF);

  @override
  Color get cardDark => const Color(0xFF234338); // Forest green
  @override
  Color get cardLight => const Color(0xFFD1FAE5); // Emerald-100

  @override
  Color get borderDark => const Color(0xFF4D7C6B); // Muted green
  @override
  Color get borderLight => const Color(0xFFA7F3D0); // Emerald-200

  @override
  Color get textPrimaryDark => const Color(0xFFECFDF5); // Emerald-50
  @override
  Color get textPrimaryLight => const Color(0xFF064E3B); // Emerald-900

  @override
  Color get textSecondaryDark => const Color(0xFF6EE7B7); // Emerald-300
  @override
  Color get textSecondaryLight => const Color(0xFF047857); // Emerald-700
}

// ============================================
// APP COLORS - SINGLETON ACCESS
// ============================================

class AppColors {
  static final Map<AppThemeType, ColorPalette> _palettes = {
    AppThemeType.legacy: LegacyPalette(),
    AppThemeType.ocean: OceanPalette(),
    AppThemeType.midnight: MidnightPalette(),
    AppThemeType.forest: ForestPalette(),
  };

  static AppThemeType _currentTheme = AppThemeType.legacy;

  /// Get the current color palette
  static ColorPalette get current => _palettes[_currentTheme]!;

  /// Get a specific palette by type
  static ColorPalette getPalette(AppThemeType type) => _palettes[type]!;

  /// Set the current theme
  static void setTheme(AppThemeType type) {
    _currentTheme = type;
  }

  /// Get current theme type
  static AppThemeType get currentTheme => _currentTheme;

  /// Get all available theme types
  static List<AppThemeType> get availableThemes => AppThemeType.values;

  /// Get theme display name
  static String getThemeName(AppThemeType type) {
    switch (type) {
      case AppThemeType.legacy:
        return 'Classic';
      case AppThemeType.ocean:
        return 'Ocean';
      case AppThemeType.midnight:
        return 'Midnight';
      case AppThemeType.forest:
        return 'Forest';
    }
  }
}

// ============================================
// GRADIENT DEFINITIONS
// ============================================

class AppGradients {
  // Button gradients (consistent across themes)
  static LinearGradient mixer(ColorPalette palette) => LinearGradient(
    colors: [palette.primary, palette.primary.withOpacity(0.8)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient team = LinearGradient(
    colors: [Color(0xFF1565C0), Color(0xFF1976D2)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient join = LinearGradient(
    colors: [Color(0xFF7B1FA2), Color(0xFF9C27B0)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient history = LinearGradient(
    colors: [Color(0xFFFF6F00), Color(0xFFFF8F00)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient resume = LinearGradient(
    colors: [Color(0xFF059669), Color(0xFF10B981)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Card/Dialog gradients
  static LinearGradient cardGradient(
    BuildContext context,
    ColorPalette palette,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return LinearGradient(
      colors:
          isDark
              ? [palette.cardDark, palette.surfaceDark]
              : [palette.surfaceLight, palette.cardLight],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }
}
