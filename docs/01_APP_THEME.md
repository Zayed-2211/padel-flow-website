# AppTheme Documentation

**File:** `lib/app_theme.dart`  
**Size:** 28KB (849 lines)  
**Purpose:** Centralized theme and style definitions for the entire app

---

## Overview

`AppTheme` is a static class that serves as the single source of truth for all design tokens, colors, typography, spacing, and reusable UI components. It supports both **dark** and **light** themes.

---

## Color Palette

### Base Colors (SOFTCODED ✅)
| Constant | Value | Usage |
|----------|-------|-------|
| `primaryTeal` | `#06B6D4` | Primary accent color |
| `primaryTealDark` | `#0891B2` | Darker teal variant |
| `backgroundDark` | `#0F172A` | Dark mode background |
| `surfaceDark` | `#1E293B` | Dark mode surface/cards |
| `cardDark` | `#334155` | Dark mode card background |
| `borderGray` | `#64748B` | Border color |
| `textPrimary` | `#FFFFFF` | Primary text (white) |
| `textSecondary` | `#CBD5E1` | Secondary text (gray) |
| `successGreen` | `#22C55E` | Success states |
| `errorRed` | `#F87171` | Error states |
| `warningAmber` | `#FBBF24` | Warning states |
| `infoBlue` | `#60A5FA` | Info states |

### Team Colors (SOFTCODED ✅)
| Constant | Value | Usage |
|----------|-------|-------|
| `team1Color` | `#00BCD4` | Team 1 accent |
| `team2Color` | `#26C6DA` | Team 2 accent |
| `team1Bg` | `#00ACC1` | Team 1 background |
| `team2Bg` | `#4DD0E1` | Team 2 background |

### Status Colors (SOFTCODED ✅)
| Constant | Value | Usage |
|----------|-------|-------|
| `statusTbd` | `#9E9E9E` | TBD status (grey) |
| `statusScheduled` | `#2196F3` | Scheduled (blue) |
| `statusPlayingNow` | `#FF9800` | Playing now (orange) |
| `statusFinished` | `#4CAF50` | Finished (green) |
| `statusCancelled` | `#F44336` | Cancelled (red) |
| `statusPending` | `#9E9E9E` | Pending (grey) |

### Match Result Colors (SOFTCODED ✅)
| Constant | Value | Usage |
|----------|-------|-------|
| `winnerColor` | `#4CAF50` | Winner highlight (green) |
| `loserColor` | `#F44336` | Loser highlight (red) |
| `drawColor` | `#FF9800` | Draw highlight (orange) |

### Special Match Colors (SOFTCODED ✅)
| Constant | Value | Usage |
|----------|-------|-------|
| `thirdPlaceBronze` | `#CD7F32` | Third place match |
| `finalGold` | `#FFD700` | Final match |
| `premiumGold` | `#FFD700` | Premium features |
| `semiSilver` | `#C0C0C0` | Semi-finals |

### Button Gradient Colors (SOFTCODED ✅)
| Gradient | Start | End | Usage |
|----------|-------|-----|-------|
| Mixer | `primaryTeal` | `#00BFA5` | Mixer tournament buttons |
| Team | `#1565C0` | `#1976D2` | Team tournament buttons |
| Join | `#7B1FA2` | `#9C27B0` | Join buttons |
| History | `#FF6F00` | `#FF8F00` | History buttons |
| Resume | `#059669` | `#10B981` | Resume buttons |

### Light Mode Colors (SOFTCODED ✅)
| Constant | Value | Usage |
|----------|-------|-------|
| `backgroundLight` | `#F8FAFC` | Light mode background |
| `surfaceLight` | `#FFFFFF` | Light mode surface |
| `cardLight` | `#F1F5F9` | Light mode cards |
| `borderLight` | `#E2E8F0` | Light mode borders |
| `textPrimaryLight` | `#0F172A` | Light mode primary text |
| `textSecondaryLight` | `#64748B` | Light mode secondary text |

---

## Typography (SOFTCODED ✅)

### Font Sizes
| Constant | Value | Usage |
|----------|-------|-------|
| `fontSizeSmall` | 12.0 | Small labels, badges |
| `fontSizeMedium` | 14.0 | Body text, inputs |
| `fontSizeBody` | 16.0 | Standard body text |
| `fontSizeLarge` | 18.0 | Subtitles, card titles |
| `fontSizeTitle` | 24.0 | Screen titles |
| `fontSizeHero` | 32.0 | Hero text, large numbers |

