import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';

/// Theme Provider for instant theme switching without app restart
class ThemeProvider extends ChangeNotifier {
  String _selectedPaletteId = 'midnight_teal';
  String _selectedStyleId = 'rounded_smooth';
  
  String get selectedPaletteId => _selectedPaletteId;
  String get selectedStyleId => _selectedStyleId;
  
  // Get current theme configuration
  AppThemeConfig get currentTheme {
    final palette = _palettes.firstWhere(
      (p) => p.id == _selectedPaletteId,
      orElse: () => _palettes[0],
    );
    final style = _styles.firstWhere(
      (s) => s.id == _selectedStyleId,
      orElse: () => _styles[0],
    );
    return AppThemeConfig(palette: palette, style: style);
  }
  
  // Initialize from saved preferences
  Future<void> loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    _selectedPaletteId = prefs.getString('selectedColorPalette') ?? 'midnight_teal';
    _selectedStyleId = prefs.getString('selectedStyleVariant') ?? 'rounded_smooth';
    notifyListeners();
  }
  
  // Change palette and save
  Future<void> setPalette(String paletteId) async {
    _selectedPaletteId = paletteId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selectedColorPalette', paletteId);
    notifyListeners();
  }
  
  // Change style and save
  Future<void> setStyle(String styleId) async {
    _selectedStyleId = styleId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selectedStyleVariant', styleId);
    notifyListeners();
  }
  
  // Color Palettes - 5 Themes (Original + 4 New)
  static final List<ColorPalette> _palettes = [
    // 1. Midnight Teal (Dark) - ORIGINAL THEME
    ColorPalette(
      id: 'midnight_teal',
      name: 'Midnight Teal',
      description: 'Original theme - Cool and modern',
      isDark: true,
      primaryColor: Color(0xFF06B6D4), // Bright cyan
      secondaryColor: Color(0xFF0891B2), // Darker cyan
      accentColor: Color(0xFF22D3EE), // Light cyan
      backgroundDark: Color(0xFF0F172A), // Deep navy
      surfaceDark: Color(0xFF1E293B), // Slate
      cardDark: Color(0xFF334155), // Card slate
      textPrimary: Color(0xFFFFFFFF), // Pure white for better contrast
      textSecondary: Color(0xFFCBD5E1), // Light gray
      successGreen: Color(0xFF22C55E), // Green
      errorRed: Color(0xFFF87171), // Red
      warningAmber: Color(0xFFFBBF24), // Amber
      infoBlue: Color(0xFF60A5FA), // Blue
      team1Color: Color(0xFF60A5FA), // Bright blue
      team1Bg: Color(0xFF3B82F6), // Vivid blue
      team2Color: Color(0xFFF472B6), // Bright pink
      team2Bg: Color(0xFFEC4899), // Vivid pink
      borderGray: Color(0xFF64748B), // Border gray
    ),
    
    // 2. Golden Trophy (Dark) - Elegant, prestigious, and celebratory
    ColorPalette(
      id: 'golden_trophy',
      name: 'Golden Trophy',
      description: 'Elegant, prestigious, and celebratory',
      isDark: true,
      primaryColor: Color(0xFFE5C100), // Primary Button/CTA - Brighter Gold
      secondaryColor: Color(0xFFD4AF37), // Muted Text/Subtitles - Matte Gold
      accentColor: Color(0xFF800020), // Accent/Highlights - Burgundy
      backgroundDark: Color(0xFF0B0B0B), // Main Background - Matte Black
      surfaceDark: Color(0xFF222222), // Card/Surface BG - Charcoal
      cardDark: Color(0xFF222222), // Card/Surface BG - Charcoal
      textPrimary: Color(0xFFF5F5DC), // Primary Text/Icons - Beige
      textSecondary: Color(0xFFD4AF37), // Muted Text/Subtitles - Matte Gold
      successGreen: Color(0xFFE5C100), // Brighter Gold
      errorRed: Color(0xFF800020), // Burgundy
      warningAmber: Color(0xFFE5C100), // Brighter Gold
      infoBlue: Color(0xFFD4AF37), // Matte Gold
      team1Color: Color(0xFFE5C100), // Brighter Gold
      team1Bg: Color(0xFF444444), // Borders/Dividers - Mid Grey
      team2Color: Color(0xFF800020), // Burgundy
      team2Bg: Color(0xFF222222), // Charcoal
      borderGray: Color(0xFF444444), // Borders/Dividers - Mid Grey
    ),
    
    // 3. Fire & Ice (Dark) - High contrast, dynamic, and powerful
    ColorPalette(
      id: 'fire_ice',
      name: 'Fire & Ice',
      description: 'High contrast, dynamic, and powerful',
      isDark: true,
      primaryColor: Color(0xFFD90429), // Primary Button/CTA - Fiery Red
      secondaryColor: Color(0xFF80D4FF), // Accent/Highlights - Light Blue
      accentColor: Color(0xFF80D4FF), // Accent/Highlights - Light Blue
      backgroundDark: Color(0xFF0D1B2A), // Main Background - Dark Blue
      surfaceDark: Color(0xFF1B263B), // Card/Surface BG - Oxford Blue
      cardDark: Color(0xFF1B263B), // Card/Surface BG - Oxford Blue
      textPrimary: Color(0xFFE0E1DD), // Primary Text/Icons - Platinum
      textSecondary: Color(0xFF415A77), // Muted Text/Subtitles - Slate Grey
      successGreen: Color(0xFF80D4FF), // Light Blue
      errorRed: Color(0xFFD90429), // Fiery Red
      warningAmber: Color(0xFFD90429), // Fiery Red
      infoBlue: Color(0xFF80D4FF), // Light Blue
      team1Color: Color(0xFFD90429), // Fiery Red
      team1Bg: Color(0xFF1B263B), // Oxford Blue
      team2Color: Color(0xFF80D4FF), // Light Blue
      team2Bg: Color(0xFF0D1B2A), // Dark Blue
      borderGray: Color(0xFF415A77), // Borders/Dividers - Slate Grey
    ),
    
    // 4. Coastal Clash (Light) - Relaxed, airy, and refreshing
    ColorPalette(
      id: 'coastal_clash',
      name: 'Coastal Clash',
      description: 'Relaxed, airy, and refreshing',
      isDark: false,
      primaryColor: Color(0xFFFF6B6B), // Primary Button/CTA - Coral Pink
      secondaryColor: Color(0xFF4ECDC4), // Accent/Highlights - Turquoise
      accentColor: Color(0xFF4ECDC4), // Accent/Highlights - Turquoise
      backgroundDark: Color(0xFFFCFFF5), // Main Background - Mint Cream
      surfaceDark: Color(0xFFE1EFE6), // Card/Surface BG - Light Green-Blue
      cardDark: Color(0xFFE1EFE6), // Card/Surface BG - Light Green-Blue
      textPrimary: Color(0xFF3D5A6C), // Primary Text/Icons - Slate Blue
      textSecondary: Color(0xFFC4C4C4), // Muted Text/Subtitles - Silver
      successGreen: Color(0xFF4ECDC4), // Turquoise
      errorRed: Color(0xFFFF6B6B), // Coral Pink
      warningAmber: Color(0xFFFFE66D), // Yellow (not in guide but needed)
      infoBlue: Color(0xFF4ECDC4), // Turquoise
      team1Color: Color(0xFF4ECDC4), // Turquoise
      team1Bg: Color(0xFFE1EFE6), // Light Green-Blue
      team2Color: Color(0xFFFF6B6B), // Coral Pink
      team2Bg: Color(0xFFFCFFF5), // Mint Cream
      borderGray: Color(0xFFC4C4C4), // Borders/Dividers - Silver
    ),
    
    // 5. Padel Pop (Dark) - Fun, social, and full of youthful energy
    ColorPalette(
      id: 'padel_pop',
      name: 'Padel Pop',
      description: 'Fun, social, and full of youthful energy',
      isDark: true,
      primaryColor: Color(0xFFE92964), // Primary Button/CTA - Bright Magenta
      secondaryColor: Color(0xFFBEEB34), // Accent/Highlights - Lime Green
      accentColor: Color(0xFFBEEB34), // Accent/Highlights - Lime Green
      backgroundDark: Color(0xFF0A1931), // Main Background - Deep Oxford Blue
      surfaceDark: Color(0xFF534D56), // Card/Surface BG - Davy's Grey
      cardDark: Color(0xFF534D56), // Card/Surface BG - Davy's Grey
      textPrimary: Color(0xFFF7F7F7), // Primary Text/Icons - Light Grey
      textSecondary: Color(0xFFFFC947), // Muted Text/Subtitles - Saffron Yellow
      successGreen: Color(0xFFBEEB34), // Lime Green
      errorRed: Color(0xFFE92964), // Bright Magenta
      warningAmber: Color(0xFFFFC947), // Saffron Yellow
      infoBlue: Color(0xFF185ADB), // Bright Blue
      team1Color: Color(0xFFE92964), // Bright Magenta
      team1Bg: Color(0xFF534D56), // Davy's Grey
      team2Color: Color(0xFFBEEB34), // Lime Green
      team2Bg: Color(0xFF0A1931), // Deep Oxford Blue
      borderGray: Color(0xFF185ADB), // Borders/Dividers - Bright Blue
    ),
  ];
  
  // Style Variants - Only 2 styles
  static final List<StyleVariant> _styles = [
    // 1. Rounded Smooth (Default)
    StyleVariant(
      id: 'rounded_smooth',
      name: 'Rounded Smooth',
      description: 'Comfortable rounded corners with gradients',
      fontFamily: 'Roboto',
      fontSizeMultiplier: 1.0,
      spacingMultiplier: 1.0,
      borderRadiusMultiplier: 1.0,
      useGradients: true,
      buttonElevation: 2.0,
      compactMode: false,
    ),
    
    // 2. Sharp Minimal (Less outlines, sharp corners)
    StyleVariant(
      id: 'sharp_minimal',
      name: 'Sharp Minimal',
      description: 'Sharp corners with minimal outlines',
      fontFamily: 'Roboto',
      fontSizeMultiplier: 1.0,
      spacingMultiplier: 0.85,
      borderRadiusMultiplier: 0.2, // Very sharp corners
      useGradients: false, // No gradients - flat colors
      buttonElevation: 1.0, // Less elevation
      compactMode: true, // Less padding
    ),
  ];
  
  // Getters for UI
  List<ColorPalette> get palettes => _palettes;
  List<StyleVariant> get styles => _styles;
}

