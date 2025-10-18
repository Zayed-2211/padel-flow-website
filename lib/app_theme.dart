import 'package:flutter/material.dart';

/// Unified Design System for Padel Manager App
/// NOTE: These are static fallback colors (Midnight Teal theme)
/// For dynamic theming, use Provider<ThemeProvider> in your widgets
class AppTheme {
  // Color Palette - Midnight Teal (Original Theme)
  static const Color primaryTeal = Color(0xFF06B6D4); // Brighter cyan
  static const Color primaryTealDark = Color(0xFF0891B2);
  static const Color backgroundDark = Color(0xFF0F172A);
  static const Color surfaceDark = Color(0xFF1E293B);
  static const Color cardDark = Color(0xFF334155);
  static const Color borderGray = Color(0xFF64748B); // Lighter gray
  static const Color textPrimary = Color(0xFFFFFFFF); // Pure white
  static const Color textSecondary = Color(0xFFCBD5E1); // Brighter gray
  static const Color textLight = Color(0xFFFFFFFF); // Alias for text on dark backgrounds
  static const Color successGreen = Color(0xFF22C55E); // Brighter green
  static const Color errorRed = Color(0xFFF87171); // Brighter red
  static const Color warningAmber = Color(0xFFFBBF24);
  static const Color infoBlue = Color(0xFF60A5FA); // Brighter blue
  
  // Team Colors for Matches - Vibrant and Clear
  static const Color team1Color = Color(0xFF60A5FA); // Bright blue
  static const Color team2Color = Color(0xFFF472B6); // Bright pink
  static const Color team1Bg = Color(0xFF3B82F6); // Vivid blue for bg
  static const Color team2Bg = Color(0xFFEC4899); // Vivid pink for bg

  // Typography - Readable & Consistent
  static const double fontSizeSmall = 12.0;
  static const double fontSizeMedium = 14.0;
  static const double fontSizeBody = 16.0;
  static const double fontSizeLarge = 18.0;
  static const double fontSizeTitle = 24.0;
  static const double fontSizeHero = 32.0;

  // Spacing
  static const double spacingTiny = 2.0;
  static const double spacingXSmall = 4.0;
  static const double spacingSmall = 8.0;
  static const double spacingMedium = 16.0;
  static const double spacingLarge = 24.0;
  static const double spacingXLarge = 32.0;
  
  // Icon Sizes
  static const double iconSizeSmall = 20.0;
  static const double iconSizeMedium = 24.0;
  static const double iconSizeLarge = 32.0;

  // Border Radius - Subtle & Modern
  static const double borderRadiusSmall = 8.0;
  static const double borderRadiusMedium = 12.0;
  static const double borderRadiusLarge = 16.0;
  static const double borderRadiusXLarge = 20.0;

  // Border Width
  static const double borderWidthThin = 1.0;
  static const double borderWidthMedium = 2.0;
  static const double borderWidthThick = 3.0; // For winner highlights
  
  // Component Sizes
  static const double buttonHeightStandard = 52.0; // Standard button height
  static const double buttonWidthNarrow = 200.0; // Narrow button width

  // Button Styles
  static ButtonStyle primaryButton({double? fontSize}) {
    return ElevatedButton.styleFrom(
      backgroundColor: primaryTeal,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(borderRadiusSmall),
      ),
      textStyle: TextStyle(
        fontSize: fontSize ?? fontSizeBody,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  static ButtonStyle secondaryButton({double? fontSize}) {
    return ElevatedButton.styleFrom(
      backgroundColor: cardDark,
      foregroundColor: textPrimary,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(borderRadiusSmall),
      ),
      textStyle: TextStyle(
        fontSize: fontSize ?? fontSizeBody,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  static ButtonStyle successButton({double? fontSize}) {
    return ElevatedButton.styleFrom(
      backgroundColor: successGreen,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(borderRadiusSmall),
      ),
      textStyle: TextStyle(
        fontSize: fontSize ?? fontSizeBody,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  static ButtonStyle dangerButton({double? fontSize}) {
    return ElevatedButton.styleFrom(
      backgroundColor: errorRed,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(borderRadiusSmall),
      ),
      textStyle: TextStyle(
        fontSize: fontSize ?? fontSizeBody,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  static ButtonStyle infoButton({double? fontSize}) {
    return ElevatedButton.styleFrom(
      backgroundColor: infoBlue,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(borderRadiusSmall),
      ),
      textStyle: TextStyle(
        fontSize: fontSize ?? fontSizeBody,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  static ButtonStyle warningButton({double? fontSize}) {
    return ElevatedButton.styleFrom(
      backgroundColor: warningAmber,
      foregroundColor: backgroundDark,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(borderRadiusSmall),
      ),
      textStyle: TextStyle(
        fontSize: fontSize ?? fontSizeBody,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  // Input Decoration
  static InputDecoration inputDecoration({
    String? label,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: surfaceDark,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadiusSmall),
        borderSide: const BorderSide(color: borderGray, width: borderWidthThin),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadiusSmall),
        borderSide: const BorderSide(color: borderGray, width: borderWidthThin),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadiusSmall),
        borderSide: const BorderSide(color: primaryTeal, width: borderWidthMedium),
      ),
      labelStyle: const TextStyle(color: textSecondary, fontSize: fontSizeMedium),
      hintStyle: const TextStyle(color: textSecondary, fontSize: fontSizeMedium),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  // Card Decoration
  static BoxDecoration cardDecoration({Color? borderColor}) {
    return BoxDecoration(
      color: surfaceDark,
      borderRadius: BorderRadius.circular(borderRadiusLarge),
      border: Border.all(
        color: borderColor ?? borderGray,
        width: borderWidthThin,
      ),
    );
  }

  // Text Styles
  static const TextStyle heroText = TextStyle(
    fontSize: fontSizeHero,
    fontWeight: FontWeight.bold,
    color: primaryTeal,
  );

  static const TextStyle titleText = TextStyle(
    fontSize: fontSizeTitle,
    fontWeight: FontWeight.bold,
    color: textPrimary,
  );

  static const TextStyle bodyText = TextStyle(
    fontSize: fontSizeBody,
    color: textPrimary,
  );

  static const TextStyle bodyTextSecondary = TextStyle(
    fontSize: fontSizeBody,
    color: textSecondary,
  );

  static const TextStyle smallText = TextStyle(
    fontSize: fontSizeSmall,
    color: textSecondary,
  );

  static const TextStyle labelText = TextStyle(
    fontSize: fontSizeMedium,
    color: textSecondary,
    fontWeight: FontWeight.w500,
  );

  // Theme Data
  static ThemeData darkTheme() {
    return ThemeData.dark().copyWith(
      scaffoldBackgroundColor: backgroundDark,
      primaryColor: primaryTeal,
      colorScheme: const ColorScheme.dark(
        primary: primaryTeal,
        secondary: primaryTeal,
        surface: surfaceDark,
        error: errorRed,
      ),
      cardTheme: CardTheme(
        color: surfaceDark,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadiusLarge),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: surfaceDark,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: fontSizeLarge,
          fontWeight: FontWeight.bold,
          color: textPrimary,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: primaryButton(),
      ),
    );
  }
}