### Text Styles
| Style | Font Size | Color | Weight |
|-------|-----------|-------|--------|
| `heroText` | 32 | primaryTeal | bold |
| `titleText` | 24 | textPrimary | bold |
| `bodyText` | 16 | textPrimary | normal |
| `bodyTextSecondary` | 16 | textSecondary | normal |
| `smallText` | 12 | textSecondary | normal |
| `labelText` | 14 | textSecondary | w500 |
| `matchTeamName` | 16 | textPrimary | bold |
| `matchScore` | 20 | textPrimary | bold |
| `statusBadgeText` | 12 | (dynamic) | bold |
| `cardTitle` | 18 | textPrimary | bold |
| `cardSubtitle` | 14 | textSecondary | normal |

---

## Spacing (SOFTCODED ✅)

| Constant | Value | Usage |
|----------|-------|-------|
| `spacingTiny` | 2.0 | Minimal spacing |
| `spacingXSmall` | 4.0 | Extra small gaps |
| `spacingSmall` | 8.0 | Small gaps |
| `spacingMedium` | 16.0 | Standard gaps |
| `spacingLarge` | 24.0 | Large gaps |
| `spacingXLarge` | 32.0 | Extra large gaps |

### Component Spacing
| Constant | Value | Usage |
|----------|-------|-------|
| `cardPadding` | 16.0 | Card internal padding |
| `cardMarginVertical` | 8.0 | Card vertical margin |
| `cardMarginHorizontal` | 16.0 | Card horizontal margin |
| `dialogPadding` | 24.0 | Dialog padding |
| `listItemSpacing` | 8.0 | List item gaps |

---

## Border Radius (SOFTCODED ✅)

| Constant | Value | Usage |
|----------|-------|-------|
| `borderRadiusSmall` | 8.0 | Buttons, inputs |
| `borderRadiusMedium` | 12.0 | Cards, badges |
| `borderRadiusLarge` | 16.0 | Large cards |
| `borderRadiusXLarge` | 20.0 | Dialogs, sheets |

---

## Border Width (SOFTCODED ✅)

| Constant | Value | Usage |
|----------|-------|-------|
| `borderWidthThin` | 1.0 | Standard borders |
| `borderWidthMedium` | 2.0 | Focused inputs |
| `borderWidthThick` | 3.0 | Winner highlights |

---

## Icon Sizes (SOFTCODED ✅)

| Constant | Value | Usage |
|----------|-------|-------|
| `iconSizeSmall` | 20.0 | Small icons |
| `iconSizeMedium` | 24.0 | Standard icons |
| `iconSizeLarge` | 32.0 | Large icons |

---

## Component Sizes (SOFTCODED ✅)

| Constant | Value | Usage |
|----------|-------|-------|
| `buttonHeightStandard` | 52.0 | Standard button height |
| `buttonWidthNarrow` | 200.0 | Narrow button width |

---

## Theme-Aware Getters

These methods return the appropriate color based on current theme brightness:

| Method | Dark Mode | Light Mode |
|--------|-----------|------------|
| `getBackground(context)` | backgroundDark | backgroundLight |
| `getSurface(context)` | surfaceDark | surfaceLight |
| `getCard(context)` | cardDark | cardLight |
| `getBorder(context)` | borderGray | borderLight |
| `getTextPrimary(context)` | textPrimary | textPrimaryLight |
| `getTextSecondary(context)` | textSecondary | textSecondaryLight |
| `isDark(context)` | true | false |

---

## Button Styles

### Available Styles
| Method | Background | Foreground |
|--------|------------|------------|
| `primaryButton()` | primaryTeal | white |
| `secondaryButton()` | cardDark | textPrimary |
| `secondaryButtonThemed(context)` | getCard(context) | getTextPrimary(context) |
| `successButton()` | successGreen | white |
| `dangerButton()` | errorRed | white |
| `infoButton()` | infoBlue | white |
| `warningButton()` | warningAmber | backgroundDark |

**Note:** `secondaryButton()` is hardcoded to dark mode. Use `secondaryButtonThemed(context)` for theme-aware styling.

---

## Input Decorations

| Method | Theme-Aware | Usage |
|--------|-------------|-------|
| `inputDecoration()` | ❌ No (dark only) | Legacy, backward compatibility |
| `inputDecorationThemed(context)` | ✅ Yes | Recommended for new code |

