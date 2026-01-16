# Widgets and Dialogs Documentation

This document covers all reusable widgets and dialog components.

---

## Dialogs

### 1. GradientDialog

**File:** `lib/widgets/gradient_dialog.dart`  
**Size:** 3KB (96 lines)  
**Type:** StatelessWidget

#### Overview
Base dialog component with gradient background. Used as foundation for other dialogs.

#### Features
- Theme-aware gradient (dark/light mode)
- Keyboard-aware padding adjustment
- Scrollable content
- Customizable max width and padding

#### Styles Analysis

##### ✅ SOFTCODED
| Element | AppTheme Usage |
|---------|---------------|
| Gradient colors | `AppTheme.isDark(context)` with dark/light variants |
| Text colors | `AppTheme.getTextPrimary(context)`, `AppTheme.getTextSecondary(context)` |

##### ❌ HARDCODED
| Line | Element | Hardcoded Value | Recommendation |
|------|---------|-----------------|----------------|
| 27 | Background | `Colors.transparent` | OK - intentional |
| 28 | Inset padding | `16` | Use `AppTheme.spacingMedium` |
| 44 | Border radius | `20` | Use `AppTheme.borderRadiusLarge` |
| 58 | Padding | `20.0` | Use `AppTheme.spacingLarge` |
| 67 | Font size | `24` | Use AppTheme constant |
| 79 | Font size | `14` | Use AppTheme constant |

---

### 2. MatchEditDialog

**File:** `lib/widgets/match_edit_dialog.dart`  
**Size:** 11KB (345 lines)  
**Type:** StatefulWidget

#### Overview
Dialog for editing match schedule (date, time) and status. Auto-updates status based on date/time presence.

#### Features
- Status dropdown (TBD, Scheduled, Playing Now, Finished, Cancelled)
- Date picker with themed styling
- Time picker with themed styling
- Auto status change: TBD → Scheduled when date+time set
- Draft mode filtering (hides Playing Now/Finished)

#### Styles Analysis

##### ✅ SOFTCODED
| Element | AppTheme Usage |
|---------|---------------|
| Primary color | `AppTheme.primaryTeal` |
| Date/Time picker theme | Uses `AppTheme.primaryTeal`, `AppTheme.surfaceDark` |

##### ❌ HARDCODED
| Line | Element | Hardcoded Value | Recommendation |
|------|---------|-----------------|----------------|
| 43 | Background | `AppTheme.backgroundDark` | Use `getBackground(context)` |
| 49, 106 | Text color | `AppTheme.textPrimary` | Use `getTextPrimary(context)` |
| 54-58, 70-74, 122-126 | Text style | Inline | Use AppTheme constants |
| 79, 82, 140, 183 | Dropdown/container color | `AppTheme.cardDark` | Use `getCard(context)` |
| 84-85, 142, 185 | Border | `AppTheme.borderGray` | Use `getBorder(context)` |
| 160-161, 201-203 | Text color | Conditional inline | Use theme-aware getters |
| 218 | Cancel text color | `AppTheme.textSecondary` | Use `getTextSecondary(context)` |
| 225 | Button foreground | `Colors.white` | Use `AppTheme.textLight` |
| 243-248, 267-272 | Theme data | `ThemeData.dark()` | Should be theme-aware |

---

### 3. MatchResultsDialog

**File:** `lib/widgets/match_results_dialog.dart`  
**Size:** 16KB (485 lines)  
**Type:** StatefulWidget

#### Overview
Dialog for entering match results with set-by-set scoring and validation.

#### Features
- Set score input with +/- buttons
- Score validation service integration
- Status badge display
- Team names and player display
- Error message display

#### Styles Analysis

##### ❌ HARDCODED
| Line | Element | Hardcoded Value | Recommendation |
|------|---------|-----------------|----------------|
| 60 | Background | `AppTheme.cardDark` | Use `getCard(context)` |
| 61 | Border radius | `8` | Use `AppTheme.borderRadiusSmall` |
| 76-80, 103-107, 122-126 | Text styles | Inline | Use AppTheme constants |
| 93 | Container color | `AppTheme.surfaceDark` | Use `getSurface(context)` |
| 113-117, 140-143, 148-151, 163-166, 171-174 | Text styles | Inline | Use AppTheme constants |

