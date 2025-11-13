# Phase 5: Match Detail & Scoring - Test Guide

## Overview
This guide provides comprehensive tests for the Match Detail and Scoring functionality implemented in Phase 5.

## Features Implemented
- ✅ Match detail screen with team information
- ✅ Score entry UI with increment/decrement controls
- ✅ Score validation (tennis/padel rules)
- ✅ Match result calculation
- ✅ Automatic standings update
- ✅ Support for all tournament types (Round Robin, Knockout, Group+Knockout)
- ✅ Winner highlighting
- ✅ Match statistics display

---

## Test 1: View Match Details (Read-Only)

### Objective
Verify that match details are displayed correctly for viewers.

### Steps
1. Create a Round Robin tournament with 4 teams
2. Navigate to the tournament screen
3. Go to the "Matches" tab
4. Tap on any match card (as a Viewer role)

### Expected Results
- Match detail screen opens
- Team names and players are displayed
- Status badge shows "SCHEDULED" or "PENDING"
- No edit button is visible (viewer mode)
- Sets section shows empty scores (0-0)
- No save button is visible

---

## Test 2: Edit Match Score (Basic)

### Objective
Test basic score entry functionality.

### Steps
1. Create a Round Robin tournament with 4 teams
2. Navigate to the tournament screen as Admin
3. Go to "Matches" tab
4. Tap on a scheduled match
5. Tap the Edit icon (pencil) in the app bar
6. Enter scores for Set 1:
   - Home: 6 (tap + button 6 times)
   - Away: 4 (tap + button 4 times)
7. Enter scores for Set 2:
   - Home: 6
   - Away: 3
8. Tap "Save Result"

### Expected Results
- Edit mode activates with +/- buttons visible
- Scores increment/decrement correctly
- Save button appears at bottom
- After saving:
  - Success dialog appears
  - Match status changes to "COMPLETED"
  - Winner is highlighted with trophy icon
  - Set scores are displayed: "6-4, 6-3"
  - Match statistics show: Sets Won 2-0, Total Games 12-7
  - Standings table updates automatically

---

## Test 3: Score Validation - Invalid Scores

### Objective
Verify that invalid scores are rejected.

### Test 3a: Insufficient Games
**Steps:**
1. Open match detail in edit mode
2. Enter Set 1: Home 3, Away 2
3. Tap "Save Result"

**Expected:** Error dialog: "At least one team must win 4+ games"

### Test 3b: Invalid Win Margin
**Steps:**
1. Open match detail in edit mode
2. Enter Set 1: Home 6, Away 5
3. Tap "Save Result"

**Expected:** Error dialog: "Winner needs 6+ games with 2+ difference or 7-6"

### Test 3c: Empty Scores
**Steps:**
1. Open match detail in edit mode
2. Leave all scores at 0
3. Tap "Save Result"

**Expected:** Error dialog: "Please enter scores for at least one set"

---

## Test 4: Valid Score Scenarios

### Objective
Test various valid score combinations.

### Test 4a: Standard Win (6-4, 6-3)
- Set 1: 6-4 (Home wins)
- Set 2: 6-3 (Home wins)
- **Expected:** Home team wins 2-0

### Test 4b: Tiebreak Win (7-6, 6-4)
- Set 1: 7-6 (Home wins with tiebreak)
- Set 2: 6-4 (Home wins)
- **Expected:** Home team wins 2-0

### Test 4c: Split Sets (6-4, 3-6, 6-2)
- Set 1: 6-4 (Home wins)
- Set 2: 3-6 (Away wins)
- Set 3: 6-2 (Home wins)
- **Expected:** Home team wins 2-1

### Test 4d: Away Team Wins (2-6, 4-6)
- Set 1: 2-6 (Away wins)
- Set 2: 4-6 (Away wins)
- **Expected:** Away team wins 2-0

---

## Test 5: Standings Update

### Objective
Verify that standings are recalculated after match completion.

### Steps
1. Create Round Robin tournament with 4 teams
2. Complete Match 1: Team A vs Team B (6-4, 6-3)
3. Go to "Standings" tab
4. Verify Team A standings:
   - Matches Played: 1
   - Wins: 1
   - Losses: 0
   - Games Won: 12
   - Games Lost: 7
   - Goal Difference: +5
   - Points: 3
