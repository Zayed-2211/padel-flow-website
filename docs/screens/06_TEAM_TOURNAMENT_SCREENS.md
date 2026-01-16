# Team Tournament Screens Documentation

This document covers all team tournament-related screens.

---

## 1. TeamTournamentSetupScreen

**File:** `lib/screens/team_tournament_setup_screen.dart`  
**Size:** 55KB (1474 lines)  
**Type:** StatefulWidget

### Overview
Comprehensive setup wizard for creating team tournaments. Supports Round Robin, Knockout, and Group+Knockout formats with extensive configuration options.

### Functionality
- Tournament name and description input
- Tournament type selection (Round Robin, Knockout, Group+Knockout)
- Group stage configuration (teams per group, teams advancing)
- Match configuration (sets per match, games format, mixed format)
- Team and player input (3-32 teams)
- Online tournament creation with editor password
- Cancel confirmation dialog
- Back button confirmation (WillPopScope)

### Dependencies
- `TeamTournamentValidator` - Input validation
- `RoundRobinGenerator`, `KnockoutGenerator`, `GroupKnockoutGenerator` - Tournament generation
- `TeamTournamentFirebaseService` - Online creation
- `TeamTournamentStorage` - Local storage
- `GroupDistributionService` - Group size calculations
- `ProProvider` - Subscription status

### Styles Analysis

#### ✅ SOFTCODED
| Element | AppTheme Usage |
|---------|---------------|
| Card colors | `AppTheme.getCard(context)` |
| Surface colors | `AppTheme.getSurface(context)` |
| Spacing | `AppTheme.spacingMedium`, `AppTheme.spacingLarge`, etc. |
| Border radius | `AppTheme.borderRadiusMedium`, `AppTheme.borderRadiusSmall` |
| Text styles | `AppTheme.titleText`, `AppTheme.bodyText`, `AppTheme.smallText` |

#### ❌ HARDCODED
| Line | Element | Hardcoded Value | Recommendation |
|------|---------|-----------------|----------------|
| 109, 1068 | Dialog border radius | `16` | Use `AppTheme.borderRadiusLarge` |
| 117, 1076 | Text color | `AppTheme.textPrimary` | Use `getTextPrimary(context)` |
| 123, 1082 | Text color | `AppTheme.textSecondary` | Use `getTextSecondary(context)` |
| 139, 1099 | Button border radius | `8` | Use `AppTheme.borderRadiusSmall` |
| 157 | Background color | `AppTheme.backgroundDark` | Use `getBackground(context)` |
| 198, 276, 511, 726 | Card padding | `12` | Use `AppTheme.spacingMedium` |
| 206-209, 283-287, 517-521, 733-738 | Section title style | Inline with `fontSize: 16` | Create AppTheme constant |
| 232-241, 251-264 | Input decoration | Inline styling | Use `AppTheme.inputDecorationThemed()` |
| 314 | Dropdown text color | `AppTheme.textLight` | Use `getTextPrimary(context)` |
| 548, 576, 604, 678 | Dropdown text color | `AppTheme.textLight` | Use `getTextPrimary(context)` |
| 769-774 | Team count badge | Inline styling | Create AppTheme method |
| 813, 857-866, 902-911 | Input borders | Inline with `borderRadius: 6` | Use AppTheme constants |
| 849, 895 | Text style | `fontSize: 13` | Use `AppTheme.fontSizeSmall` |
| 1024, 1031 | Cancel button | `AppTheme.textSecondary` | Use `getTextSecondary(context)` |
| 1026, 1044 | Button border radius | `12` | Use `AppTheme.borderRadiusMedium` |

### Potential Issues
1. **Background hardcoded to dark** - Line 157 uses `AppTheme.backgroundDark`
2. **Text colors not theme-aware** - Many places use `AppTheme.textLight`, `AppTheme.textPrimary` directly
3. **Inconsistent padding** - Some cards use `12`, others use `AppTheme.spacingMedium`
4. **Input decorations not using AppTheme** - Custom inline styling throughout

---

## 2. JoinTournamentScreen

**File:** `lib/screens/join_tournament_screen.dart`  
**Size:** 15KB (471 lines)  
**Type:** StatefulWidget

### Overview
Unified join screen for both mixer (6-digit) and team (8-digit) tournaments. Handles password authentication and role assignment.

### Functionality
- Code input with auto-detection (6 vs 8 digits)
- Password input for editor access
- Tournament existence validation
- Role determination (Editor/Viewer based on password)
- Password error dialogs with retry/viewer options
- Navigation to appropriate live screen

### Dependencies
- `FirebaseFirestore` - Direct Firestore access
- `LiveMixerScreen`, `LiveTeamTournamentScreen` - Navigation targets

### Styles Analysis

#### ✅ SOFTCODED
| Element | AppTheme Usage |
|---------|---------------|
| Spacing | `AppTheme.spacingLarge`, `AppTheme.spacingMedium`, `AppTheme.spacingSmall` |
| Border radius | `AppTheme.borderRadiusMedium` |
| Colors | `AppTheme.infoBlue`, `AppTheme.errorRed`, `AppTheme.primaryTeal` |
| Text styles | `AppTheme.titleText`, `AppTheme.bodyText`, `AppTheme.labelText` |
| Input decoration | `AppTheme.inputDecoration()` |
| Button style | `AppTheme.primaryButton()` |
| Dialog background | `AppTheme.getCard(context)` |
| Text colors | `AppTheme.getTextPrimary(context)` |

