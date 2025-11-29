# Team Tournament Improvements Plan

## Overview
This document outlines the implementation plan for team tournament improvements.
- **Phases 1-3**: Will be coded after plan is created
- **Phase 4 (Tournament Ending)**: Requires user review before coding

---

## Phase 1: Team Page Statistics Redesign
**Goal**: Replace 6 boxes with nice tile/row layout

### Current State
- 6 separate boxes showing: Matches Played, Wins, Losses, Draws, Sets Won, Sets Lost
- Takes up a lot of vertical space

### Proposed Design
Compact tile rows with icons and clear labels:

```
┌────────────────────────────────────────────────────┐
│  📊 OVERALL STATISTICS                             │
├────────────────────────────────────────────────────┤
│  🎾 Matches     │  6 Played  │  4W  2L  0D        │
├────────────────────────────────────────────────────┤
│  📈 Sets        │  12 Won    │  8 Lost            │
├────────────────────────────────────────────────────┤
│  🎯 Games       │  48 Won    │  32 Lost           │
├────────────────────────────────────────────────────┤
│  📊 Win Rate    │  66.7%     │  ████████░░        │
└────────────────────────────────────────────────────┘
```

### Implementation Steps
1. [ ] Create `_buildStatisticsTile()` helper method
2. [ ] Create `_buildStatisticsSection()` with compact layout
3. [ ] Replace existing 6-box grid with new tile design
4. [ ] Add progress bar for win rate visualization
5. [ ] Use `AppTheme` colors consistently

### Files to Modify
- `lib/screens/team_detail_screen.dart` (if exists) or the team page within `team_tournament_screen.dart`

### Testing
- [ ] Verify all 6 statistics display correctly
- [ ] Check responsiveness on different screen sizes
- [ ] Confirm AppTheme colors are used

---

## Phase 2: Rename "Match History" Section
**Goal**: Better title since it includes future matches too

### Current State
- Section titled "Match History"
- Contains both completed and upcoming matches

### Proposed Options
1. **"All Matches"** - Simple and accurate
2. **"Match Schedule"** - Emphasizes both past and future
3. **"Matches"** - Minimalist

### Decision: Use "All Matches"

### Implementation Steps
1. [ ] Find and replace "Match History" text with "All Matches"
2. [ ] Update any related comments/documentation

### Files to Modify
- Team detail/page file in `team_tournament_screen.dart`

### Testing
- [ ] Verify title displays correctly
- [ ] No other "Match History" references broken

---

## Phase 3: Tournament Settings Page
**Goal**: Add settings icon that opens a comprehensive settings page

### Current State
- No settings page for tournaments
- Tournament details not editable after creation

### Proposed Design

#### 3.1 Settings Icon
- Position: Top right of AppBar
- Icon: `Icons.settings`
- Only visible to Admin/Editor roles

#### 3.2 Settings Page Layout
```
┌────────────────────────────────────────────────────┐
│  ⚙️ Tournament Settings                      [X]   │
├────────────────────────────────────────────────────┤
│  BASIC INFO                                        │
│  ┌──────────────────────────────────────────────┐  │
│  │ Title         │ [Editable TextField]         │  │
│  │ Description   │ [Editable TextField]         │  │
│  │ Teams         │ 8 teams (read-only)          │  │
│  │ Format        │ Round Robin (read-only)      │  │
│  │ Type          │ Online / Offline (read-only) │  │
│  └──────────────────────────────────────────────┘  │
│                                                    │
│  SCHEDULE                                          │
│  ┌──────────────────────────────────────────────┐  │
│  │ Tournament Date   │ [Date Picker] or TBD     │  │
│  │ Tournament Time   │ [Time Picker] or TBD     │  │
│  └──────────────────────────────────────────────┘  │
│                                                    │
│  ☑️ Apply to all rounds and matches               │
│     (Changes TBD elements to Scheduled)           │
│                                                    │
│  ☐ Overwrite already scheduled elements           │
│     (Also updates elements that have dates set)   │
│                                                    │
│  [Save Changes]                                    │
└────────────────────────────────────────────────────┘
```

### Implementation Steps

#### Step 3.1: Add Settings Icon to AppBar
1. [ ] Add `IconButton` with `Icons.settings` to AppBar actions
2. [ ] Only show for Admin/Editor roles
3. [ ] Navigate to `TournamentSettingsScreen`

