import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_colors.dart';

/// Enum representing the available theme modes
enum AppThemeMode { dark, light, system }

/// Extension to get display name for theme modes
extension AppThemeModeExtension on AppThemeMode {
  String get displayName {
    switch (this) {
      case AppThemeMode.dark:
        return 'Dark';
      case AppThemeMode.light:
        return 'Light';
      case AppThemeMode.system:
        return 'System';
    }
  }

  IconData get icon {
    switch (this) {
      case AppThemeMode.dark:
        return Icons.dark_mode;
      case AppThemeMode.light:
        return Icons.light_mode;
      case AppThemeMode.system:
        return Icons.settings_brightness;
    }
  }
}

/// Provider for managing app theme state (dark/light mode + color palette)
class ThemeProvider extends ChangeNotifier {
  static const String _themeKey = 'app_theme_mode';
  static const String _paletteKey = 'app_color_palette';

  // Force dark mode for now
  final AppThemeMode _themeMode = AppThemeMode.dark;
  AppThemeType _colorPalette = AppThemeType.legacy;
  bool _isInitialized = false;

  /// Current theme mode - always dark
  AppThemeMode get themeMode => AppThemeMode.dark;

  /// Current color palette
  AppThemeType get colorPalette => _colorPalette;

  /// Get the current color palette object
  ColorPalette get palette => AppColors.getPalette(_colorPalette);

  /// Whether the provider has been initialized
  bool get isInitialized => _isInitialized;

  /// Check if dark mode is currently active - always true
  bool isDarkMode(BuildContext context) {
    return true;
  }

  /// Convert to Flutter's ThemeMode for MaterialApp
  ThemeMode get flutterThemeMode {
    return ThemeMode.dark;
  }

  /// Initialize the provider
  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Load saved color palette
      final savedPalette = prefs.getString(_paletteKey);
      if (savedPalette != null) {
        _colorPalette = AppThemeType.values.firstWhere(
          (t) => t.name == savedPalette,
          orElse: () => AppThemeType.legacy,
        );
        AppColors.setTheme(_colorPalette);
      }
    } catch (e) {
      // Default to legacy if there's an error
      _colorPalette = AppThemeType.legacy;
    }

    _isInitialized = true;
    notifyListeners();
  }

  /// Set the color palette and persist the choice
  Future<void> setColorPalette(AppThemeType palette) async {
    if (_colorPalette == palette) return;

    _colorPalette = palette;
    AppColors.setTheme(palette);
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_paletteKey, palette.name);
    } catch (e) {
      // Silently fail - palette will still work for current session
    }
  }

  /// Set the theme mode - disabled (always dark)
  Future<void> setThemeMode(AppThemeMode mode) async {
    // Disabled - always dark
    notifyListeners();
  }

  /// Toggle between dark and light modes - disabled
  Future<void> toggleTheme() async {
    // Disabled
  }

  /// Cycle through all theme modes - disabled
  Future<void> cycleThemeMode() async {
    // Disabled
  }
}