---

### 4. RoundEditDialog

**File:** `lib/widgets/round_edit_dialog.dart`  
**Size:** 13KB (estimated ~350 lines)  
**Type:** StatefulWidget

#### Overview
Dialog for editing round schedule (date, time) and status with cascade option.

#### Features
- Status dropdown
- Date and time pickers
- Cascade checkbox to apply to all matches
- Auto-updates match statuses when date+time set

---

### 5. GroupEditDialog

**File:** `lib/widgets/group_edit_dialog.dart`  
**Size:** 14KB (estimated ~380 lines)  
**Type:** StatefulWidget

#### Overview
Dialog for editing group schedule with cascade to rounds and matches.

#### Features
- Status dropdown
- Date and time pickers
- Cascade checkbox for rounds and matches
- Auto-calculates group status from rounds

---

### 6. StageEditDialog

**File:** `lib/widgets/stage_edit_dialog.dart`  
**Size:** 12KB (estimated ~340 lines)  
**Type:** StatefulWidget

#### Overview
Dialog for editing knockout stage schedule.

---

### 7. TournamentCompletionDialog

**File:** `lib/widgets/tournament_completion_dialog.dart`  
**Size:** 29KB (estimated ~800 lines)  
**Type:** Multiple widgets

#### Overview
Complex dialog system for tournament finalization with standings preview.

#### Components
- `TournamentCompletionDialog` - Preview standings before finalizing
- `TournamentCompletedBanner` - Shows winner and undo button
- `FinalizeTournamentButton` - Green button when all matches complete

---

### 8. LoadingDialog

**File:** `lib/widgets/loading_dialog.dart`  
**Size:** 2KB (estimated ~60 lines)  
**Type:** StatelessWidget

#### Overview
Simple loading dialog with spinner and message.

---

## Card Widgets

### 1. RoundCardWidget

**File:** `lib/widgets/round_card_widget.dart`  
**Size:** 8KB (239 lines)  
**Type:** StatelessWidget

#### Overview
Card displaying round summary with matches preview, status, and progress.

#### Features
- Status-colored header background
- Date and time display
- Progress indicator
- Match summary list (max 5 with "more" indicator)
- Winner/loser color coding

#### Styles Analysis

##### ✅ SOFTCODED
| Element | AppTheme Usage |
|---------|---------------|
| Status colors | `AppTheme.getRoundStatusColor()`, `AppTheme.getMatchStatusColor()` |
| Status badges | `AppTheme.buildRoundStatusBadge()`, `AppTheme.statusBadgeDecoration()` |
| Opacity helper | `AppTheme.withOpacity()` |
| Winner/loser colors | `AppTheme.winnerColor`, `AppTheme.loserColor` |

##### ❌ HARDCODED
| Line | Element | Hardcoded Value | Recommendation |
|------|---------|-----------------|----------------|
| 17, 19, 22 | Border radius | `8` | Use `AppTheme.borderRadiusSmall` |
| 27 | Padding | `16` | Use `AppTheme.spacingMedium` |
| 45-49, 58-60, 66-68, 88-92, 116-119, 150-153 | Text styles | Inline | Use AppTheme constants |
| 182 | Font size | `12` | Use AppTheme constant |

---

### 2. GroupCardWidget

**File:** `lib/widgets/group_card_widget.dart`  
**Size:** 18KB (435 lines)  
**Type:** StatelessWidget

#### Overview
Modern group card with progress, standings preview, and qualified teams display.

#### Features
- Progress badge with completion status
- Team list with standings order
- Disqualified team styling
- Qualified teams highlight when complete
- Text shadows for visibility

#### Styles Analysis