/// Color Palette Definition
class ColorPalette {
  final String id;
  final String name;
  final String description;
  final bool isDark;
  
  final Color primaryColor;
  final Color secondaryColor;
  final Color accentColor;
  final Color backgroundDark;
  final Color surfaceDark;
  final Color cardDark;
  final Color textPrimary;
  final Color textSecondary;
  final Color successGreen;
  final Color errorRed;
  final Color warningAmber;
  final Color infoBlue;
  final Color team1Color;
  final Color team1Bg;
  final Color team2Color;
  final Color team2Bg;
  final Color borderGray;

  const ColorPalette({
    required this.id,
    required this.name,
    required this.description,
    required this.isDark,
    required this.primaryColor,
    required this.secondaryColor,
    required this.accentColor,
    required this.backgroundDark,
    required this.surfaceDark,
    required this.cardDark,
    required this.textPrimary,
    required this.textSecondary,
    required this.successGreen,
    required this.errorRed,
    required this.warningAmber,
    required this.infoBlue,
    required this.team1Color,
    required this.team1Bg,
    required this.team2Color,
    required this.team2Bg,
    required this.borderGray,
  });
}

/// Style Variant Definition
class StyleVariant {
  final String id;
  final String name;
  final String description;
  final String fontFamily;
  final double fontSizeMultiplier;
  final double spacingMultiplier;
  final double borderRadiusMultiplier;
  final bool useGradients;
  final double buttonElevation;
  final bool compactMode;

