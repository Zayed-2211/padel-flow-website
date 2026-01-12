import 'package:flutter/material.dart';
import 'models/team_tournament_models.dart';
import 'theme/theme.dart';

/// Unified Design System for Padel Manager App
///
/// This class provides backward compatibility with the existing codebase
/// while delegating to the new theme system in lib/theme/.
///
/// For new code, prefer using:
/// - AppColors.current for colors
/// - AppTextStyle for text styles
/// - AppSpacing for spacing
/// - AppRadius for border radius
class AppTheme {
  // ============================================
  // COLOR PALETTE - Base Colors
  // ============================================
  static const Color primaryTeal = Color(0xFF06B6D4); // Brighter cyan
  static const Color primaryTealDark = Color(0xFF0891B2);
  static const Color backgroundDark = Color(0xFF0F172A);
  static const Color surfaceDark = Color(0xFF1E293B);
  static const Color cardDark = Color(0xFF334155);
  static const Color borderGray = Color(0xFF64748B); // Lighter gray
  static const Color textPrimary = Color(0xFFFFFFFF); // Pure white
  static const Color textSecondary = Color(0xFFCBD5E1); // Brighter gray
  static const Color textLight = Color(
    0xFFFFFFFF,
  ); // Alias for text on dark backgrounds
  static const Color successGreen = Color(0xFF22C55E); // Brighter green
  static const Color errorRed = Color(0xFFF87171); // Brighter red
  static const Color warningAmber = Color(0xFFFBBF24);
  static const Color infoBlue = Color(0xFF60A5FA); // Brighter blue

  // Team Colors for Matches - Cyanish theme (TEST)
  static const Color team1Color = Color(0xFF00BCD4); // Cyan
  static const Color team2Color = Color(0xFF26C6DA); // Light cyan
  static const Color team1Bg = Color(0xFF00ACC1); // Darker cyan for bg
  static const Color team2Bg = Color(0xFF4DD0E1); // Lighter cyan for bg

  // ============================================
  // STATUS COLORS - Match/Round/Stage Status
  // ============================================
  static const Color statusTbd = Color(0xFF9E9E9E); // Grey
  static const Color statusScheduled = Color(0xFF2196F3); // Blue
  static const Color statusPlayingNow = Color(0xFFFF9800); // Orange
  static const Color statusFinished = Color(0xFF4CAF50); // Green
  static const Color statusCancelled = Color(0xFFF44336); // Red
  static const Color statusPending = Color(0xFF9E9E9E); // Grey (same as TBD)

  // ============================================
  // MATCH RESULT COLORS - Winner/Loser
  // ============================================
  static const Color winnerColor = Color(0xFF4CAF50); // Green
  static const Color loserColor = Color(0xFFF44336); // Red
  static const Color drawColor = Color(0xFFFF9800); // Orange

  // ============================================
  // SPECIAL MATCH COLORS - Finals/Third Place
  // ============================================
  static const Color thirdPlaceBronze = Color(0xFFCD7F32); // Bronze
  static const Color finalGold = Color(0xFFFFD700); // Gold
  static const Color premiumGold = Color(0xFFFFD700); // Premium Gold
  static const Color semiSilver = Color(0xFFC0C0C0); // Silver

  // ============================================
  // BUTTON GRADIENT COLORS - Homepage Buttons
  // ============================================
  // Mixer Tournament - Teal gradient
  static const Color mixerGradientStart = primaryTeal;
  static const Color mixerGradientEnd = Color(0xFF00BFA5);

  // Team Tournament - Blue gradient
  static const Color teamGradientStart = Color(0xFF1565C0);
  static const Color teamGradientEnd = Color(0xFF1976D2);

  // Join Tournament - Purple gradient
  static const Color joinGradientStart = Color(0xFF7B1FA2);
  static const Color joinGradientEnd = Color(0xFF9C27B0);

  // History/Continue - Orange gradient
  static const Color historyGradientStart = Color(0xFFFF6F00);
  static const Color historyGradientEnd = Color(0xFFFF8F00);

  // Resume Tournament - Green gradient
  static const Color resumeGradientStart = Color(0xFF059669); // Emerald-600
  static const Color resumeGradientEnd = Color(0xFF10B981); // Emerald-500

  // ============================================
  // LIGHT MODE COLOR PALETTE
  // ============================================
  static const Color backgroundLight = Color(0xFFF8FAFC); // Very light gray
  static const Color surfaceLight = Color(0xFFFFFFFF); // White
  static const Color cardLight = Color(0xFFF1F5F9); // Light gray
  static const Color borderLight = Color(0xFFE2E8F0); // Light border
  static const Color textPrimaryLight = Color(0xFF0F172A); // Dark text
  static const Color textSecondaryLight = Color(0xFF64748B); // Gray text

