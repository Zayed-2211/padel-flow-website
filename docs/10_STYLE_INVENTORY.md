# Hardcoded vs Softcoded Style Inventory

This document provides a comprehensive inventory of all styling issues across the application, categorized by type and priority.

---

## Summary Statistics

| Category | Softcoded | Hardcoded | % Compliant |
|----------|-----------|-----------|-------------|
| Background Colors | ~30% | ~70% | 30% |
| Text Colors | ~40% | ~60% | 40% |
| Border Colors | ~50% | ~50% | 50% |
| Spacing | ~80% | ~20% | 80% |
| Border Radius | ~60% | ~40% | 60% |
| Font Sizes | ~20% | ~80% | 20% |
| Button Styles | ~70% | ~30% | 70% |
| Input Decorations | ~40% | ~60% | 40% |

---

## Priority 1: Critical (Breaks Light Mode)

### Background Colors
These use dark-only colors and will look wrong in light mode.

| File | Issue | Current | Fix |
|------|-------|---------|-----|
| `stage_detail_screen.dart:72` | Background | `AppTheme.backgroundDark` | `getBackground(context)` |
| `team_detail_screen.dart:27` | Background | `AppTheme.backgroundDark` | `getBackground(context)` |
| `team_tournament_setup_screen.dart:157` | Background | `AppTheme.backgroundDark` | `getBackground(context)` |
| `match_edit_dialog.dart:43` | Dialog background | `AppTheme.backgroundDark` | `getBackground(context)` |
| `match_results_dialog.dart:60` | Dialog background | `AppTheme.cardDark` | `getCard(context)` |
| `group_card_widget.dart:49` | Card color | `AppTheme.cardDark` | `getCard(context)` |

### Text Colors
Direct color references that won't adapt to theme.

| File | Issue | Current | Fix |
|------|-------|---------|-----|
| Multiple screens | Title text | `AppTheme.textPrimary` | `getTextPrimary(context)` |
| Multiple screens | Secondary text | `AppTheme.textSecondary` | `getTextSecondary(context)` |
| Multiple screens | Light text | `AppTheme.textLight` | `getTextPrimary(context)` |
| `home_screen.dart` | AppBar icons | `Colors.white` | `getTextPrimary(context)` |

### Dropdown Colors
Dropdowns hardcoded to dark theme.

| File | Issue | Current | Fix |
|------|-------|---------|-----|
| `match_edit_dialog.dart:79` | Dropdown color | `AppTheme.cardDark` | `getCard(context)` |
| `team_tournament_setup_screen.dart` | Multiple dropdowns | `AppTheme.textLight` | `getTextPrimary(context)` |

---

## Priority 2: High (Inconsistent Styling)

### Border Colors
Mix of themed and non-themed border usage.

| File | Issue | Current | Fix |
|------|-------|---------|-----|
| `match_edit_dialog.dart:85,142,185` | Border | `AppTheme.borderGray` | `getBorder(context)` |
| `round_detail_screen.dart:124` | Border | `AppTheme.borderGray` | `getBorder(context)` |
| `stage_detail_screen.dart:166` | Progress background | `AppTheme.borderGray` | `getBorder(context)` |

### Input Decorations
Non-themed input decorations.

| File | Issue | Current | Fix |
|------|-------|---------|-----|
| `join_mixer_screen.dart:165` | Input decoration | `AppTheme.inputDecoration()` | `inputDecorationThemed(context)` |
| `join_tournament_screen.dart:73,88` | Input decoration | `AppTheme.inputDecoration()` | `inputDecorationThemed(context)` |
| `mixer_setup_screen.dart:1317-1323` | Password field | Default InputDecoration | `inputDecorationThemed(context)` |
| `team_tournament_setup_screen.dart` | Multiple fields | Inline styling | `inputDecorationThemed(context)` |

### SnackBar Styling
Manual SnackBars instead of AppTheme helpers.