5. Verify Team B standings:
   - Matches Played: 1
   - Wins: 0
   - Losses: 1
   - Games Won: 7
   - Games Lost: 12
   - Goal Difference: -5
   - Points: 0

### Expected Results
- Standings update immediately after match save
- All statistics are calculated correctly
- Teams are ranked by points, then games won, then goal difference

---

## Test 6: Knockout Tournament Scoring

### Objective
Test match scoring in knockout tournaments.

### Steps
1. Create Knockout tournament with 8 teams
2. Navigate to "Matches" tab
3. Complete a Quarter-Final match: Team A vs Team B (6-4, 6-2)
4. Go to "Bracket" tab

### Expected Results
- Match shows as completed in bracket
- Winner (Team A) is highlighted in green
- Score shows "2-0" next to Team A
- Semi-Final match now shows Team A as participant
- Match status updates from "PENDING" to "SCHEDULED"

---

## Test 7: Group + Knockout Scoring

### Objective
Test scoring in group stage of Group+Knockout tournament.

### Steps
1. Create Group+Knockout tournament with 8 teams (2 groups of 4)
2. Navigate to "Matches" tab
3. Complete a match in Group A: Team A1 vs Team A2 (6-3, 6-4)
4. Go to "Standings" tab
5. Select "Group A" tab

### Expected Results
- Group A standings show updated stats
- Team A1 has 3 points, Team A2 has 0 points
- Other groups remain unaffected
- Knockout bracket remains empty until group stage completes

---

## Test 8: Edit Existing Match Result

### Objective
Verify that completed matches can be edited (if needed).

### Steps
1. Complete a match with score 6-4, 6-3
2. Close and reopen the match detail screen
3. Tap Edit icon
4. Change Set 1 score to 6-2
5. Save result

### Expected Results
- Previous scores are loaded correctly
- Scores can be modified
- New result saves successfully
- Standings recalculate with new scores
- Match statistics update

---

## Test 9: Cancel Edit Mode

### Objective
Test canceling score entry without saving.

### Steps
1. Open match detail in edit mode
2. Enter scores: Set 1 (6-4), Set 2 (6-3)
3. Tap the X (close) icon in app bar
4. Verify scores reset to original values

### Expected Results
- Edit mode exits
- Changes are discarded
- Original scores remain unchanged
- No save occurs

---

## Test 10: BYE Match Handling

### Objective
Verify BYE matches are handled correctly.

### Steps
1. Create Knockout tournament with 7 teams (creates 1 BYE)
2. Navigate to "Matches" tab
3. Tap on the BYE match

### Expected Results
- Match detail shows "BYE" message
- Shows "{Team Name} advances automatically"
- No edit button available
- No score entry UI
- Match is marked as completed

---

## Test 11: Pending Match Handling

### Objective
Test matches waiting for previous results.

### Steps
1. Create Knockout tournament with 8 teams
2. Navigate to "Bracket" tab
3. Tap on a Semi-Final match (before Quarter-Finals are complete)

### Expected Results
- Match detail shows "Match Pending" message
- Shows "Waiting for previous matches to complete"
- No edit button available
- Teams show as "TBD"

---

## Test 12: Multiple Matches in Sequence

### Objective
Test completing multiple matches and verify standings.

### Steps
1. Create Round Robin tournament with 4 teams (6 total matches)
2. Complete all 6 matches with various scores
3. Verify standings after each match

### Expected Results
- Each match completion updates standings
- Final standings show correct totals
- Tie-breakers work correctly (points → games won → goal diff)
- All matches show as completed

---

## Test 13: UI Responsiveness

### Objective
Verify UI updates and visual feedback.

### Steps
1. Open match detail in edit mode
2. Tap increment buttons rapidly
3. Observe score updates
4. Tap Save Result
5. Observe loading indicator

### Expected Results
- Scores update immediately on button tap
- No lag or freezing
- Save button shows loading spinner during save
- Success dialog appears after save completes
- Screen navigates back automatically

---

## Test 14: Winner Highlighting

### Objective
Verify winner is visually highlighted.

### Steps
1. Complete a match: Team A wins 6-4, 6-3
2. View completed match detail

### Expected Results
- Team A card has teal border and background
- Trophy icon appears above Team A name
- Team A name is bold
- Set scores show Team A's games in teal
- Match statistics show Team A as winner

