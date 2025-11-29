# Round Robin Matches Page Redesign - Progress Report

## 🎯 Project Overview
Redesigning the Round Robin tournament matches page to use a rounds-based approach with enhanced status management, scheduling, and score entry.

---

## ✅ Phase 1: Data Model Updates - COMPLETED

### Updated Enums
- ✅ **MatchStatus**: Added new statuses
  - `tbd` - To Be Determined
  - `scheduled` - Match is scheduled
  - `playingNow` - Match is currently being played
  - `finished` - Match is complete
  - `cancelled` - Match was cancelled (doesn't count for points)
  - Kept old values (`pending`, `inProgress`, `completed`) for backwards compatibility
  - Added `displayName` getter for user-friendly display

- ✅ **RoundStatus**: New enum for round-level status
  - `tbd` - Round not scheduled yet
  - `scheduled` - Round is scheduled
  - `playingNow` - Round is in progress
  - `finished` - Round is complete
  - Added `displayName` getter

### Updated Models

#### TeamMatch Model
- ✅ Added `scheduledDate` (DateTime?)
- ✅ Added `scheduledTime` (String?) - Format: "5:30 AM"
- ✅ Updated `toJson()` to include new fields
- ✅ Updated `fromJson()` to parse new fields
- ✅ Updated `copyWith()` to support new fields

#### Round Model
- ✅ Added `status` (RoundStatus) - defaults to `tbd`
- ✅ Added `scheduledDate` (DateTime?)
- ✅ Added `scheduledTime` (String?) - Format: "5:30 AM"
- ✅ Added `progress` getter - returns "X/Y" format (e.g., "5/8")
- ✅ Added `copyWith()` method for immutable updates
- ✅ Updated `toJson()` to include new fields
- ✅ Updated `fromJson()` to parse new fields

#### Standing Model
- ✅ Added `matchesCancelled` (int) - tracks cancelled matches
- ✅ Updated `toJson()` to include new field
- ✅ Updated `fromJson()` to parse new field
- ✅ Will be used to conditionally show "Cancelled" column in standings table

---

## ✅ Phase 2: Score Validation Service - COMPLETED

### Created: `lib/services/score_validation_service.dart`

**Features:**
- ✅ **Format-aware validation** for all game formats:
  - **Best of 3/5**: Scores 0-2, one team must reach 2
  - **First to 4**: Scores 0-5, one team must reach 4, special rule: 5 only if opponent has 4
  - **First to 6**: Scores 0-7, one team must reach 6, tiebreak rule: 7 only if opponent has 6

- ✅ **Match completion detection**
  - Checks if enough sets are won
  - Handles single set and multi-set matches

- ✅ **Auto-status determination**
  - Returns appropriate status based on scores
  - Respects cancelled status
  - Detects when match starts (any non-zero score)
  - Detects when match finishes (required sets won)

- ✅ **Helper methods**
  - `getValidScoreRange()` - Returns valid scores for dropdowns
  - `getMaxScore()` - Returns maximum possible score
  - `getMinWinningScore()` - Returns minimum score to win
  - `validateAllSets()` - Validates all sets in a match

**Validation Rules:**
```dart
// Best of 3/5: 0-2 range
Valid: 2-0, 2-1, 0-0 (not played)
Invalid: 1-0, 3-1, 2-3

// First to 4: 0-5 range
Valid: 4-0, 4-1, 4-2, 4-3, 5-4, 0-0
Invalid: 5-3, 5-2, 3-2

// First to 6: 0-7 range
Valid: 6-0, 6-1, 6-2, 6-3, 6-4, 7-6, 0-0
Invalid: 7-5, 7-2, 5-3
```

---

## ✅ Compilation Fixes - COMPLETED

### Fixed Switch Statement Errors
- ✅ Updated `lib/widgets/match_card_widget.dart`
  - Added all new MatchStatus cases to `_buildStatusBadge()`
  - Proper color coding for each status

- ✅ Updated `lib/screens/team_match_detail_screen.dart`
  - Added all new MatchStatus cases to `_buildStatusBadge()`
  - Consistent status display

**Status Colors:**
- TBD: Grey
- Scheduled: Blue
- Playing Now: Orange
- Finished: Green
- Cancelled: Red
- Pending: Grey (legacy)

---

## ✅ Firebase Security Rules - COMPLETED

### Created: `firestore_security_rules_updated.rules`

**Features:**
- ✅ Separate collections for mixer and team tournaments
  - `tournaments/{gameCode}` - Mixer tournaments (6-digit)
  - `team_tournaments/{tournamentCode}` - Team tournaments (8-digit)

- ✅ **Team Tournament Rules:**
  - Anyone can read (for code validation and joining)
  - Anyone can create (can be restricted to auth users)
  - Updates allowed for:
    - Creator (admin)
    - Authenticated users when no password set
    - Authenticated users with editor role
    - Anonymous tournaments
  - Deletion allowed for creator only

- ✅ **Security Features:**
  - Role-based access control
  - Password protection support
  - Anonymous tournament support
  - Creator tracking

---

## 📋 Next Phases - TODO

### Phase 3: Round Card Widget & Dialog
- [ ] Create `lib/widgets/round_card_widget.dart`
  - Display round number, date, time
  - Show status badge with color
  - Show progress (e.g., "5/8")
  - Edit button
  - Tap to navigate to round detail

- [ ] Create `lib/widgets/round_edit_dialog.dart`
  - Date picker (format: "12 Oct")
  - Time picker (format: "5:30 AM")
  - Status dropdown (TBD, Scheduled, Playing Now, Finished)
  - Save/Cancel buttons

### Phase 4: Match Results Dialog
- [ ] Create `lib/widgets/match_results_dialog.dart`
  - Dynamic dropdowns based on game format
  - Set-by-set score entry
  - Real-time validation using ScoreValidationService
  - Auto-status updates
  - Save button with validation

- [ ] Create `lib/widgets/match_edit_dialog.dart`
  - Status dropdown
  - Date picker
  - Time picker
  - Save/Cancel buttons

### Phase 5: Round Detail Screen
- [ ] Create `lib/screens/round_detail_screen.dart`
  - Round header with edit icon
  - Date, time, status, progress display
  - List of match cards
  - Match cards with:
    - Status badge
    - Date/time
    - Team names and players
    - Edit button
    - Add Results button
  - Color change for finished matches

### Phase 6: Update Tournament Screen
- [ ] Modify `lib/screens/team_tournament_screen.dart`
  - Rename "Matches" tab to "Rounds"
  - Display list of round cards
  - Navigation to round detail screen
  - Update tab logic

### Phase 7: Update Standings Calculator
- [ ] Modify `lib/services/standings_calculator.dart`
  - Handle cancelled matches
  - Exclude cancelled matches from points
  - Track cancelled count
  - Conditionally show cancelled column

### Phase 8: Testing & Integration
- [ ] Test all status transitions
- [ ] Test score validation for all formats
- [ ] Test round scheduling
- [ ] Test match scheduling
- [ ] Test cancelled matches in standings
- [ ] Test auto-status updates
- [ ] Integration testing

---

## 📊 Progress Summary

**Completed:** 2/8 phases (25%)
- ✅ Phase 1: Data Models
- ✅ Phase 2: Score Validation Service

**In Progress:** Phase 3
- Round Card Widget & Dialog

**Remaining:** 5 phases
- Match Results Dialog
- Round Detail Screen
- Tournament Screen Updates
- Standings Calculator Updates
- Testing & Integration

---

## 🔧 Technical Details

### Date/Time Format
- **Date**: "12 Oct" format (day + short month)
- **Time**: "5:30 AM" format (12-hour with AM/PM)
- Stored as DateTime and String in models

### Status Flow
```
TBD → Scheduled → Playing Now → Finished
                      ↓
                  Cancelled
```

### Score Entry Flow
```
1. User opens "Add Results" dialog
2. Selects scores from dropdowns (format-aware)
3. Validation runs in real-time
4. Status auto-updates:
   - Any non-zero score → Playing Now
   - All required sets complete → Finished
5. Save updates match and tournament
6. Standings recalculate (excluding cancelled)
```

### Progress Calculation
```dart
// In Round model
String get progress {
  final completed = matches.where((m) => 
    m.status == MatchStatus.finished || 
    m.status == MatchStatus.completed
  ).length;
  return '$completed/${matches.length}';
}
```

---

## 🎨 UI Design Notes

### Round Card Layout
```
-------------------------------------------
|  [Round x]               [Date] [Time]  |
|-----------------------------------------|
|  [Status]                   [Progress]  |
-------------------------------------------
|                   EDIT                  |
-------------------------------------------
```

### Match Card Layout (in Round Detail)
```
-------------------------------------------
|  [Status]         [12 Oct] [5:30 AM]    |
|-----------------------------------------|
|      Team 1        |       Team 2       |
|------------------ V.S ------------------|
|     Player 1       |      Player 3      |
|     Player 2       |      Player 4      |
|-----------------------------------------|
|        EDIT        |     Add Results    |
-------------------------------------------
```

### Match Results Dialog Layout
```
-------------------------------------------
|    [Match 3]             [Playing Now]  |
|-----------------------------------------|
|      Team 1        |       Team 2       |
|------------------ V.S ------------------|
|     Player 1       |      Player 3      |
|     Player 2       |      Player 4      |
|-----------------Set 1-------------------|
|      [  6  ]       |      [  4  ]       |
|-----------------Set 2-------------------|
|      [  6  ]       |      [  3  ]       |
|-----------------Set 3-------------------|
|      [  0  ]       |      [  0  ]       |
|-----------------------------------------|
|                   Save                  |
-------------------------------------------
```

---

## 📝 Notes

### Backwards Compatibility
- Old MatchStatus values (`pending`, `inProgress`, `completed`) are kept
- Existing tournaments will continue to work
- New tournaments will use new status values

### Cancelled Matches
- Don't count towards points in standings
- Still count as "matches played" for statistics
- Separate column only shows if any match is cancelled
- Both teams get 0 points for cancelled matches

### Auto-Status Logic
- **TBD → Scheduled**: Manual (user sets date/time)
- **Scheduled → Playing Now**: Auto (when any score entered)
- **Playing Now → Finished**: Auto (when required sets complete)
- **Any → Cancelled**: Manual (user cancels match)

---

## 🚀 Ready to Continue

All compilation errors fixed ✅
All data models updated ✅
Score validation service ready ✅
Firebase rules updated ✅

**Next:** Create Round Card Widget and Round Edit Dialog (Phase 3)