  const StyleVariant({
    required this.id,
    required this.name,
    required this.description,
    required this.fontFamily,
    required this.fontSizeMultiplier,
    required this.spacingMultiplier,
    required this.borderRadiusMultiplier,
    required this.useGradients,
    required this.buttonElevation,
    required this.compactMode,
  });
}

/// Combined theme configuration
class AppThemeConfig {
  final ColorPalette palette;
  final StyleVariant style;
  
  const AppThemeConfig({
    required this.palette,
    required this.style,
  });
  
  // Responsive sizing based on screen width
  double getResponsiveFontSize(BuildContext context, double baseSize) {
    final width = MediaQuery.of(context).size.width;
    final scaleFactor = width / 375.0; // Base width (iPhone SE)
    return baseSize * style.fontSizeMultiplier * scaleFactor.clamp(0.8, 1.3);
  }
  
  double getResponsiveSpacing(BuildContext context, double baseSpacing) {
    final width = MediaQuery.of(context).size.width;
    final scaleFactor = width / 375.0;
    return baseSpacing * style.spacingMultiplier * scaleFactor.clamp(0.8, 1.2);
  }
  
  double getResponsiveBorderRadius(BuildContext context, double baseRadius) {
    return baseRadius * style.borderRadiusMultiplier;
  }
  
  // Base sizes
  static const double baseFontSizeHero = 32.0;
  static const double baseFontSizeTitle = 20.0;
  static const double baseFontSizeLarge = 18.0;
  static const double baseFontSizeMedium = 16.0;
  static const double baseFontSizeSmall = 14.0;
  
  static const double baseSpacingXSmall = 4.0;
  static const double baseSpacingSmall = 8.0;
  static const double baseSpacingMedium = 16.0;
  static const double baseSpacingLarge = 24.0;
  static const double baseSpacingXLarge = 32.0;
  
  static const double baseBorderRadiusSmall = 8.0;
  static const double baseBorderRadiusMedium = 12.0;
  static const double baseBorderRadiusLarge = 16.0;
}

/// Helper to get current theme from anywhere in the app
AppThemeConfig getTheme(BuildContext context) {
  return Provider.of<ThemeProvider>(context, listen: false).currentTheme;
}

/// Helper to get colors from anywhere
ColorPalette getColors(BuildContext context) {
  return Provider.of<ThemeProvider>(context, listen: false).currentTheme.palette;
}
