# Mixer Tournament Screens Documentation

This document covers all mixer tournament-related screens.

---

## 1. MixerSetupScreen

**File:** `lib/screens/mixer_setup_screen.dart`  
**Size:** 49KB (1387 lines)  
**Type:** StatefulWidget

### Overview
Setup wizard for creating new mixer tournaments. Allows configuration of player count (4-7), player names, game format, auto-sort settings, and online/offline mode.

### Functionality
- Player count selection (4-7 players)
- Player name input with fallback to "Player X"
- Game format selection (Mix, Best of 3, Best of 5, etc.)
- Auto-sort toggle for schedule optimization
- Online tournament creation with editor password option
- Monthly tournament limit enforcement for non-admin users
- Saves existing tournament to history before creating new one

### Dependencies
- `MixerFirebaseService` - Online tournament creation
- `AuthService` - User authentication, tournament limits
- `ProProvider` - Subscription status
- `DynamicMixerGenerator` - Match generation
- `MixerSortingEngine` - Schedule optimization

### Styles Analysis

#### ✅ SOFTCODED
| Element | AppTheme Usage |
|---------|---------------|
| Spacing | `AppTheme.spacingMedium`, `AppTheme.spacingLarge`, etc. |
| Border radius | `AppTheme.borderRadiusSmall`, `AppTheme.borderRadiusMedium` |
| Colors | `AppTheme.getSurface(context)`, `AppTheme.getCard(context)` |
| Text colors | `AppTheme.getTextPrimary(context)` |
| Border colors | `AppTheme.getBorder(context)` |
| Input decoration | `AppTheme.inputDecorationThemed(context, ...)` |
| Buttons | `AppTheme.primaryButton()`, `AppTheme.secondaryButton()` |

#### ❌ HARDCODED
| Line | Element | Hardcoded Value | Recommendation |
|------|---------|-----------------|----------------|
| 115-118 | SnackBar | Inline SnackBar | Use `AppTheme.showError()` |
| 317-351 | Success SnackBar | Custom inline styling | Use `AppTheme.showSuccess()` |
| 340-348 | SnackBar margin | `EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 80)` | Add to AppTheme |
| 1104 | Icon color disabled | `AppTheme.textSecondary` | Should use `getTextSecondary(context)` |
| 1245 | Checkbox check color | `AppTheme.backgroundDark` | Should be theme-aware |
| 1287 | Checkbox check color | `AppTheme.backgroundDark` | Should be theme-aware |
| 1298 | Divider color | `AppTheme.borderGray.withOpacity(0.3)` | Use `getBorder(context)` |
| 1317-1323 | Password TextField | Default InputDecoration | Use `AppTheme.inputDecorationThemed()` |

### Potential Issues
1. **Empty Card at line 1209-1213** - Empty Column children, appears to be leftover code
2. **Checkbox checkColor hardcoded to dark** - Won't work in light mode
3. **Password field uses default styling** - Inconsistent with other inputs

---

## 2. JoinMixerScreen

**File:** `lib/screens/join_mixer_screen.dart`  
**Size:** 7KB (215 lines)  
**Type:** StatefulWidget

### Overview
Simple screen for joining an existing mixer tournament via 6-character game code.

### Functionality
- Firebase status check on init
- Game code input (6 characters, uppercase)
- Tournament existence validation
- Navigation to `LiveMixerScreen` on success

### Dependencies
- `MixerFirebaseService` - Tournament lookup
- `FirebaseService` - Firebase status check

### Styles Analysis

#### ✅ SOFTCODED
| Element | AppTheme Usage |
|---------|---------------|
| Spacing | `AppTheme.spacingSmall`, `AppTheme.spacingMedium`, etc. |
| Text styles | `AppTheme.titleText`, `AppTheme.bodyTextSecondary` |
| Input decoration | `AppTheme.inputDecoration()` |
| Button style | `AppTheme.primaryButton()` |
| Colors | `AppTheme.primaryTeal`, `AppTheme.errorRed` |

#### ❌ HARDCODED
| Line | Element | Hardcoded Value | Recommendation |
|------|---------|-----------------|----------------|
| 165 | Input decoration | `AppTheme.inputDecoration()` | Use themed version |
| 198 | Loading indicator color | `AppTheme.backgroundDark` | Should be `AppTheme.textLight` |

### Potential Issues
1. **Uses non-themed inputDecoration** - Should use `inputDecorationThemed(context)`
2. **Loading indicator color** - Hardcoded to dark background

---

## 3. LiveMixerScreen

**File:** `lib/screens/live_mixer_screen.dart`  
**Size:** 39KB (1055 lines)  
**Type:** StatefulWidget

### Overview
Real-time tournament viewer with Firestore streaming. Handles role determination, connection tracking, and redirects editors to full `MixerTournamentScreen`.

### Functionality
- Real-time Firestore stream listening
- Role determination (Admin > userRoles map > preserved > provided > Viewer)
- Connection count tracking
- Tournament expiry checking
- Saves tournament to local storage and history
- View-only mode for viewers
- Redirects editors/admins to `MixerTournamentScreen`

