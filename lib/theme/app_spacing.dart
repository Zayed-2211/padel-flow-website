import 'package:flutter/material.dart';

/// Padel Manager Spacing & Sizing System
///
/// Consistent spacing, padding, margins, and component sizes.

// ============================================
// SPACING SCALE
// ============================================

class AppSpacing {
  static const double xxs = 2.0;
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double base = 16.0;
  static const double lg = 20.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;
  static const double xxxl = 48.0;

  // Common padding presets
  static const EdgeInsets paddingXs = EdgeInsets.all(xs);
  static const EdgeInsets paddingSm = EdgeInsets.all(sm);
  static const EdgeInsets paddingMd = EdgeInsets.all(md);
  static const EdgeInsets paddingBase = EdgeInsets.all(base);
  static const EdgeInsets paddingLg = EdgeInsets.all(lg);
  static const EdgeInsets paddingXl = EdgeInsets.all(xl);

  // Horizontal padding
  static const EdgeInsets paddingHorizontalSm = EdgeInsets.symmetric(
    horizontal: sm,
  );
  static const EdgeInsets paddingHorizontalBase = EdgeInsets.symmetric(
    horizontal: base,
  );
  static const EdgeInsets paddingHorizontalLg = EdgeInsets.symmetric(
    horizontal: lg,
  );

  // Vertical padding
  static const EdgeInsets paddingVerticalSm = EdgeInsets.symmetric(
    vertical: sm,
  );
  static const EdgeInsets paddingVerticalBase = EdgeInsets.symmetric(
    vertical: base,
  );
  static const EdgeInsets paddingVerticalLg = EdgeInsets.symmetric(
    vertical: lg,
  );

  // Screen padding (for main content areas)
  static const EdgeInsets screenPadding = EdgeInsets.all(base);
  static const EdgeInsets screenPaddingHorizontal = EdgeInsets.symmetric(
    horizontal: base,
  );

  // Card padding
  static const EdgeInsets cardPadding = EdgeInsets.all(base);
  static const EdgeInsets cardPaddingCompact = EdgeInsets.all(md);

  // Dialog padding
  static const EdgeInsets dialogPadding = EdgeInsets.all(xl);
  static const EdgeInsets dialogPaddingCompact = EdgeInsets.all(lg);

  // List item padding
  static const EdgeInsets listItemPadding = EdgeInsets.symmetric(
    horizontal: base,
    vertical: md,
  );
  static const EdgeInsets listItemPaddingCompact = EdgeInsets.symmetric(
    horizontal: md,
    vertical: sm,
  );

  // Button padding
  static const EdgeInsets buttonPadding = EdgeInsets.symmetric(
    horizontal: xl,
    vertical: base,
  );
  static const EdgeInsets buttonPaddingCompact = EdgeInsets.symmetric(
    horizontal: base,
    vertical: sm,
  );

  // Input field padding
  static const EdgeInsets inputPadding = EdgeInsets.symmetric(
    horizontal: base,
    vertical: md,
  );
}

// ============================================
// BORDER RADIUS
// ============================================

class AppRadius {
  static const double xs = 4.0;
  static const double sm = 6.0;
  static const double md = 8.0;
  static const double base = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double full = 999.0; // For pills/circles

  // BorderRadius presets
  static BorderRadius get radiusXs => BorderRadius.circular(xs);
  static BorderRadius get radiusSm => BorderRadius.circular(sm);
  static BorderRadius get radiusMd => BorderRadius.circular(md);
  static BorderRadius get radiusBase => BorderRadius.circular(base);
  static BorderRadius get radiusLg => BorderRadius.circular(lg);
  static BorderRadius get radiusXl => BorderRadius.circular(xl);
  static BorderRadius get radiusXxl => BorderRadius.circular(xxl);
  static BorderRadius get radiusFull => BorderRadius.circular(full);

  // Top only
  static BorderRadius get radiusTopBase => const BorderRadius.only(
    topLeft: Radius.circular(base),
    topRight: Radius.circular(base),
  );

  // Bottom only
  static BorderRadius get radiusBottomBase => const BorderRadius.only(
    bottomLeft: Radius.circular(base),
    bottomRight: Radius.circular(base),
  );
}

// ============================================
// BORDER WIDTH
// ============================================

class AppBorderWidth {
  static const double thin = 1.0;
  static const double base = 1.5;
  static const double medium = 2.0;
  static const double thick = 3.0;
}

// ============================================
// ICON SIZES
// ============================================

class AppIconSize {
  static const double xs = 14.0;
  static const double sm = 18.0;
  static const double md = 20.0;
  static const double base = 24.0;
  static const double lg = 28.0;
  static const double xl = 32.0;
  static const double xxl = 40.0;
  static const double hero = 48.0;
}

// ============================================
// COMPONENT SIZES
// ============================================

class AppSize {
  // Button heights
  static const double buttonHeightSm = 36.0;
  static const double buttonHeight = 44.0;
  static const double buttonHeightLg = 52.0;

  // Input heights
  static const double inputHeight = 48.0;
  static const double inputHeightSm = 40.0;

  // Avatar sizes
  static const double avatarSm = 32.0;
  static const double avatar = 40.0;
  static const double avatarLg = 56.0;
  static const double avatarXl = 80.0;

  // Card min heights
  static const double cardMinHeight = 80.0;
  static const double matchCardHeight = 100.0;

  // App bar
  static const double appBarHeight = 56.0;

  // Tab bar
  static const double tabBarHeight = 48.0;

  // Bottom nav
  static const double bottomNavHeight = 64.0;

  // Dialog widths
  static const double dialogWidthSm = 320.0;
  static const double dialogWidth = 400.0;
  static const double dialogWidthLg = 500.0;
  static const double dialogWidthXl = 600.0;
}

// ============================================
// SHADOWS
// ============================================

class AppShadow {
  static List<BoxShadow> sm(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return [
      BoxShadow(
        color: isDark ? Colors.black26 : Colors.black12,
        blurRadius: 4,
        offset: const Offset(0, 2),
      ),
    ];
  }

  static List<BoxShadow> md(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return [
      BoxShadow(
        color: isDark ? Colors.black38 : Colors.black.withOpacity(0.16),
        blurRadius: 8,
        offset: const Offset(0, 4),
      ),
    ];
  }

  static List<BoxShadow> lg(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return [
      BoxShadow(
        color: isDark ? Colors.black45 : Colors.black.withOpacity(0.20),
        blurRadius: 16,
        offset: const Offset(0, 8),
      ),
    ];
  }

  static List<BoxShadow> glow(Color color) => [
    BoxShadow(color: color.withOpacity(0.4), blurRadius: 12, spreadRadius: 2),
  ];
}

// ============================================
// ANIMATION DURATIONS
// ============================================

class AppDuration {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 400);
  static const Duration slower = Duration(milliseconds: 600);
}

// ============================================
// ANIMATION CURVES
// ============================================

class AppCurve {
  static const Curve ease = Curves.easeInOut;
  static const Curve easeIn = Curves.easeIn;
  static const Curve easeOut = Curves.easeOut;
  static const Curve bounce = Curves.bounceOut;
  static const Curve elastic = Curves.elasticOut;
}