---

## Box Decorations

| Method | Description |
|--------|-------------|
| `cardDecoration()` | Standard card with border |
| `statusBadgeDecoration(color)` | Status badge with colored border |
| `glassDecoration(context)` | Glassmorphism effect |
| `matchCardDecoration()` | Match card with optional winner highlight |
| `thirdPlaceCardDecoration()` | Bronze-bordered card |
| `finalMatchCardDecoration()` | Gold-bordered card |

---

## Status Helper Methods

### Color Getters
- `getMatchStatusColor(MatchStatus)` - Returns color for match status enum
- `getRoundStatusColor(RoundStatus)` - Returns color for round status enum
- `getStatusColor(String)` - Returns color for status string (legacy)

### Icon Getters
- `getMatchStatusIcon(MatchStatus)` - Returns icon for match status
- `getRoundStatusIcon(RoundStatus)` - Returns icon for round status

### Badge Builders
- `buildStatusBadge(text, color)` - Generic status badge
- `buildMatchStatusBadge(MatchStatus)` - Match status badge
- `buildRoundStatusBadge(RoundStatus)` - Round status badge

---

## Snackbar/Toast Methods

| Method | Color | Icon |
|--------|-------|------|
| `showSuccess(context, message)` | successGreen | check_circle_outline |
| `showError(context, message)` | errorRed | error_outline |
| `showInfo(context, message)` | infoBlue | info_outline |
| `showCustomSnackBar(...)` | Custom | Custom |

---

## Gradients & Effects

### Gradients
- `activeBorderGradient` - Teal to cyan gradient for active borders
- `winGradient(baseColor)` - Vertical gradient for win buttons

### Shadows
- `activeGlow` - Glow effect for active matches (teal glow)

---

## Theme Data

### Dark Theme (`darkTheme()`)
- Scaffold background: `backgroundDark`
- Primary color: `primaryTeal`
- Card color: `surfaceDark`
- AppBar: `surfaceDark`, centered title

### Light Theme (`lightTheme()`)
- Scaffold background: `backgroundLight`
- Primary color: `primaryTeal`
- Card color: `cardLight`
- AppBar: `surfaceLight`, centered title

---

## Issues & Recommendations

### ⚠️ Issues Found

1. **Duplicate color values:**
   - `statusPending` = `statusTbd` (same value)
   - `premiumGold` = `finalGold` (same value)
   - `textLight` = `textPrimary` (alias, could be removed)

2. **Inconsistent theme awareness:**
   - `secondaryButton()` is hardcoded to dark mode
   - `inputDecoration()` is hardcoded to dark mode
   - `cardDecoration()` is hardcoded to dark mode

3. **Deprecated method usage:**
   - Uses custom `withOpacity()` helper but some places still use `.withOpacity()` directly

4. **Text styles are hardcoded to dark mode:**
   - `heroText`, `titleText`, `bodyText`, etc. use `textPrimary` (white)
   - Need theme-aware versions for light mode

### ✅ Recommendations

1. **Create theme-aware text styles:**
   ```dart
   static TextStyle getTitleText(BuildContext context) {
     return TextStyle(
       fontSize: fontSizeTitle,
       fontWeight: FontWeight.bold,
       color: getTextPrimary(context),
     );
   }
   ```

2. **Add theme-aware decorations:**
   ```dart
   static BoxDecoration cardDecorationThemed(BuildContext context) {
     return BoxDecoration(
       color: getSurface(context),
       borderRadius: BorderRadius.circular(borderRadiusLarge),
       border: Border.all(color: getBorder(context), width: borderWidthThin),
     );
   }
   ```

3. **Remove duplicate constants** or document their purpose clearly

4. **Deprecate non-themed methods** and encourage use of themed versions

---

## Usage Examples

### Getting theme-aware colors:
```dart
Container(
  color: AppTheme.getBackground(context),
  child: Text(
    'Hello',
    style: TextStyle(color: AppTheme.getTextPrimary(context)),
  ),
)
```

### Using button styles:
```dart
ElevatedButton(
  style: AppTheme.primaryButton(),
  onPressed: () {},
  child: Text('Submit'),
)
```

### Building status badges:
```dart
AppTheme.buildMatchStatusBadge(MatchStatus.playingNow)
```

### Showing snackbars:
```dart
AppTheme.showSuccess(context, 'Tournament saved!');
```

---

*Document created: January 9, 2026*