##### ❌ HARDCODED
| Line | Element | Hardcoded Value | Recommendation |
|------|---------|-----------------|----------------|
| 22 | Text shadow | `Colors.black54` | Could be theme constant |
| 49 | Card color | `AppTheme.cardDark` | Use `getCard(context)` |
| 51 | Shadow color | `Colors.black54` | Could be theme constant |
| 79-84, 89-93 | Text styles | Inline | Use AppTheme constants |
| 149 | Container color | `Color(0xFF1A2F3A)` | Add to AppTheme |
| 173-177, 186-191 | Text styles | Inline | Use AppTheme constants |

---

### 3. StageCardWidget

**File:** `lib/widgets/stage_card_widget.dart`  
**Size:** 14KB (estimated ~400 lines)  
**Type:** StatelessWidget

#### Overview
Card displaying knockout stage with matches, BYE handling, and third-place match styling.

#### Features
- Stage-specific icons (Trophy, Stars, etc.)
- All matches displayed (no limit)
- BYE match handling with "Automatically Qualified" badge
- Third-place match with bronze styling
- Winner/loser color coding

---

### 4. MatchCardWidget

**File:** `lib/widgets/match_card_widget.dart`  
**Size:** 7KB (estimated ~200 lines)  
**Type:** StatelessWidget

#### Overview
Individual match card with teams, status, and score display.

---

## Other Widgets

### 1. EmptyState

**File:** `lib/widgets/empty_state.dart`  
**Size:** 3KB (estimated ~90 lines)  
**Type:** StatelessWidget

#### Overview
Empty state placeholder with icon and message.

---

### 2. TournamentExpiryBanner

**File:** `lib/widgets/tournament_expiry_banner.dart`  
**Size:** 9KB (estimated ~260 lines)  
**Type:** StatelessWidget

#### Overview
Banner showing tournament expiry countdown and connection info.

---

## Common Issues Across Widgets

### 1. Background/Card Colors Hardcoded to Dark
- `AppTheme.backgroundDark` instead of `getBackground(context)`
- `AppTheme.cardDark` instead of `getCard(context)`
- `AppTheme.surfaceDark` instead of `getSurface(context)`

### 2. Text Colors Not Theme-Aware
- `AppTheme.textPrimary` instead of `getTextPrimary(context)`
- `AppTheme.textSecondary` instead of `getTextSecondary(context)`

### 3. Border Colors Not Theme-Aware
- `AppTheme.borderGray` instead of `getBorder(context)`

### 4. Inline Text Styles
Many font sizes, weights defined inline instead of AppTheme constants.

### 5. Date/Time Picker Themes
Hardcoded to `ThemeData.dark()` instead of being theme-aware.

### 6. Magic Color Values
- `Color(0xFF1A2F3A)` in GroupCardWidget should be in AppTheme

---

## Recommendations

1. **Create theme-aware date/time picker builder:**
   ```dart
   static Widget buildDatePickerTheme(BuildContext context, Widget? child) {
     return Theme(
       data: isDark(context) 
           ? ThemeData.dark().copyWith(...)
           : ThemeData.light().copyWith(...),
       child: child!,
     );
   }
   ```

2. **Add missing color constants:**
   ```dart
   static const Color teamRowBackground = Color(0xFF1A2F3A);
   static Color getTeamRowBackground(BuildContext context) => 
       isDark(context) ? teamRowBackground : surfaceLight;
   ```

3. **Create text style factory methods:**
   ```dart
   static TextStyle getMatchSummaryStyle(BuildContext context) => TextStyle(
     fontSize: fontSizeSmall,
     color: getTextPrimary(context),
   );
   ```

4. **Standardize dialog backgrounds:**
   All dialogs should use `AppTheme.getCard(context)` or `AppTheme.getSurface(context)`.

5. **Extract common shadow definitions:**
   ```dart
   static List<Shadow> getTextShadow(BuildContext context) => isDark(context)
       ? [Shadow(color: Colors.black54, blurRadius: 3, offset: Offset(0, 1))]
       : [];
   ```

---

*Document created: January 9, 2026*