  // ============================================
  // THEME-AWARE COLOR GETTERS
  // ============================================

  /// Get current color palette
  static ColorPalette get palette => AppColors.current;

  /// Get the appropriate background color based on brightness
  static Color getBackground(BuildContext context) {
    return AppColors.current.background(context);
  }

  /// Get the appropriate surface color based on brightness
  static Color getSurface(BuildContext context) {
    return AppColors.current.surface(context);
  }

  /// Get the appropriate card color based on brightness
  static Color getCard(BuildContext context) {
    return AppColors.current.card(context);
  }

  /// Get the appropriate border color based on brightness
  static Color getBorder(BuildContext context) {
    return AppColors.current.border(context);
  }

  /// Get the appropriate primary text color based on brightness
  static Color getTextPrimary(BuildContext context) {
    return AppColors.current.textPrimary(context);
  }

  /// Get the appropriate secondary text color based on brightness
  static Color getTextSecondary(BuildContext context) {
    return AppColors.current.textSecondary(context);
  }

  /// Check if currently in dark mode
  static bool isDark(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark;
  }

  /// Get primary color from current palette
  static Color getPrimary(BuildContext context) {
    return AppColors.current.primary;
  }

  // ============================================
  /// Creates a color with the specified opacity (0.0 to 1.0)
  /// Use this instead of deprecated withOpacity()
  static Color withOpacity(Color color, double opacity) {
    return Color.fromRGBO(
      color.r.toInt(),
      color.g.toInt(),
      color.b.toInt(),
      opacity,
    );
  }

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

  // Theme-aware secondary button
  static ButtonStyle secondaryButtonThemed(
    BuildContext context, {
    double? fontSize,
  }) {
    return ElevatedButton.styleFrom(
      backgroundColor: getCard(context),
      foregroundColor: getTextPrimary(context),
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

  // Input Decoration - Theme-aware version
  static InputDecoration inputDecorationThemed(
    BuildContext context, {
    String? label,
    String? hint,
    String? errorText,
  }) {
    final isDarkMode = isDark(context);
    return InputDecoration(
      labelText: label,
      hintText: hint,
      errorText: errorText,
      filled: true,
      fillColor: isDarkMode ? surfaceDark : cardLight,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadiusSmall),
        borderSide: BorderSide(
          color: getBorder(context),
          width: borderWidthThin,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadiusSmall),
        borderSide: BorderSide(
          color: getBorder(context),
          width: borderWidthThin,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadiusSmall),
        borderSide: const BorderSide(
          color: primaryTeal,
          width: borderWidthMedium,
        ),
      ),
      labelStyle: TextStyle(
        color: getTextSecondary(context),
        fontSize: fontSizeMedium,
      ),
      hintStyle: TextStyle(
        color: getTextSecondary(context),
        fontSize: fontSizeMedium,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  // Input Decoration - Legacy (for backward compatibility)
  static InputDecoration inputDecoration({
    String? label,
    String? hint,
    String? errorText,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      errorText: errorText,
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
        borderSide: const BorderSide(
          color: primaryTeal,
          width: borderWidthMedium,
        ),
      ),
      labelStyle: const TextStyle(
        color: textSecondary,
        fontSize: fontSizeMedium,
      ),
      hintStyle: const TextStyle(
        color: textSecondary,
        fontSize: fontSizeMedium,
      ),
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
      elevatedButtonTheme: ElevatedButtonThemeData(style: primaryButton()),
    );
  }

  /// Light theme for the app
  static ThemeData lightTheme() {
    return ThemeData.light().copyWith(
      scaffoldBackgroundColor: backgroundLight,
      primaryColor: primaryTeal,
      colorScheme: const ColorScheme.light(
        primary: primaryTeal,
        secondary: primaryTeal,
        surface: surfaceLight,
        error: errorRed,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: textPrimaryLight,
      ),
      cardTheme: CardTheme(
        color: cardLight,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadiusLarge),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: surfaceLight,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: textPrimaryLight),
        titleTextStyle: TextStyle(
          fontSize: fontSizeLarge,
          fontWeight: FontWeight.bold,
          color: textPrimaryLight,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(style: primaryButton()),
      iconTheme: const IconThemeData(color: textPrimaryLight),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: textPrimaryLight),
        bodyMedium: TextStyle(color: textPrimaryLight),
        bodySmall: TextStyle(color: textSecondaryLight),
      ),
      dividerTheme: const DividerThemeData(color: borderLight),
    );
  }

  // ============================================
  // STATUS HELPER METHODS
  // ============================================

