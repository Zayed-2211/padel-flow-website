# Detail Screens Documentation

This document covers all detail/drill-down screens for tournaments.

---

## 1. GroupDetailScreen

**File:** `lib/screens/group_detail_screen.dart`  
**Size:** 32KB (886 lines)  
**Type:** StatefulWidget

### Overview
Detail screen for viewing and managing a group in Group+Knockout tournaments. Shows all matches organized by rounds and standings.

### Functionality
- Two tabs: Matches and Standings
- Group header with status badge (clickable for editors), date, time
- Match cards with status, date/time, team names, scores
- Auto-calculated group status from round statuses
- Edit group dialog for schedule changes
- Match editing (schedule and results)
- Real-time sync via `didUpdateWidget`

### Dependencies
- `MatchEditDialog`, `MatchResultsDialog`, `GroupEditDialog`
- `StandingsCalculator`, `StatusCalculationService`

### Styles Analysis

#### ✅ SOFTCODED
| Element | AppTheme Usage |
|---------|---------------|
| Background | `AppTheme.getBackground(context)` |
| Card colors | `AppTheme.getCard(context)` |
| Status badges | `AppTheme.buildRoundStatusBadge()`, `AppTheme.buildMatchStatusBadge()` |
| Opacity helper | `AppTheme.withOpacity()` |

#### ❌ HARDCODED
| Line | Element | Hardcoded Value | Recommendation |
|------|---------|-----------------|----------------|
| 78, 81 | Text/icon color | `AppTheme.textPrimary` | Use `getTextPrimary(context)` |
| 107 | Tab label color | `AppTheme.textSecondary` | Use `getTextSecondary(context)` |
| 129 | Padding | `16` | Use `AppTheme.spacingMedium` |
| 153-156 | Text style | Inline with `fontSize: 13` | Use AppTheme constant |
| 175-178, 202-205 | Text style | Inline | Use theme-aware styles |
| 256 | Border radius | `8` | Use `AppTheme.borderRadiusSmall` |
| 292-295 | Text style | Inline with `fontSize: 11` | Use AppTheme constant |

---

## 2. RoundDetailScreen

**File:** `lib/screens/round_detail_screen.dart`  
**Size:** 22KB (592 lines)  
**Type:** StatefulWidget

### Overview
Detail screen for viewing and managing a round in Round Robin tournaments. Shows all matches with editing capabilities.

### Functionality
- Round header with date, time, status badge (clickable), progress
- Match cards with status, date/time, team names, scores
- Status dropdown dialog for changing round status
- Auto-calculated round status from match statuses
- Match editing (schedule and results)
- Real-time sync via `didUpdateWidget`

### Dependencies
- `RoundEditDialog`, `MatchEditDialog`, `MatchResultsDialog`
- `StatusCalculationService`

### Styles Analysis

#### ✅ SOFTCODED
| Element | AppTheme Usage |
|---------|---------------|
| Background | `AppTheme.getBackground(context)` |
| Surface | `AppTheme.getSurface(context)` |
| Card colors | `AppTheme.getCard(context)` |
| Status badges | `AppTheme.buildRoundStatusBadge()` |
| Status decoration | `AppTheme.statusBadgeDecoration()` |
| Status colors | `AppTheme.getRoundStatusColor()` |

#### ❌ HARDCODED
| Line | Element | Hardcoded Value | Recommendation |
|------|---------|-----------------|----------------|
| 74, 77 | Text/icon color | `AppTheme.textPrimary` | Use `getTextPrimary(context)` |
| 101 | Text color | `AppTheme.textSecondary` | Use `getTextSecondary(context)` |
| 120 | Padding | `20` | Use `AppTheme.spacingLarge` |
| 141-144, 154-158 | Text style | Inline with `fontSize: 16` | Use AppTheme constant |
| 170-175 | Text style | Inline with `fontSize: 20` | Use AppTheme constant |
| 225-227 | Dialog title | `AppTheme.textPrimary` | Use `getTextPrimary(context)` |
| 244 | Text color | `AppTheme.textPrimary` | Use `getTextPrimary(context)` |
| 280 | Border radius | `8` | Use `AppTheme.borderRadiusSmall` |

---

## 3. StageDetailScreen

**File:** `lib/screens/stage_detail_screen.dart`  
**Size:** 35KB (957 lines)  
**Type:** StatefulWidget

### Overview
Detail screen for viewing and managing a knockout stage. Shows all matches including third-place match with special styling.

### Functionality
- Stage header with icon, name, progress bar
- Match cards with label, pairing info, status, teams, scores
- Special BYE match handling
- Third-place match with bronze styling
- Stage editing dialog
- Match editing (schedule and results)
- Real-time sync via `didUpdateWidget`

### Dependencies
- `MatchEditDialog`, `MatchResultsDialog`, `StageEditDialog`
- `StatusCalculationService`

### Styles Analysis

#### ✅ SOFTCODED
| Element | AppTheme Usage |
|---------|---------------|
| Surface | `AppTheme.getSurface(context)` |
| Card colors | `AppTheme.getCard(context)` |
| Spacing | `AppTheme.spacingMedium`, `AppTheme.spacingLarge` |