#### Step 3.2: Create TournamentSettingsScreen
1. [ ] Create new file `lib/screens/tournament_settings_screen.dart`
2. [ ] Scaffold with AppTheme styling
3. [ ] Build sections for Basic Info and Schedule

#### Step 3.3: Basic Info Section (Read-Only Display)
1. [ ] Display tournament name (editable)
2. [ ] Display description (editable) 
3. [ ] Display number of teams (read-only)
4. [ ] Display format: Round Robin / Knockout / Group+Knockout (read-only)
5. [ ] Display type: Online / Offline (read-only)

#### Step 3.4: Schedule Section
1. [ ] Date picker (or "TBD" button)
2. [ ] Time picker (or "TBD" button)
3. [ ] "Clear" button to reset to TBD

#### Step 3.5: Cascade Checkboxes
1. [ ] Checkbox 1: "Apply to all rounds and matches" (checked by default)
   - When checked + date/time set: Update all TBD rounds/matches to Scheduled
   - Changes their scheduledDate and scheduledTime
2. [ ] Checkbox 2: "Overwrite already scheduled elements" (unchecked by default)
   - When checked: Also update elements that already have dates/times

#### Step 3.6: Save Logic
1. [ ] Update tournament model with new title/description
2. [ ] If date/time changed + checkbox 1:
   - Loop through all rounds, update date/time, set status to Scheduled
   - Loop through all matches, update date/time, set status to Scheduled
3. [ ] If checkbox 2 also checked:
   - Also update elements that already have dates
4. [ ] Sync to Firebase (if online)
5. [ ] Show success message

### Model Changes
Add to `TeamTournament` model:
- `scheduledDate` (DateTime?)
- `scheduledTime` (String?)

### Files to Create
- `lib/screens/tournament_settings_screen.dart`

### Files to Modify
- `lib/screens/team_tournament_screen.dart` - Add settings icon
- `lib/screens/live_team_tournament_screen.dart` - Add settings icon
- `lib/models/team_tournament_models.dart` - Add scheduledDate/Time to TeamTournament

### Testing
- [ ] Settings icon only appears for Admin/Editor
- [ ] Can edit title and description
- [ ] Date/time picker works correctly
- [ ] "Apply to all" checkbox cascades to all rounds/matches
- [ ] "Overwrite scheduled" checkbox works as expected
- [ ] Changes sync to Firebase for online tournaments
- [ ] Offline tournaments save locally

---

## Phase 4: Tournament Ending System (USER APPROVED - OPTION C)
**Goal**: Properly end tournaments when all matches are completed

### User Decision: Option C (Hybrid) with Robust Standings

### Current State
- No explicit tournament ending mechanism
- Tournament just sits there after all matches complete

### Approved System: Option C (Hybrid)

#### 4.1 Automatic Detection
When the last match is marked as Finished/Completed:
1. Check if ALL matches in the tournament are done
2. If yes, show notification and "Finalize Tournament" button
3. Handle user mistakes gracefully (undo, re-edit before finalization)

#### 4.2 Tournament Completion Flow
```
When last match finishes:
  → Auto-detect completion
  → Show notification: "All matches complete!"
  → Show "Finalize Tournament" button (Admin/Editor only)
  → Admin clicks → Shows preview of final standings + winner
  → "Are you sure?" confirmation dialog
  → Tournament marked as Completed
  → Celebration screen (optional confetti)
  → Can still view but not edit
```

#### 4.3 User Mistake Handling
- Before finalization: User can still edit any match
- After finalization: Tournament is locked
- "Undo Finalization" button (Admin only) to revert to Active status
- Clear warning before finalizing

#### 4.3 Completion UI Elements

**Final Standings Display:**
```
┌────────────────────────────────────────────────────┐
│  🏆 TOURNAMENT COMPLETE!                           │
├────────────────────────────────────────────────────┤
│                                                    │
│       🥇 1st Place: Team Alpha                     │
│           12 Points | 4W 0L 0D                     │
│                                                    │
│       🥈 2nd Place: Team Beta                      │
│           9 Points | 3W 1L 0D                      │
│                                                    │
│       🥉 3rd Place: Team Gamma                     │
│           6 Points | 2W 2L 0D                      │
│                                                    │
│       4th Place: Team Delta                        │
│           3 Points | 1W 3L 0D                      │
│                                                    │
│  [Share Results]  [View Full Stats]  [Close]       │
└────────────────────────────────────────────────────┘
```