| File | Issue | Fix |
|------|-------|-----|
| `mixer_setup_screen.dart:115-118` | Error SnackBar | Use `AppTheme.showError()` |
| `mixer_setup_screen.dart:317-351` | Success SnackBar | Use `AppTheme.showSuccess()` |
| `mixer_settings_screen.dart:113-123` | Success SnackBar | Use `AppTheme.showSuccess()` |
| `settings_screen.dart` | Manual SnackBar | Use `AppTheme.showSuccess()` |
| `live_team_tournament_screen.dart:74-89` | Error SnackBar | Use `AppTheme.showError()` |

---

## Priority 3: Medium (Style Consistency)

### Font Sizes
Inline font sizes instead of AppTheme constants.

| Pattern | Occurrences | Fix |
|---------|-------------|-----|
| `fontSize: 10` | ~15 | Use `AppTheme.fontSizeXSmall` |
| `fontSize: 11` | ~20 | Use `AppTheme.fontSizeSmall` |
| `fontSize: 12` | ~50 | Use `AppTheme.fontSizeCaption` |
| `fontSize: 13` | ~40 | Use `AppTheme.fontSizeBody` |
| `fontSize: 14` | ~60 | Use `AppTheme.fontSizeMedium` |
| `fontSize: 16` | ~30 | Use `AppTheme.fontSizeSubtitle` |
| `fontSize: 18` | ~25 | Use `AppTheme.fontSizeTitle` |
| `fontSize: 20` | ~10 | Use `AppTheme.fontSizeHeadline` |
| `fontSize: 24` | ~8 | Use `AppTheme.fontSizeHero` |

### Border Radius
Mix of hardcoded values and constants.

| Pattern | Occurrences | Fix |
|---------|-------------|-----|
| `BorderRadius.circular(6)` | ~10 | Use `AppTheme.borderRadiusXSmall` |
| `BorderRadius.circular(8)` | ~40 | Use `AppTheme.borderRadiusSmall` |
| `BorderRadius.circular(12)` | ~30 | Use `AppTheme.borderRadiusMedium` |
| `BorderRadius.circular(16)` | ~15 | Use `AppTheme.borderRadiusLarge` |
| `BorderRadius.circular(20)` | ~5 | Use `AppTheme.borderRadiusXLarge` |

### Padding/Spacing
Inline padding values.

| Pattern | Occurrences | Fix |
|---------|-------------|-----|
| `EdgeInsets.all(12)` | ~20 | Use `AppTheme.spacingMedium` |
| `EdgeInsets.all(16)` | ~40 | Use `AppTheme.spacingMedium` |
| `EdgeInsets.all(20)` | ~15 | Use `AppTheme.spacingLarge` |
| `EdgeInsets.all(24)` | ~10 | Use `AppTheme.spacingLarge` |

---

## Priority 4: Low (Minor Improvements)

### Opacity Usage
Mix of `.withOpacity()` and `AppTheme.withOpacity()`.

| Pattern | Fix |
|---------|-----|
| `color.withOpacity(0.1)` | `AppTheme.withOpacity(color, 0.1)` |
| `color.withOpacity(0.15)` | `AppTheme.withOpacity(color, 0.15)` |
| `color.withOpacity(0.3)` | `AppTheme.withOpacity(color, 0.3)` |

### Shadow Colors
Hardcoded shadow colors.

| File | Issue | Fix |
|------|-------|-----|
| `group_card_widget.dart:22` | Text shadow | Add `AppTheme.getTextShadow(context)` |
| `group_card_widget.dart:51` | Card shadow | Add `AppTheme.getCardShadow(context)` |

### Magic Color Values
Undocumented color values.

| File | Value | Fix |
|------|-------|-----|
| `group_card_widget.dart:149` | `Color(0xFF1A2F3A)` | Add to AppTheme as `teamRowBackground` |
| `home_screen.dart` | `Color(0xFF0F172A)` | Already in AppTheme, use constant |

---

## Files by Compliance Level

### ✅ Good (>70% Compliant)
- `gradient_dialog.dart` - Uses theme-aware colors
- `round_card_widget.dart` - Uses AppTheme helpers

### ⚠️ Moderate (40-70% Compliant)
- `group_detail_screen.dart`
- `round_detail_screen.dart`
- `mixer_settings_screen.dart`
- `join_tournament_screen.dart`