---

## Test 15: Score Decrement

### Objective
Test score decrement functionality.

### Steps
1. Open match in edit mode
2. Increment Home score to 6
3. Tap decrement button 2 times
4. Verify score is now 4
5. Try to decrement below 0

### Expected Results
- Decrement button works correctly
- Score decreases by 1 each tap
- Decrement button is disabled when score is 0
- Cannot go below 0

---

## Test 16: Match Statistics Display

### Objective
Verify match statistics are calculated and displayed correctly.

### Steps
1. Complete match with scores: 6-4, 3-6, 7-6
2. View match statistics section

### Expected Results
- Sets Won: 2-1
- Total Games: 16-16 (or actual total)
- Winner clearly displayed
- All stats match the entered scores

---

## Test 17: Role-Based Permissions

### Objective
Test that only Admin/Editor can edit scores.

### Test 17a: Admin Role
**Steps:** Open tournament as Admin → Can edit matches
**Expected:** Edit button visible, can save scores

### Test 17b: Editor Role
**Steps:** Open tournament as Editor → Can edit matches
**Expected:** Edit button visible, can save scores

### Test 17c: Viewer Role
**Steps:** Open tournament as Viewer → Cannot edit
**Expected:** No edit button, read-only view

---

## Test 18: Navigation Flow

### Objective
Test navigation between screens.

### Steps
1. From tournament screen → Tap match card
2. Match detail opens
3. Edit and save score
4. Success dialog appears
5. Tap OK

### Expected Results
- Navigates to match detail correctly
- After save, dialog shows success
- After OK, returns to tournament screen
- Tournament screen shows updated match status

---

## Test 19: Error Handling

### Objective
Test error scenarios.

### Test 19a: Invalid Score Combination
**Steps:** Enter Set 1: 8-6, Set 2: 6-4
**Expected:** Error dialog with clear message

### Test 19b: Partial Set Entry
**Steps:** Enter Set 1: 6-4, Set 2: 0-0, Set 3: 6-3
**Expected:** Accepts partial entry, calculates based on played sets

---

## Test 20: Integration Test - Full Tournament Flow

### Objective
Complete a full tournament from creation to finish.

### Steps
1. Create Round Robin tournament with 4 teams
2. Complete all 6 matches:
   - Match 1: Team A vs B (6-4, 6-3)
   - Match 2: Team C vs D (6-2, 6-4)
   - Match 3: Team A vs C (6-1, 6-2)
   - Match 4: Team B vs D (6-4, 3-6, 6-4)
   - Match 5: Team A vs D (6-3, 6-2)
   - Match 6: Team B vs C (6-4, 6-4)
3. Check final standings

### Expected Results
- All matches complete successfully
- Standings show correct rankings
- Team A likely first (3 wins)
- All statistics accurate
- No errors or crashes

---

## Performance Tests

### Test P1: Large Tournament
- Create tournament with 16 teams (120 matches in Round Robin)
- Complete 10 matches
- Verify performance remains smooth

### Test P2: Rapid Score Entry
- Enter scores very quickly
- Verify no UI lag or freezing
- All scores save correctly

---

## Edge Cases

### Test E1: Same Score All Sets
- Enter 6-4 for all sets
- Verify winner determined correctly

### Test E2: Maximum Games
- Enter 7-6 for all sets
- Verify tiebreak handling

### Test E3: Minimum Valid Score
- Enter 6-0, 6-0
- Verify accepted as valid

---

## Summary Checklist

- [ ] Match detail screen displays correctly
- [ ] Score entry UI works (increment/decrement)
- [ ] Score validation prevents invalid scores
- [ ] Valid scores are accepted
- [ ] Match result calculates correctly
- [ ] Standings update automatically
- [ ] Winner is highlighted properly
- [ ] Match statistics are accurate
- [ ] BYE matches handled correctly
- [ ] Pending matches handled correctly
- [ ] Role-based permissions work
- [ ] Navigation flow is smooth
- [ ] Error messages are clear
- [ ] UI is responsive
- [ ] All tournament types supported

---

## Known Issues
- None identified in Phase 5 implementation

## Next Steps
- Phase 6: Online/Offline functionality with Firebase
- Phase 7: Tournament history and analytics
- Phase 8: Final polish and testing