**For Knockout Tournaments:**
```
┌────────────────────────────────────────────────────┐
│  🏆 TOURNAMENT CHAMPION!                           │
├────────────────────────────────────────────────────┤
│                                                    │
│              🏆 WINNER 🏆                          │
│           ═══════════════                          │
│             Team Alpha                             │
│                                                    │
│       🥈 Runner-Up: Team Beta                      │
│       🥉 Third Place: Team Gamma                   │
│                                                    │
│  [Share Results]  [View Bracket]  [Close]          │
└────────────────────────────────────────────────────┘
```

#### 4.4 CRITICAL: Standings Logic for Group+Knockout Tournaments

**Problem**: In group+knockout tournaments, final standings must respect knockout results, NOT just total wins.

**Example Scenario (8 teams, 2 groups):**
- Team A: 3 wins in groups, lost in semi-final (4 total wins)
- Team B: 2 wins in groups, won tournament (5 total wins)
- Team A has fewer total wins but finished 3rd/4th, Team B is 1st

**Solution: Knockout Position Takes Priority**

```
Final Standings Calculation:
1. 🥇 1st Place: Winner of Final match
2. 🥈 2nd Place: Loser of Final match
3. 🥉 3rd Place: Winner of 3rd Place match (if exists) OR higher-ranked semi-final loser
4. 4th Place: Loser of 3rd Place match (if exists) OR lower-ranked semi-final loser
5-8. Remaining teams: Sorted by knockout stage reached, then group performance

Tiebreaker within same knockout stage:
  1. Knockout stage reached (Final > Semi > Quarter > etc.)
  2. Group stage points
  3. Goal difference
  4. Goals scored
```

**For Pure Round Robin:**
- Standard standings: Points > GD > GW > H2H

**For Pure Knockout:**
- Position determined by stage reached
- Winner = 1st, Runner-up = 2nd, etc.

#### 4.5 Model Changes
Add to `TeamTournamentState`:
- `tournamentStatus`: TournamentStatus enum (active, completed, cancelled)
- `completedAt`: DateTime?
- `finalStandings`: List<FinalStanding>? (calculated at completion)

```dart
class FinalStanding {
  final int position;        // 1, 2, 3, 4, ...
  final Team team;
  final String source;       // "knockout_winner", "knockout_runnerup", "group_stage", etc.
  final int totalWins;
  final int totalLosses;
  final int totalPoints;
  final int goalDifference;
}
```

#### 4.6 Status Indicators
- Active tournaments: Normal display
- Completed tournaments: 
  - Banner at top showing winner
  - "COMPLETED" badge
  - Editing disabled (unless Admin uses "Undo Finalization")
  - Can still view all matches and stats

#### 4.7 Implementation Steps
1. [x] Add TournamentStatus enum and fields to model
2. [x] Create completion detection logic (all matches done)
3. [x] Create "Finalize Tournament" button (appears when all matches done)
4. [x] Implement standings calculation service with knockout priority
5. [x] Create completion preview dialog with standings
6. [x] Create winner celebration banner
7. [x] Add "COMPLETED" badge to tournament header
8. [x] Disable editing for completed tournaments
9. [x] Add "Undo Finalization" button (Admin only)
10. [x] Sync completion status to Firebase

### User Decisions Applied
- ✅ **Option C (Hybrid)**: Auto-detect + manual finalization
- ✅ **Celebration**: Optional confetti/animation
- ✅ **Edit Lock**: Fully locked after finalization, with Admin undo option
- ✅ **Standings**: Knockout position takes priority over total wins

---

## Execution Order

1. ✅ **Direct Coding** - Fading messages (DONE)
2. ✅ **Phase 1** - Statistics redesign (DONE)
3. ✅ **Phase 2** - Rename Match History to "All Matches" (DONE)
4. ✅ **Phase 3** - Tournament Settings (DONE)
5. ✅ **Phase 4** - Tournament Ending (COMPLETED)

---

## Style Guidelines
- All colors from `AppTheme`
- All text styles from `AppTheme`
- Use `AppTheme.withOpacity()` for opacity
- Consistent padding/margins using `AppTheme.spacing*` constants
- Follow existing widget patterns

---

## Notes
- No functionality changes to existing features
- Backward compatible with existing tournaments
- All changes sync to Firebase for online tournaments
