import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Padel Manager Typography System
///
/// Consistent font sizes, weights, and text styles across the app.

// ============================================
// FONT SIZES
// ============================================

class AppFontSize {
  static const double xs = 10.0;
  static const double sm = 12.0;
  static const double md = 14.0;
  static const double base = 16.0;
  static const double lg = 18.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double xxxl = 32.0;
  static const double hero = 40.0;
}

// ============================================
// FONT WEIGHTS
// ============================================

class AppFontWeight {
  static const FontWeight regular = FontWeight.w400;
  static const FontWeight medium = FontWeight.w500;
  static const FontWeight semiBold = FontWeight.w600;
  static const FontWeight bold = FontWeight.w700;
}

// ============================================
// LINE HEIGHTS
// ============================================

class AppLineHeight {
  static const double tight = 1.2;
  static const double normal = 1.5;
  static const double relaxed = 1.75;
}

// ============================================
// TEXT STYLES
// ============================================

class AppTextStyle {
  // Get current palette for colors
  static ColorPalette get _palette => AppColors.current;

  // ---- HEADINGS ----

  static TextStyle hero(BuildContext context) => TextStyle(
    fontSize: AppFontSize.hero,
    fontWeight: AppFontWeight.bold,
    color: _palette.textPrimary(context),
    height: AppLineHeight.tight,
  );

  static TextStyle h1(BuildContext context) => TextStyle(
    fontSize: AppFontSize.xxxl,
    fontWeight: AppFontWeight.bold,
    color: _palette.textPrimary(context),
    height: AppLineHeight.tight,
  );

  static TextStyle h2(BuildContext context) => TextStyle(
    fontSize: AppFontSize.xxl,
    fontWeight: AppFontWeight.bold,
    color: _palette.textPrimary(context),
    height: AppLineHeight.tight,
  );

  static TextStyle h3(BuildContext context) => TextStyle(
    fontSize: AppFontSize.xl,
    fontWeight: AppFontWeight.semiBold,
    color: _palette.textPrimary(context),
    height: AppLineHeight.normal,
  );

  static TextStyle h4(BuildContext context) => TextStyle(
    fontSize: AppFontSize.lg,
    fontWeight: AppFontWeight.semiBold,
    color: _palette.textPrimary(context),
    height: AppLineHeight.normal,
  );

  // ---- BODY TEXT ----

  static TextStyle bodyLarge(BuildContext context) => TextStyle(
    fontSize: AppFontSize.base,
    fontWeight: AppFontWeight.regular,
    color: _palette.textPrimary(context),
    height: AppLineHeight.normal,
  );

  static TextStyle body(BuildContext context) => TextStyle(
    fontSize: AppFontSize.md,
    fontWeight: AppFontWeight.regular,
    color: _palette.textPrimary(context),
    height: AppLineHeight.normal,
  );

  static TextStyle bodySmall(BuildContext context) => TextStyle(
    fontSize: AppFontSize.sm,
    fontWeight: AppFontWeight.regular,
    color: _palette.textPrimary(context),
    height: AppLineHeight.normal,
  );

  // ---- SECONDARY TEXT ----

  static TextStyle secondary(BuildContext context) => TextStyle(
    fontSize: AppFontSize.md,
    fontWeight: AppFontWeight.regular,
    color: _palette.textSecondary(context),
    height: AppLineHeight.normal,
  );

  static TextStyle secondarySmall(BuildContext context) => TextStyle(
    fontSize: AppFontSize.sm,
    fontWeight: AppFontWeight.regular,
    color: _palette.textSecondary(context),
    height: AppLineHeight.normal,
  );

  static TextStyle caption(BuildContext context) => TextStyle(
    fontSize: AppFontSize.xs,
    fontWeight: AppFontWeight.regular,
    color: _palette.textSecondary(context),
    height: AppLineHeight.normal,
  );

  // ---- LABELS ----

  static TextStyle label(BuildContext context) => TextStyle(
    fontSize: AppFontSize.sm,
    fontWeight: AppFontWeight.medium,
    color: _palette.textSecondary(context),
    height: AppLineHeight.normal,
  );

  static TextStyle labelBold(BuildContext context) => TextStyle(
    fontSize: AppFontSize.sm,
    fontWeight: AppFontWeight.semiBold,
    color: _palette.textPrimary(context),
    height: AppLineHeight.normal,
  );

  // ---- BUTTONS ----

  static TextStyle button(BuildContext context) => TextStyle(
    fontSize: AppFontSize.md,
    fontWeight: AppFontWeight.semiBold,
    color: _palette.textPrimary(context),
    height: AppLineHeight.tight,
  );

  static TextStyle buttonSmall(BuildContext context) => TextStyle(
    fontSize: AppFontSize.sm,
    fontWeight: AppFontWeight.semiBold,
    color: _palette.textPrimary(context),
    height: AppLineHeight.tight,
  );

  // ---- SPECIAL ----

  static TextStyle score(BuildContext context) => TextStyle(
    fontSize: AppFontSize.xl,
    fontWeight: AppFontWeight.bold,
    color: _palette.textPrimary(context),
    height: AppLineHeight.tight,
  );

  static TextStyle scoreLarge(BuildContext context) => TextStyle(
    fontSize: AppFontSize.xxl,
    fontWeight: AppFontWeight.bold,
    color: _palette.textPrimary(context),
    height: AppLineHeight.tight,
  );

  static TextStyle teamName(BuildContext context) => TextStyle(
    fontSize: AppFontSize.base,
    fontWeight: AppFontWeight.semiBold,
    color: _palette.textPrimary(context),
    height: AppLineHeight.normal,
  );

  static TextStyle statusBadge(Color color) => TextStyle(
    fontSize: AppFontSize.xs,
    fontWeight: AppFontWeight.bold,
    color: color,
    height: AppLineHeight.tight,
  );

  // ---- COLORED VARIANTS ----

  static TextStyle primary(BuildContext context) => TextStyle(
    fontSize: AppFontSize.md,
    fontWeight: AppFontWeight.medium,
    color: _palette.primary,
    height: AppLineHeight.normal,
  );

  static TextStyle success(BuildContext context) => TextStyle(
    fontSize: AppFontSize.md,
    fontWeight: AppFontWeight.medium,
    color: _palette.success,
    height: AppLineHeight.normal,
  );

  static TextStyle error(BuildContext context) => TextStyle(
    fontSize: AppFontSize.md,
    fontWeight: AppFontWeight.medium,
    color: _palette.error,
    height: AppLineHeight.normal,
  );

  static TextStyle warning(BuildContext context) => TextStyle(
    fontSize: AppFontSize.md,
    fontWeight: AppFontWeight.medium,
    color: _palette.warning,
    height: AppLineHeight.normal,
  );
}