#### ❌ HARDCODED
| Line | Element | Hardcoded Value | Recommendation |
|------|---------|-----------------|----------------|
| 41 | Info card color | `AppTheme.infoBlue.withOpacity(0.1)` | OK - intentional |
| 73, 88 | Input decoration | `AppTheme.inputDecoration()` | Use themed version |
| 111 | Error container color | `AppTheme.errorRed.withOpacity(0.1)` | OK - intentional |
| 358, 416 | Title style | `AppTheme.titleText` | Not theme-aware |

### Potential Issues
1. **Uses non-themed inputDecoration** - Should use `inputDecorationThemed(context)`
2. **Duplicate dialog code** - `_showPasswordErrorDialog` and `_showPasswordErrorDialogTeam` are nearly identical

---

## 3. LiveTeamTournamentScreen

**File:** `lib/screens/live_team_tournament_screen.dart`  
**Size:** 21KB (640 lines)  
**Type:** StatefulWidget

### Overview
Real-time team tournament viewer with Firestore streaming. Handles role determination, connection tracking, viewer polling mode, and redirects to full TeamTournamentScreen for editors.

### Functionality
- Real-time Firestore stream listening
- Role determination with priority system (userRoles map > preserved > provided > creator > default)
- Connection count tracking and expiry checking
- Viewer polling mode (30-second refresh instead of real-time)
- Saves tournament to local storage and history
- Debounced Firebase writes with sync status
- Redirects editors/admins to `TeamTournamentScreen`

### Dependencies
- `TeamMixerFirebaseService` - Tournament streaming
- `DebouncedFirebaseService` - Debounced writes with sync status
- `TeamTournamentStorage` - Local storage
- `TournamentExpiryBanner` - Expiry display

### Styles Analysis

#### ✅ SOFTCODED
| Element | AppTheme Usage |
|---------|---------------|
| Error color | `AppTheme.errorRed` |
| Text color | `AppTheme.textLight` |

#### ❌ HARDCODED
| Line | Element | Hardcoded Value | Recommendation |
|------|---------|-----------------|----------------|
| 74-89 | SnackBar | Inline styling | Use `AppTheme.showError()` |

### Potential Issues
1. **Manual SnackBar** - Should use `AppTheme.showError()` with retry action
2. **Complex role determination** - Could be extracted to service (shared with LiveMixerScreen)

---

## 4. TeamTournamentScreen

**File:** `lib/screens/team_tournament_screen.dart`  
**Size:** 71KB (Large - needs separate detailed analysis)  
**Type:** StatefulWidget

### Overview
Main team tournament management screen. One of the largest screens - handles all tournament formats, tabs, match management, and real-time sync.

### Key Features
- Tab-based navigation (varies by format)
- Round Robin: Rounds, Standings, Teams tabs
- Knockout: Matches, Teams tabs
- Group+Knockout: Groups, Knockout, Teams tabs
- Real-time Firebase sync
- Offline support
- Role-based editing
- Tournament completion/finalization

### Note
Due to size (71KB), this screen should be analyzed separately and potentially refactored.

---

## 5. TournamentPreviewScreen

**File:** `lib/screens/tournament_preview_screen.dart`  
**Size:** 19KB (needs separate analysis)  
**Type:** StatefulWidget

### Overview
Preview screen shown before starting a tournament. Allows review and reordering of teams before generation.

---

## 6. TournamentSettingsScreen

**File:** `lib/screens/tournament_settings_screen.dart`  
**Size:** 32KB (needs separate analysis)  
**Type:** StatefulWidget

### Overview
Settings screen for team tournaments. Allows editing tournament metadata and configuration.

---

## 7. TeamTournamentJoinScreen

**File:** `lib/screens/team_tournament_join_screen.dart`  
**Size:** 9KB (needs separate analysis)  
**Type:** StatefulWidget

### Overview
Alternative join screen specifically for team tournaments (may be legacy).

---

## Common Issues Across Team Tournament Screens

### 1. Background Color Hardcoded
`AppTheme.backgroundDark` used directly instead of `getBackground(context)`.

### 2. Text Colors Not Theme-Aware
Direct use of `AppTheme.textLight`, `AppTheme.textPrimary`, `AppTheme.textSecondary` instead of theme-aware getters.

### 3. Input Decorations Inconsistent
Mix of `AppTheme.inputDecoration()` (non-themed) and inline styling.

### 4. Dropdown Styling
Dropdowns use `AppTheme.textLight` for text color, won't work in light mode.

### 5. Manual SnackBars
Custom SnackBars instead of `AppTheme.showSuccess()`, `AppTheme.showError()`.

### 6. Duplicate Code
- Password error dialogs duplicated between mixer and team
- Role determination logic duplicated between LiveMixerScreen and LiveTeamTournamentScreen

---

## Recommendations

1. **Create theme-aware dropdown helper:**
   ```dart
   static DropdownButtonFormField<T> themedDropdown<T>({
     required BuildContext context,
     required T value,
     required List<DropdownMenuItem<T>> items,
     required ValueChanged<T?> onChanged,
     String? labelText,
   }) {
     return DropdownButtonFormField<T>(
       value: value,
       style: TextStyle(color: getTextPrimary(context)),
       dropdownColor: getSurface(context),
       decoration: inputDecorationThemed(context, label: labelText),
       items: items,
       onChanged: onChanged,
     );
   }
   ```

2. **Extract role determination** to shared service

3. **Create reusable password error dialog** widget

4. **Replace all `AppTheme.backgroundDark`** with `AppTheme.getBackground(context)`

5. **Replace all direct text color references** with theme-aware getters

6. **Consider refactoring TeamTournamentScreen** (71KB) into smaller components

7. **Add section title style** to AppTheme:
   ```dart
   static TextStyle getSectionTitle(BuildContext context) => TextStyle(
     color: getTextPrimary(context),
     fontSize: fontSizeBody,
     fontWeight: FontWeight.bold,
   );
   ```

---

*Document created: January 9, 2026*