  /// Get color for a MatchStatus enum value
  static Color getMatchStatusColor(MatchStatus status) {
    switch (status) {
      case MatchStatus.tbd:
        return statusTbd;
      case MatchStatus.scheduled:
        return statusScheduled;
      case MatchStatus.playingNow:
      case MatchStatus.inProgress:
        return statusPlayingNow;
      case MatchStatus.finished:
      case MatchStatus.completed:
        return statusFinished;
      case MatchStatus.cancelled:
        return statusCancelled;
      case MatchStatus.walkover:
        return warningAmber; // Walkover matches shown in amber
      case MatchStatus.pending:
        return statusPending;
    }
  }

  /// Get color for a RoundStatus enum value
  static Color getRoundStatusColor(RoundStatus status) {
    switch (status) {
      case RoundStatus.tbd:
        return statusTbd;
      case RoundStatus.scheduled:
        return statusScheduled;
      case RoundStatus.playingNow:
        return statusPlayingNow;
      case RoundStatus.finished:
        return statusFinished;
    }
  }

  /// Get color for a status string (for backward compatibility)
  static Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'tbd':
        return statusTbd;
      case 'scheduled':
        return statusScheduled;
      case 'playingnow':
      case 'playing now':
      case 'inprogress':
      case 'in progress':
        return statusPlayingNow;
      case 'finished':
      case 'completed':
        return statusFinished;
      case 'cancelled':
        return statusCancelled;
      case 'pending':
        return statusPending;
      default:
        return statusTbd;
    }
  }

  /// Get icon for a MatchStatus enum value
  static IconData getMatchStatusIcon(MatchStatus status) {
    switch (status) {
      case MatchStatus.tbd:
      case MatchStatus.pending:
        return Icons.help_outline;
      case MatchStatus.scheduled:
        return Icons.schedule;
      case MatchStatus.playingNow:
      case MatchStatus.inProgress:
        return Icons.play_circle_outline;
      case MatchStatus.finished:
      case MatchStatus.completed:
        return Icons.check_circle_outline;
      case MatchStatus.cancelled:
        return Icons.cancel_outlined;
      case MatchStatus.walkover:
        return Icons.block; // Walkover icon
    }
  }

  /// Get icon for a RoundStatus enum value
  static IconData getRoundStatusIcon(RoundStatus status) {
    switch (status) {
      case RoundStatus.tbd:
        return Icons.help_outline;
      case RoundStatus.scheduled:
        return Icons.schedule;
      case RoundStatus.playingNow:
        return Icons.play_circle_outline;
      case RoundStatus.finished:
        return Icons.check_circle_outline;
    }
  }

  // ============================================
  // COMPONENT DECORATIONS
  // ============================================

  /// Status badge decoration with consistent styling
  static BoxDecoration statusBadgeDecoration(Color color) {
    return BoxDecoration(
      color: Color.fromRGBO(
        color.r.toInt(),
        color.g.toInt(),
        color.b.toInt(),
        0.2,
      ),
      borderRadius: BorderRadius.circular(borderRadiusMedium),
      border: Border.all(color: color, width: 1.5),
    );
  }

  /// Glassmorphism decoration for team backgrounds
  static BoxDecoration glassDecoration(
    BuildContext context, {
    Color? color,
    bool isWinner = false,
  }) {
    final baseColor = color ?? getSurface(context);
    return BoxDecoration(
      color: baseColor.withOpacity(
        0.35,
      ), // Increased opacity for better contrast
      borderRadius: BorderRadius.circular(borderRadiusMedium),
      border: Border.all(
        color: isWinner ? successGreen : baseColor.withOpacity(0.4),
        width: isWinner ? 2.0 : 1.0,
      ),
    );
  }

  /// Premium Gradient for Active Match Border
  static LinearGradient activeBorderGradient = const LinearGradient(
    colors: [primaryTeal, Color(0xFF22D3EE)], // Teal to Cyan
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Premium Gradient for Win Buttons
  static LinearGradient winGradient(Color baseColor) {
    return LinearGradient(
      colors: [baseColor, baseColor.withOpacity(0.8)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
  }

  /// Glow Shadow for Active Match
  static List<BoxShadow> activeGlow = [
    BoxShadow(
      color: primaryTeal.withOpacity(0.4),
      blurRadius: 15,
      spreadRadius: 2,
    ),
    BoxShadow(
      color: primaryTeal.withOpacity(0.2),
      blurRadius: 25,
      spreadRadius: 5,
    ),
  ];

  /// Match card decoration with optional winner highlight
  static BoxDecoration matchCardDecoration({bool isWinner = false}) {
    return BoxDecoration(
      color: surfaceDark,
      borderRadius: BorderRadius.circular(borderRadiusMedium),
      border: Border.all(
        color: isWinner ? primaryTeal : borderGray,
        width: isWinner ? borderWidthMedium : borderWidthThin,
      ),
    );
  }

  /// Third place match card decoration with bronze styling
  static BoxDecoration thirdPlaceCardDecoration() {
    return BoxDecoration(
      color: surfaceDark,
      borderRadius: BorderRadius.circular(borderRadiusMedium),
      border: Border.all(color: thirdPlaceBronze, width: borderWidthMedium),
    );
  }

  /// Final match card decoration with gold styling
  static BoxDecoration finalMatchCardDecoration() {
    return BoxDecoration(
      color: surfaceDark,
      borderRadius: BorderRadius.circular(borderRadiusMedium),
      border: Border.all(color: finalGold, width: borderWidthMedium),
    );
  }

  // ============================================
  // TEXT STYLES - Extended for Matches
  // ============================================

  /// Team name in match card
  static const TextStyle matchTeamName = TextStyle(
    fontSize: fontSizeBody,
    fontWeight: FontWeight.bold,
    color: textPrimary,
  );

  /// Match score display
  static const TextStyle matchScore = TextStyle(
    fontSize: 20.0,
    fontWeight: FontWeight.bold,
    color: textPrimary,
  );

  /// Status badge text
  static const TextStyle statusBadgeText = TextStyle(
    fontSize: fontSizeSmall,
    fontWeight: FontWeight.bold,
  );

  /// Card title (stage name, round name)
  static const TextStyle cardTitle = TextStyle(
    fontSize: fontSizeLarge,
    fontWeight: FontWeight.bold,
    color: textPrimary,
  );

  /// Card subtitle (progress, date)
  static const TextStyle cardSubtitle = TextStyle(
    fontSize: fontSizeMedium,
    color: textSecondary,
  );

  // ============================================
  // SPACING - Extended for Components
  // ============================================
  static const double cardPadding = spacingMedium;
  static const double cardMarginVertical = spacingSmall;
  static const double cardMarginHorizontal = spacingMedium;
  static const double dialogPadding = spacingLarge;
  static const double listItemSpacing = spacingSmall;

  // ============================================
  // STATUS BADGE WIDGET HELPER
  // ============================================

  /// Build a status badge widget with consistent styling
  static Widget buildStatusBadge({
    required String text,
    required Color color,
    EdgeInsets? padding,
  }) {
    return Container(
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: statusBadgeDecoration(color),
      child: Text(text, style: statusBadgeText.copyWith(color: color)),
    );
  }

  /// Build a match status badge from MatchStatus enum
  static Widget buildMatchStatusBadge(MatchStatus status) {
    return buildStatusBadge(
      text: status.displayName,
      color: getMatchStatusColor(status),
    );
  }

  /// Build a round status badge from RoundStatus enum
  static Widget buildRoundStatusBadge(RoundStatus status) {
    final displayName = status.toString().split('.').last;
    final capitalizedName =
        displayName[0].toUpperCase() + displayName.substring(1);

    // Handle special cases
    String text;
    switch (status) {
      case RoundStatus.tbd:
        text = 'TBD';
        break;
      case RoundStatus.playingNow:
        text = 'Playing Now';
        break;
      default:
        text = capitalizedName;
    }

    return buildStatusBadge(text: text, color: getRoundStatusColor(status));
  }

  // ============================================
  // SNACKBAR / TOAST NOTIFICATIONS
  // ============================================

  /// Show a premium styled snackbar
  static void showCustomSnackBar({
    required BuildContext context,
    required String message,
    required Color color,
    IconData? icon,
    Duration duration = const Duration(seconds: 4),
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, color: Colors.white, size: 24),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: fontSizeMedium,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: color.withOpacity(0.95),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadiusMedium),
        ),
        margin: const EdgeInsets.all(spacingMedium),
        padding: const EdgeInsets.symmetric(
          horizontal: spacingMedium,
          vertical: spacingSmall + 4,
        ),
        elevation: 8,
        duration: duration,
      ),
    );
  }

  /// Show success snackbar
  static void showSuccess(BuildContext context, String message) {
    showCustomSnackBar(
      context: context,
      message: message,
      color: successGreen,
      icon: Icons.check_circle_outline,
    );
  }

  /// Show error snackbar
  static void showError(BuildContext context, String message) {
    showCustomSnackBar(
      context: context,
      message: message,
      color: errorRed,
      icon: Icons.error_outline,
    );
  }

  /// Show info snackbar
  static void showInfo(BuildContext context, String message) {
    showCustomSnackBar(
      context: context,
      message: message,
      color: infoBlue,
      icon: Icons.info_outline,
    );
  }
}