### Dependencies
- `MixerFirebaseService` - Tournament streaming
- `TournamentExpiryBanner` - Expiry display
- `ReportService` - Report generation

### Styles Analysis

#### ✅ SOFTCODED
| Element | AppTheme Usage |
|---------|---------------|
| Error icon | `AppTheme.errorRed` |
| Spacing | `AppTheme.spacingMedium` |
| Text colors | `AppTheme.getTextSecondary(context)` |

#### ❌ HARDCODED
(Need to read more of the file to identify all hardcoded styles)

### Potential Issues
1. **Complex role determination logic** - Could be extracted to service
2. **Multiple save operations** - Could cause race conditions

---

## 4. MixerTournamentScreen

**File:** `lib/screens/mixer_tournament_screen.dart`  
**Size:** 73KB (Large - needs separate detailed analysis)  
**Type:** StatefulWidget

### Overview
Main mixer tournament management screen. The largest screen in the app - handles match display, scoring, player management, and real-time sync.

### Key Features
- Tab-based navigation (Matches, Players, Rankings)
- Match card display with scoring
- Real-time Firebase sync
- Offline support with local storage
- Share functionality
- Player statistics

### Note
Due to size (73KB), this screen should be analyzed separately and potentially refactored into smaller components.

---

## 5. MixerSettingsScreen

**File:** `lib/screens/mixer_settings_screen.dart`  
**Size:** 15KB (443 lines)  
**Type:** StatefulWidget

### Overview
Settings screen for mixer tournaments. Allows toggling auto-sort and changing game format.

### Functionality
- Auto-sort toggle with explanation
- Game format selection dialog
- Tournament info display (players, sets, completed, online status)
- Game code display for online tournaments

### Dependencies
- `TournamentState` - Tournament data
- Callbacks for settings changes

### Styles Analysis

#### ✅ SOFTCODED
| Element | AppTheme Usage |
|---------|---------------|
| Spacing | All spacing uses AppTheme constants |
| Border radius | `AppTheme.borderRadiusMedium`, `AppTheme.borderRadiusSmall` |
| Colors | `AppTheme.getSurface(context)`, `AppTheme.getCard(context)` |
| Text colors | `AppTheme.getTextSecondary(context)` |
| Border colors | `AppTheme.getBorder(context)` |
| Icon sizes | `AppTheme.iconSizeSmall`, `AppTheme.iconSizeMedium`, `AppTheme.iconSizeLarge` |
| Text styles | `AppTheme.titleText`, `AppTheme.bodyText`, `AppTheme.smallText`, `AppTheme.labelText` |

#### ❌ HARDCODED
| Line | Element | Hardcoded Value | Recommendation |
|------|---------|-----------------|----------------|
| 45-50 | Header gradient | Inline LinearGradient | Could be AppTheme method |
| 75 | Text opacity | `.withOpacity(0.7)` | Use AppTheme helper |
| 113-123 | SnackBar | Inline styling | Use `AppTheme.showSuccess()` |
| 416-424 | SnackBar | Inline styling | Use `AppTheme.showSuccess()` |

### Potential Issues
1. **Manual SnackBars** - Should use `AppTheme.showSuccess()`
2. **Text styles use hardcoded colors** - `AppTheme.bodyText` uses `textPrimary` (white only)

---

## 6. MixerPlayerStatsScreen

**File:** `lib/screens/mixer_player_stats_screen.dart`  
**Size:** 26KB (needs separate analysis)  
**Type:** StatefulWidget

### Overview
Detailed statistics screen for individual players in mixer tournaments.

---

## Common Issues Across Mixer Screens

### 1. Inconsistent SnackBar Usage
Most screens create custom SnackBars instead of using `AppTheme.showSuccess()`, `AppTheme.showError()`, etc.

### 2. Non-Themed Input Decorations
Several screens use `AppTheme.inputDecoration()` instead of `AppTheme.inputDecorationThemed(context)`.

### 3. Hardcoded Checkbox Colors
`checkColor: AppTheme.backgroundDark` won't work in light mode.

### 4. Text Styles Not Theme-Aware
`AppTheme.bodyText`, `AppTheme.titleText`, etc. use hardcoded `textPrimary` (white).

---

## Recommendations

1. **Create themed text style getters:**
   ```dart
   static TextStyle getBodyText(BuildContext context) => TextStyle(
     fontSize: fontSizeBody,
     color: getTextPrimary(context),
   );
   ```

2. **Add SnackBar margin constant:**
   ```dart
   static const EdgeInsets snackBarMargin = EdgeInsets.only(
     left: 16, right: 16, top: 16, bottom: 80
   );
   ```

3. **Replace all manual SnackBars** with AppTheme helpers

4. **Use themed input decoration** everywhere

5. **Consider refactoring MixerTournamentScreen** (73KB) into smaller components

---

*Document created: January 9, 2026*