#### ❌ HARDCODED
| Line | Element | Hardcoded Value | Recommendation |
|------|---------|-----------------|----------------|
| 72 | Background | `AppTheme.backgroundDark` | Use `getBackground(context)` |
| 80-84, 88-91 | Text styles | Inline | Use theme-aware styles |
| 96 | Icon color | `AppTheme.textPrimary` | Use `getTextPrimary(context)` |
| 137 | Border radius | `8` | Use `AppTheme.borderRadiusSmall` |
| 150-154 | Text style | Inline with `fontSize: 24` | Use AppTheme constant |
| 166 | Progress background | `AppTheme.borderGray` | Use `getBorder(context)` |
| 179-182 | Text style | Inline with `fontSize: 14` | Use AppTheme constant |
| 241, 244 | Border radius | `12` | Use `AppTheme.borderRadiusMedium` |
| 257 | Color opacity | `.withOpacity(0.15)` | Use `AppTheme.withOpacity()` |
| 262-266 | Text style | Inline with `fontSize: 13` | Use AppTheme constant |
| 298 | Color opacity | `.withOpacity(0.7)` | Use `AppTheme.withOpacity()` |

### Special Styling
- Third-place match uses bronze color (`Color(0xFFCD7F32)`)
- BYE matches have special "Automatically Qualified" badge

---

## 4. TeamDetailScreen

**File:** `lib/screens/team_detail_screen.dart`  
**Size:** 44KB (1230 lines)  
**Type:** StatelessWidget

### Overview
Comprehensive team statistics screen showing overall stats, head-to-head records, match history, and player stats.

### Functionality
- Overall statistics with rank, points, win rate
- Grid stats (matches, sets, games, goal difference)
- Head-to-head records against other teams
- Match history with expandable details
- Player statistics
- Team editing (for admins/editors)

### Dependencies
- Internal stats calculation methods

### Styles Analysis

#### ✅ SOFTCODED
| Element | AppTheme Usage |
|---------|---------------|
| Surface | `AppTheme.getSurface(context)` |
| Card colors | `AppTheme.getCard(context)` |
| Status colors | `AppTheme.successGreen`, `AppTheme.warningAmber`, `AppTheme.errorRed`, `AppTheme.infoBlue` |

#### ❌ HARDCODED
| Line | Element | Hardcoded Value | Recommendation |
|------|---------|-----------------|----------------|
| 27 | Background | `AppTheme.backgroundDark` | Use `getBackground(context)` |
| 32, 35 | Text/icon color | `AppTheme.textPrimary` | Use `getTextPrimary(context)` |
| 81 | Border radius | `16` | Use `AppTheme.borderRadiusLarge` |
| 94-99 | Text style | Inline with `fontSize: 18` | Use AppTheme constant |
| 109 | Color opacity | `.withOpacity(0.15)` | Use `AppTheme.withOpacity()` |
| 113-118 | Text style | Inline with `fontSize: 13` | Use AppTheme constant |
| 127, 268 | Border radius | `12` | Use `AppTheme.borderRadiusMedium` |
| 134-139 | Text style | Inline with `fontSize: 24` | Use AppTheme constant |
| 142-149 | Text style | Inline with `fontSize: 10` | Use AppTheme constant |
| 167-170, 280-282 | Text style | Inline with `fontSize: 13` | Use AppTheme constant |
| 287-293 | Text style | Inline with `fontSize: 18` | Use AppTheme constant |
| 296-300 | Text style | Inline with `fontSize: 11` | Use AppTheme constant |

---

## 5. TeamMatchDetailScreen

**File:** `lib/screens/team_match_detail_screen.dart`  
**Size:** ~25KB (needs separate analysis)  
**Type:** StatefulWidget

### Overview
Detailed view of a single match with set-by-set scores and editing capabilities.

---

## Common Issues Across Detail Screens

### 1. Background Hardcoded to Dark
Multiple screens use `AppTheme.backgroundDark` instead of `getBackground(context)`.

### 2. Text Colors Not Theme-Aware
Direct use of `AppTheme.textPrimary`, `AppTheme.textSecondary` instead of theme-aware getters.

### 3. Inline Text Styles
Many font sizes defined inline instead of using AppTheme constants.

### 4. Border Radius Inconsistency
Mix of hardcoded values (`8`, `12`, `16`) and AppTheme constants.

### 5. Opacity Usage
Mix of `.withOpacity()` and `AppTheme.withOpacity()`.

---

## Recommendations

1. **Replace all background colors:**
   ```dart
   // Instead of
   backgroundColor: AppTheme.backgroundDark,
   // Use
   backgroundColor: AppTheme.getBackground(context),
   ```

2. **Replace all text colors:**
   ```dart
   // Instead of
   color: AppTheme.textPrimary,
   // Use
   color: AppTheme.getTextPrimary(context),
   ```

3. **Add font size constants to AppTheme:**
   ```dart
   static const double fontSizeXSmall = 10;
   static const double fontSizeSmall = 11;
   static const double fontSizeCaption = 12;
   static const double fontSizeBody = 13;
   static const double fontSizeMedium = 14;
   static const double fontSizeSubtitle = 16;
   static const double fontSizeTitle = 18;
   static const double fontSizeHeadline = 20;
   static const double fontSizeHero = 24;
   ```

4. **Use AppTheme.withOpacity() consistently:**
   ```dart
   // Instead of
   color.withOpacity(0.15)
   // Use
   AppTheme.withOpacity(color, 0.15)
   ```

5. **Standardize border radius usage:**
   - `8` → `AppTheme.borderRadiusSmall`
   - `12` → `AppTheme.borderRadiusMedium`
   - `16` → `AppTheme.borderRadiusLarge`

6. **Create reusable text style getters:**
   ```dart
   static TextStyle getHeadlineStyle(BuildContext context) => TextStyle(
     fontSize: fontSizeHeadline,
     fontWeight: FontWeight.bold,
     color: getTextPrimary(context),
   );
   ```

---

*Document created: January 9, 2026*