### ❌ Needs Work (<40% Compliant)
- `team_tournament_setup_screen.dart` - Many inline styles
- `match_edit_dialog.dart` - Dark-only colors
- `match_results_dialog.dart` - Dark-only colors
- `team_detail_screen.dart` - Dark-only background
- `stage_detail_screen.dart` - Dark-only background
- `group_card_widget.dart` - Dark-only colors

---

## Required AppTheme Additions

### New Constants Needed

```dart
// Font sizes (add if not present)
static const double fontSizeXSmall = 10;
static const double fontSizeSmall = 11;
static const double fontSizeCaption = 12;
static const double fontSizeBody = 13;
static const double fontSizeMedium = 14;
static const double fontSizeSubtitle = 16;
static const double fontSizeTitle = 18;
static const double fontSizeHeadline = 20;
static const double fontSizeHero = 24;

// Border radius (add if not present)
static const double borderRadiusXSmall = 6;
static const double borderRadiusXLarge = 20;

// Additional colors
static const Color teamRowBackground = Color(0xFF1A2F3A);
static const Color teamRowBackgroundLight = Color(0xFFF5F5F5);
```

### New Theme-Aware Getters Needed

```dart
// Team row background
static Color getTeamRowBackground(BuildContext context) =>
    isDark(context) ? teamRowBackground : teamRowBackgroundLight;

// Text shadow
static List<Shadow> getTextShadow(BuildContext context) => isDark(context)
    ? [Shadow(color: Colors.black54, blurRadius: 3, offset: Offset(0, 1))]
    : [];

// Card shadow
static List<BoxShadow> getCardShadow(BuildContext context) => [
    BoxShadow(
      color: isDark(context) ? Colors.black54 : Colors.black12,
      blurRadius: 4,
      offset: Offset(0, 2),
    ),
  ];
```

### New Text Style Getters Needed

```dart
static TextStyle getBodyText(BuildContext context) => TextStyle(
  fontSize: fontSizeBody,
  color: getTextPrimary(context),
);

static TextStyle getTitleText(BuildContext context) => TextStyle(
  fontSize: fontSizeTitle,
  fontWeight: FontWeight.bold,
  color: getTextPrimary(context),
);

static TextStyle getCaptionText(BuildContext context) => TextStyle(
  fontSize: fontSizeCaption,
  color: getTextSecondary(context),
);
```

---

## Refactoring Checklist

### Phase 1: Critical Fixes (Light Mode Support)
- [ ] Replace all `AppTheme.backgroundDark` with `getBackground(context)`
- [ ] Replace all `AppTheme.cardDark` with `getCard(context)`
- [ ] Replace all `AppTheme.surfaceDark` with `getSurface(context)`
- [ ] Replace all `AppTheme.textPrimary` with `getTextPrimary(context)`
- [ ] Replace all `AppTheme.textSecondary` with `getTextSecondary(context)`
- [ ] Replace all `AppTheme.textLight` with `getTextPrimary(context)`

### Phase 2: Input & Dialog Consistency
- [ ] Replace all `AppTheme.inputDecoration()` with `inputDecorationThemed(context)`
- [ ] Replace all manual SnackBars with AppTheme helpers
- [ ] Replace all `AppTheme.borderGray` with `getBorder(context)`

### Phase 3: Style Constants
- [ ] Add missing font size constants to AppTheme
- [ ] Add missing border radius constants to AppTheme
- [ ] Replace all inline font sizes with constants
- [ ] Replace all inline border radius with constants

### Phase 4: Polish
- [ ] Add theme-aware text style getters
- [ ] Add theme-aware shadow getters
- [ ] Standardize opacity usage
- [ ] Remove magic color values

---

## Estimated Effort

| Phase | Files Affected | Estimated Changes | Time |
|-------|----------------|-------------------|------|
| Phase 1 | ~25 | ~150 | 4-6 hours |
| Phase 2 | ~15 | ~50 | 2-3 hours |
| Phase 3 | ~30 | ~200 | 4-6 hours |
| Phase 4 | ~20 | ~100 | 2-4 hours |
| **Total** | **~30** | **~500** | **12-19 hours** |

---

*Document created: January 9, 2026*
