import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Enum representing the available theme modes
enum AppThemeMode {
  dark,
  light,
  system,
}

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

/// Provider for managing app theme state
class ThemeProvider extends ChangeNotifier {
  static const String _themeKey = 'app_theme_mode';
  
  // Force dark mode
  final AppThemeMode _themeMode = AppThemeMode.dark;
  bool _isInitialized = false;

  /// Current theme mode - always dark
  AppThemeMode get themeMode => AppThemeMode.dark;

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
    // No need to load preference anymore as we enforce dark mode
    _isInitialized = true;
    notifyListeners();
  }

  /// Set the theme mode - disabled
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
