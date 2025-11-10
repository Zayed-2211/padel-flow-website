# Team Tournament Feature - Development Plan

## Overview

Add Team Tournament management to existing padel app using Firestore real-time sync. Teams are fixed (same 2 players), matches are best-of-3 sets, points-based standings. Admin creates tournament with 8-character unique ID, can enable online mode with viewer/editor access control via password.

***

## Firestore Data Structure

### Collection: `team_tournaments`

Each tournament is a single document with nested maps/arrays for scalability and real-time sync efficiency.

**Document ID:** 8-character code (alphanumeric + symbols)

**Document Structure:**

```javascript
{
  // Tournament metadata
  tournamentId: "aB3$xY9z",
  tournamentName: "Summer Padel League 2025",
  description: "Annual championship tournament",
  createdBy: "admin_user_id",
  createdAt: timestamp,
  status: "setup" | "ongoing" | "completed",
  
  // Settings
  settings: {
    matchMode: "single" | "double", // single = 1 match per pairing, double = 2 matches (both courts)
    pointsForWin: 3,
    pointsForDraw: 1,
    pointsForLoss: 0,
    setsToWin: 2,
    gamesPerSet: 6,
    deuceEnabled: true
  },
  
  // Access control
  access: {
    isOnline: true,
    allowEditors: true,
    editorPassword: "encrypted_hash", // null if no editors allowed
    adminUid: "creator_firebase_uid"
  },
  
  // Teams (array of maps)
  teams: [
    {
      teamId: "t1",
      teamNumber: 1,
      teamName: "Diaa + Bassem",
      player1Name: "Diaa",
      player2Name: "Bassem",
      notes: ""
    },
    // ... more teams
  ],
  
  // Locations (array)
  locations: [
    { locationId: "l1", locationName: "Corniche Court" },
    { locationId: "l2", locationName: "School Court" }
  ],
  
  // Matches (array of maps)
  matches: [
    {
      matchId: "m1",
      matchNumber: 1,
      roundNumber: 1,
      homeTeamId: "t1",
      awayTeamId: "t2",
      matchType: "first" | "second", // for double mode (first = court 1, second = court 2)
      locationId: "l1",
      matchDate: timestamp,
      matchTime: "18:00",
      status: "scheduled" | "in_progress" | "completed",
      set1: { home: 6, away: 4 },
      set2: { home: 5, away: 7 },
      set3: { home: 6, away: 3 },
      winnerTeamId: "t1",
      setsWon: { home: 2, away: 1 },
      notes: ""
    },
    // ... more matches
  ],
  
  // Standings (array, recalculated on match updates)
  standings: [
    {
      teamId: "t1",
      position: 1,
      matchesPlayed: 8,
      matchesWon: 5,
      matchesDrawn: 0,
      matchesLost: 3,
      setsWon: 12,
      setsLost: 8,
      setDifference: 4,
      gamesWon: 82,
      gamesLost: 71,
      gameDifference: 11,
      points: 15,
      form: ["W", "W", "L", "W", "L"] // last 5 results
    },
    // ... more standings
  ],
  
  // Head-to-head records (map of maps)
  headToHead: {
    "t1_t2": {
      team1Wins: 1,
      team2Wins: 1,
      draws: 0,
      team1SetsWon: 3,
      team2SetsWon: 4,
      team1GamesWon: 25,
      team2GamesWon: 28
    },
    // ... more h2h pairings
  },
  
  // Tournament stats (auto-calculated)
  stats: {
    totalMatches: 66,
    completedMatches: 12,
    totalRounds: 11,
    currentRound: 3,
    completionPercentage: 18.2
  }
}
```

**Why Single Document:**

- Matches mixer tournament structure (one doc per tournament)
- Atomic updates prevent race conditions
- Real-time listeners more efficient (one snapshot)
- Easier data consistency across nested relationships
- Simpler offline sync handling

**Size Considerations:**

- Max document size: 1MB
- 50 teams × 2 matches each × ~500 bytes = ~50KB for matches
- Well within limits even for large tournaments

***

## Screens \& Features

### Screen 1: Tournament Creation Flow

**Step 1 - Basic Info:**

- Tournament Name (text input)
- Description (textarea)
- Match Mode (toggle: "Play once" vs "Play on both courts")
- Online Mode (checkbox)
    - If checked: Show "Allow Editors" checkbox
    - If "Allow Editors" checked: Show "Editor Password" input field

**Step 2 - Teams:**

- Number of teams (number input: 2-50)
- Dynamic form for each team:
    - Team Name (text)
    - Player 1 Name (text)
    - Player 2 Name (text)
    - Notes (optional)

**Step 3 - Locations:**

- Add location button
- Location name inputs (minimum 1 required)

**Step 4 - Generation:**

- System generates 8-char unique ID
- Creates round-robin schedule using Circle Method algorithm
- Distributes matches across rounds
- Rotates locations
- Saves to Firestore
- Shows shareable code + password (if applicable)

**Validation:**

- All team names unique
- All player fields filled
- At least 1 location
- Password minimum 6 characters if editors enabled

***

### Screen 2: Join Tournament

**Input Fields:**

- Tournament Code (8-char, required)
- Editor Password (optional)

**Flow:**

1. User enters code
2. App queries Firestore for document
3. If not found: "Tournament not found"
4. If found + no password entered: Open as viewer (read-only)
5. If found + password entered: Validate against `access.editorPassword`
    - Valid: Open as editor (full edit)
    - Invalid: "Wrong password, opening as viewer"

**Access stored locally:**

- Save access level (viewer/editor/admin) to device
- Persist for quick re-entry

***

### Screen 3: Tournament Dashboard

**Top Section:**

- Tournament name + description
- Tournament code (tap to copy)
- User role badge (Admin/Editor/Viewer)
- Completion progress bar

**Navigation Cards:**

- Standings
- Matches by Round
- All Matches
- Team Details
- Summary Matrix
- Statistics
- Settings (admin/editor only)

**Real-time Indicators:**

- Live update badge when changes occur
- "X is editing Match Y" presence indicator (optional)

***

### Screen 4: Standings Table

**Display:**

- Sortable table with columns: Pos, Team, P, W, D, L, SW, SL, SD, GW, GL, GD, Pts
- Top 3 highlighted with different colors
- Tap team → Team Detail screen

**Real-time Updates:**

- Listen to `standings` array
- Animate position changes
- Show diff indicators (+2 positions, etc.)

**Editor Actions:**

- None (standings are auto-calculated)

***

### Screen 5: Rounds View (Primary Match Entry Screen)

**Layout:**

- Round selector at top (dropdown or swipe navigation)
- List of matches in round
- Each match shows:
    - Match number badge
    - Location (tap to edit if editor)
    - Date/Time (tap to edit if editor)
    - Team 1 name
    - Team 2 name
    - Set scores (tap to edit if editor)
    - Status badge (scheduled/completed)

**Editor Interaction (Critical Feature):**

**Quick Edit Mode:**

- Tap any match → Opens floating bottom sheet (not full screen)
- Bottom sheet shows:
    - Team names (read-only)
    - Set 1: Home [number input] - [number input] Away
    - Set 2: Home [number input] - [number input] Away
    - Set 3: (appears if 1-1 in sets) Home [number input] - [number input] Away
    - Buttons: "Save", "Cancel"
    - Location/Date/Time quick edit buttons

**Save Behavior:**

- "Save" button:
    - Validates set scores (6-4, 7-5, 7-6 only)
    - Updates match in Firestore
    - Triggers cloud function or client-side recalculation of standings
    - Closes bottom sheet
    - User can immediately tap another match

**Auto-Detection of Completion:**

- When 2 sets have clear winners (one team wins 2 sets), mark status as "completed"
- Calculate winner automatically
- Update standings in real-time

**Bulk Editing:**

- Can edit multiple matches in sequence without navigating away
- Changes sync instantly to all connected devices

***

### Screen 6: Match Detail (Full View)

**Access:** Tap match number badge OR "View Details" from quick edit

**Display:**

- Full match info header (match \#, round, location, date, time)
- Team sections with player names
- Set-by-set score entry (larger, more detailed than quick edit)
- Game-by-game breakdown (optional expansion)
- Match notes (editor can add)
- Match history (if double mode, show link to corresponding match)

**Editor Actions:**

- Edit any field
- Add notes
- Change status manually if needed
- Delete match (admin only, with confirmation)

**Validation:**

- Same as quick edit
- Real-time error highlighting for invalid scores

***

### Screen 7: All Matches View

**Filters:**

- By Team (dropdown)
- By Location (dropdown)
- By Status (All/Scheduled/Completed)
- By Date Range

**Display:**

- Grouped by selected filter
- Compact cards with key info
- Tap to open Match Detail

**Editor Actions:**

- Can filter, then bulk edit using floating sheet method

***

### Screen 8: Team Detail

**Sections:**

- Team header (name, players, position)
- Overall stats (matches, wins, sets, games, points, %)
- Form guide (last 5 with W/L badges)
- All matches list (past \& upcoming)
- Head-to-head vs each opponent (expandable)

**Real-time:**

- Stats update when any match involving this team updates
- Form guide animates on changes

**Editor Actions:**

- Can tap match in list → Quick edit from here too

***

### Screen 9: Team-Specific Match Sheet

**Layout (Matches screenshot format):**

- Team name as header
- Table: R. No | Match Data | Teams | SET 1 | SET 2 | SET 3 | Result | Note
- Two rows per match (opponent, then team)
- Shows all matches for selected team

**Editor Actions:**

- Tap row → Quick edit bottom sheet
- Inline editing of notes

***

### Screen 10: Summary Matrix

**Grid Display:**

- Teams on both axes
- Cells show match number(s) where teams play
- Color coding:
    - Green: Completed
    - Yellow: In progress
    - Gray: Scheduled
- Diagonal: Blacked out (same team)

**Interaction:**

- Tap cell → Shows match(es) between those teams
- If double mode: Shows both matches in a mini-list
- Can quick-edit from here

***

### Screen 11: Statistics Dashboard

**Sections:**

- Tournament overview (completion %, avg games/set, etc.)
- Team rankings (sortable by different metrics)
- Records (biggest win, longest streak, etc.)
- Performance trends (chart showing top 5 teams' points progression)

**Real-time:**

- Charts update as matches complete
- Records recalculate automatically

***

### Screen 12: Settings (Admin/Editor Only)

**Editable:**

- Tournament name \& description
- Add/remove teams (with cascade delete warning)
- Add/remove locations
- Edit match dates/times in bulk
- Change access settings (enable/disable online, change password)
- Manual standings adjustment (admin only, emergency use)

**Actions:**

- "Recalculate All" button (forces standings refresh)
- "Delete Tournament" (admin only, confirmation required)

***

## Real-Time Sync Architecture

### Firestore Listeners

**On Tournament Screen Load:**

```dart
StreamBuilder<DocumentSnapshot>(
  stream: FirebaseFirestore.instance
    .collection('team_tournaments')
    .doc(tournamentId)
    .snapshots(),
  builder: (context, snapshot) {
    // Rebuild UI on any document change
  }
)
```

**Specific Field Listeners:**

- Standings screen: Listen to `standings` array
- Matches screen: Listen to `matches` array filtered by round
- Team detail: Listen to full doc, extract team-specific data


### Update Pattern

**When Editor Saves Match:**

1. Validate scores client-side
2. Update `matches` array element in Firestore (array update)
3. Recalculate standings client-side OR trigger cloud function
4. Update `standings` array in same transaction
5. Update `headToHead` map if needed
6. Update `stats` object

**Firestore Transaction Example:**

```dart
await FirebaseFirestore.instance.runTransaction((transaction) async {
  // Read current doc
  final docRef = FirebaseFirestore.instance.collection('team_tournaments').doc(tournamentId);
  final snapshot = await transaction.get(docRef);
  final data = snapshot.data()!;
  
  // Modify matches array
  List matches = data['matches'];
  matches[matchIndex] = updatedMatch;
  
  // Recalculate standings
  List standings = calculateStandings(matches, data['teams']);
  
  // Write back
  transaction.update(docRef, {
    'matches': matches,
    'standings': standings,
    'stats.completedMatches': completedCount,
  });
});
```


### Conflict Resolution

- Last write wins (Firestore default)
- Optimistic updates with rollback on error
- Show warning if editing match someone else just edited

***

## Calculation Logic

### Standings Recalculation (Client-Side)

**Triggered:** After any match status changes to "completed" or scores edited

**Algorithm:**

1. Initialize standings array with zero stats for each team
2. Loop through all completed matches:
    - Determine winner (team with 2+ sets won)
    - Increment matches played for both teams
    - Increment matches won/lost
    - Add sets won/lost for both teams
    - Add games won/lost from all sets
    - Award points to winner
3. Calculate differences (set diff, game diff)
4. Sort by: Points DESC → Set Diff DESC → Game Diff DESC → Games Won DESC
5. Assign positions 1 to N
6. Update form guide (append result to team's last 5, keep only last 5)
7. Return updated standings array

### Head-to-Head Updates

**Triggered:** When match between Team A and Team B completes

**Logic:**

- Find or create `headToHead["teamA_teamB"]` entry
- Increment winner's wins
- Add sets/games to respective team totals
- Used for tiebreakers if needed


### Validation Rules

**Set Score Validation:**

```javascript
function isValidSetScore(homeScore, awayScore) {
  const diff = Math.abs(homeScore - awayScore);
  
  // Standard win: 6-0 to 6-4
  if ((homeScore === 6 && awayScore <= 4) || (awayScore === 6 && homeScore <= 4)) return true;
  
  // Deuce win: 7-5
  if ((homeScore === 7 && awayScore === 5) || (awayScore === 7 && homeScore === 5)) return true;
  
  // Tiebreak: 7-6
  if ((homeScore === 7 && awayScore === 6) || (awayScore === 7 && homeScore === 6)) return true;
  
  return false;
}
```

**Match Winner Detection:**

```javascript
function getMatchWinner(set1, set2, set3) {
  let homeSets = 0, awaySets = 0;
  
  if (set1.home > set1.away) homeSets++; else awaySets++;
  if (set2.home > set2.away) homeSets++; else awaySets++;
  if (set3 && (set3.home > 0 || set3.away > 0)) {
    if (set3.home > set3.away) homeSets++; else awaySets++;
  }
  
  if (homeSets >= 2) return 'home';
  if (awaySets >= 2) return 'away';
  return null; // Not complete
}
```


***

## Schedule Generation Algorithm

### Round-Robin (Circle Method)

**For N teams, single mode (1 match per pairing):**

- Total matches = N × (N-1) / 2
- Total rounds = N-1 (for even N) or N (for odd N, with byes)

**For N teams, double mode (2 matches per pairing):**

- Total matches = N × (N-1)
- Total rounds = 2 × (N-1)
- First half rounds: First match per pairing
- Second half rounds: Second match per pairing (court swap)

**Implementation:**

1. Fix team 1 in position
2. Rotate teams 2-N clockwise each round
3. Generate pairings for each round
4. For double mode: Repeat rounds with swapped home/away designation
5. Assign sequential match numbers 1 to M
6. Rotate location assignments
7. Set default dates (e.g., weekly starting from creation date)

**Example Output for 6 teams, double mode:**

```
Round 1: T1-T2, T3-T4, T5-T6 (matches 1, 2, 3)
Round 2: T1-T3, T4-T5, T6-T2 (matches 4, 5, 6)
Round 3: T1-T4, T5-T6, T2-T3 (matches 7, 8, 9)
...
Round 6: (First leg complete, all pairs played once)
Round 7: T2-T1, T4-T3, T6-T5 (matches 16, 17, 18 - reversed)
...
Round 10: (All done, each pair played twice)
```


***

## UI/UX Requirements

**Use Existing App Styles:**

- Match color scheme, typography, button styles from mixer tournament screens
- Reuse components: team cards, match cards, stat displays
- Maintain consistent navigation patterns

**Responsive Design:**

- All text uses scalable fonts (sp units)
- Use `Flexible`, `Expanded`, `LayoutBuilder` for dynamic sizing
- Preferably no hardcoded pixel values
- Prevent overflow with `SingleChildScrollView`, `ListView.builder`
- Clamp text with `maxLines` + `overflow: TextOverflow.ellipsis`


***

## Development Phases

### Phase 1: Data Structure \& Tournament Creation

**Tasks:**

- Create `team_tournaments` collection structure
- Build 8-character ID generator with uniqueness check
- Implement Tournament Creation flow (3 steps)
- Add online mode toggle + password encryption logic
- Build round-robin schedule generation algorithm
- Save complete tournament document to Firestore
- Create shareable code display screen

**Tests:**

- Create tournaments with 4, 6, 8, 12 teams
- Verify single vs double mode generates correct match counts
- Test online mode with/without editor password
- Confirm unique IDs generated
- Validate all data saved correctly to Firestore

***

### Phase 2: Join \& Access Control

**Tasks:**

- Build Join Tournament screen (code + password input)
- Implement document retrieval by code
- Add password validation (hash comparison)
- Set user access level (admin/editor/viewer)
- Store access level locally (SharedPreferences)
- Build Dashboard screen with role-based UI
- Implement real-time listener setup on join

**Tests:**

- Join with valid/invalid codes
- Join with/without password (verify correct access level)
- Test viewer mode (read-only, no edit buttons)
- Test editor mode (edit buttons visible)
- Verify admin sees all controls

***

### Phase 3: Standings \& Real-Time Sync

**Tasks:**

- Build Standings screen with StreamBuilder
- Implement standings calculation logic (client-side)
- Create recalculation function (triggered on match updates)
- Add sorting with tiebreakers
- Build position change animations
- Test real-time updates across multiple devices
- Add head-to-head calculation

**Tests:**

- Manually edit standings data in Firestore, verify screen updates instantly
- Enter match results, confirm standings recalculate correctly
- Test tiebreaker scenarios (equal points)
- Connect 3 devices, verify all see same data in real-time

***

### Phase 4: Quick Edit Match System

**Tasks:**

- Build Rounds View screen with round selector
- Create floating bottom sheet for quick match edit
- Implement set score input fields (number pickers or text inputs)
- Add set score validation with real-time error display
- Build auto-winner detection logic
- Create save function that updates Firestore + recalculates standings
- Add location/date/time quick edit
- Implement "tap next match" flow for bulk editing

**Tests:**

- Edit multiple matches in sequence without closing screen
- Enter invalid scores, verify error messages
- Enter valid scores, verify standings update immediately
- Test on second device, confirm changes appear in <1 second
- Test Set 3 conditional appearance (only if 1-1)

***

### Phase 5: Match Detail \& Full Editing

**Tasks:**

- Build Match Detail full screen
- Add comprehensive score entry with larger inputs
- Implement notes field (editor can add)
- Add status override (admin only)
- Build match deletion (admin only, with confirmation)
- Link to related match in double mode
- Add edit history log (optional)

**Tests:**

- Edit all fields, verify Firestore updates
- Add notes, confirm visible to all users
- Delete match (admin), verify cascade updates to standings
- Test editor cannot delete, only admin can

***

### Phase 6: Team Views \& Details

**Tasks:**

- Build Team Detail screen with stats sections
- Implement match history for team
- Create form guide (last 5 with animation)
- Build head-to-head expandable sections
- Add team-specific match sheet view (two-row layout per match)
- Link to quick edit from team screens

**Tests:**

- Navigate to team details, verify all stats correct
- Enter match result for team, confirm detail screen updates
- Check head-to-head accuracy
- Test form guide updates with new results

***

### Phase 7: Summary Matrix \& Round Views

**Tasks:**

- Build Summary Matrix grid UI
- Implement color coding by status
- Add tap interaction to view match(es) in cell
- Build Round View screen (matches grouped by round)
- Add round navigation (swipe or dropdown)

**Tests:**

- Tap cells in matrix, verify correct matches shown
- Update match status, confirm color changes in matrix
- Navigate rounds, verify correct matches displayed
- Test with 6, 10, 12 team tournaments

***

### Phase 8: All Matches \& Filtering

**Tasks:**

- Build All Matches screen
- Implement filters (team, location, status, date)
- Add search functionality
- Link to quick edit from filtered results

**Tests:**

- Apply various filters, verify correct matches shown
- Combine filters, test accuracy
- Search by team name, confirm results

***

### Phase 9: Statistics \& Analytics

**Tasks:**

- Build Statistics Dashboard
- Implement tournament overview stats
- Create team performance comparisons
- Add records tracking (biggest win, streaks)
- Build simple charts (points progression for top 5)
- Calculate on-the-fly from match data

**Tests:**

- Verify all stats calculate correctly
- Enter new results, confirm stats update
- Check records accuracy

***

### Phase 10: Settings \& Admin Controls

**Tasks:**

- Build Settings screen (admin/editor only)
- Add tournament name/description edit
- Implement bulk date/time editor
- Add team add/remove with cascade handling
- Add location management
- Create access control editor (password change, enable/disable online)
- Build "Recalculate All" function
- Add delete tournament (admin only)

**Tests:**

- Edit various settings, verify Firestore updates
- Change password, test with new password on second device
- Disable online mode, verify new joins blocked
- Delete tournament, confirm removed from Firestore

***

### Phase 11: Edge Cases \& Polish

**Tasks:**

- Add loading states for all async operations
- Implement error handling with user-friendly messages
- Add offline support (cache + queue writes)
- Build conflict detection for simultaneous edits
- Add undo for accidental edits (5-second snackbar)
- Implement data export (PDF/CSV)
- Add share functionality (code + password)
- Create onboarding tutorial
- Performance optimization (pagination for large match lists)
- Final responsive testing on all screen sizes

**Tests:**

- Test offline mode (airplane mode), verify queued writes sync when online
- Simultaneous edits from 2 devices, check conflict handling
- Test undo functionality
- Export data, verify completeness
- Stress test with 50-team tournament

***

## Example Workflows

### Example 1: Admin Creates 8-Team Tournament (Double Mode)

**Admin Actions:**

1. Opens app → "Create Team Tournament"
2. Enters:
    - Name: "Winter Championship"
    - Description: "Season finale tournament"
    - Match Mode: Toggle to "Play on both courts" (double)
    - Online Mode: ✓ Checked
    - Allow Editors: ✓ Checked
    - Editor Password: "edit2025"
3. Clicks Next → Teams screen
4. Sets teams = 8
5. Enters 8 team names + player names
6. Clicks Next → Locations screen
7. Adds "Court A" and "Court B"
8. Clicks "Generate Tournament"

**System Processing:**

- Generates ID: "xK9\#mP4q"
- Creates 56 matches (8×7=56 for double mode)
- Distributes across 14 rounds (7 rounds × 2)
- Rotates locations between Court A and B
- Sets default dates (weekly, starting today)
- Saves to Firestore: `team_tournaments/xK9#mP4q`
- Shows success screen: "Code: xK9\#mP4q, Password: edit2025"

**Admin shares:** "Code: xK9\#mP4q, Password: edit2025"

***

### Example 2: Editor Joins \& Updates Multiple Matches

**Editor Actions:**

1. Opens app → "Join Tournament"
2. Enters:
    - Code: "xK9\#mP4q"
    - Password: "edit2025"
3. App validates → Opens as Editor
4. Goes to Dashboard → "Matches by Round"
5. Selects Round 1
6. Sees 4 matches (8 teams = 4 matches per round)
7. Taps Match 1 → Floating sheet opens
8. Enters:
    - Set 1: 6 - 4
    - Set 2: 6 - 3
9. Clicks "Save" → Sheet closes
10. Immediately taps Match 2 → Sheet opens again
11. Enters:
    - Set 1: 6 - 2
    - Set 2: 5 - 7
    - Set 3: (appears) 7 - 5
12. Clicks "Save"
13. Taps Match 3, enters scores, saves
14. Exits screen

**System Processing:**

- Each save triggers Firestore update
- Standings recalculate after each match
- All connected viewers see updates in real-time (< 1 sec delay)
- Match statuses change to "completed"
- Team stats update (wins, sets, games, points)

**Viewer on another device:**

- Sees standings update live
- Sees match scores appear in real-time
- Cannot tap to edit (no edit buttons visible)

***

### Example 3: Standings After Round 1 (8 Teams)

**Scenario:** 4 matches completed in Round 1

**Results:**

- Match 1: Team 1 beat Team 2 (2-0 in sets, 12-7 in games)
- Match 2: Team 3 beat Team 4 (2-1 in sets, 18-15 in games)
- Match 3: Team 5 beat Team 6 (2-0 in sets, 12-5 in games)
- Match 4: Team 7 beat Team 8 (2-1 in sets, 19-16 in games)

**Standings Table Output:**

```
Pos | Team    | P | W | D | L | SW | SL | SD | GW | GL | GD  | Pts
1   | Team 5  | 1 | 1 | 0 | 0 | 2  | 0  | +2 | 12 | 5  | +7  | 3
2   | Team 1  | 1 | 1 | 0 | 0 | 2  | 0  | +2 | 12 | 7  | +5  | 3
3   | Team 7  | 1 | 1 | 0 | 0 | 2  | 1  | +1 | 19 | 16 | +3  | 3
4   | Team 3  | 1 | 1 | 0 | 0 | 2  | 1  | +1 | 18 | 15 | +3  | 3
5   | Team 4  | 1 | 0 | 0 | 1 | 1  | 2  | -1 | 15 | 18 | -3  | 0
6   | Team 8  | 1 | 0 | 0 | 1 | 1  | 2  | -1 | 16 | 19 | -3  | 0
7   | Team 2  | 1 | 0 | 0 | 1 | 0  | 2  | -2 | 7  | 12 | -5  | 0
8   | Team 6  | 1 | 0 | 0 | 1 | 0  | 2  | -2 | 5  | 12 | -7  | 0
```

**Tiebreaker Applied:**

- Teams 1 \& 5 tied on points (3) and set diff (+2)
- Team 5 ranked higher due to better game diff (+7 vs +5)
- Teams 3 \& 7 tied on points (3) and set diff (+1)
- Team 7 ranked higher due to more games won (19 vs 18)

***

### Example 4: Quick Edit Validation Error

**Editor Action:**

1. Opens Match 5 quick edit
2. Enters:
    - Set 1: 6 - 6
3. Taps "Save"

**System Response:**

- Shows error: "Invalid score. Set cannot end 6-6. Must go to tiebreak (7-6)."
- Highlights Set 1 input in red
- Does not save
- Editor corrects to 7-6, saves successfully

***

### Example 5: Real-Time Sync Across 3 Devices

**Setup:**

- Device A: Admin (online)
- Device B: Editor (online)
- Device C: Viewer (online)

**Sequence:**

1. Admin (A) opens Round 2
2. Editor (B) opens Standings screen
3. Viewer (C) opens Team Detail for Team 1

**Admin (A) enters Match 5 result:**

- Team 1 vs Team 3
- Scores: 6-4, 3-6, 6-2
- Winner: Team 1
- Saves

**What Each Device Sees:**

**Device B (Editor on Standings):**

- Within 1 second: Team 1 moves from position 2 to 1
- Points update: 3 → 6
- Matches played: 1 → 2
- Animation shows position change with green arrow

**Device C (Viewer on Team 1 Detail):**

- Within 1 second: Matches played updates to 2
- Match history adds new row: "Match 5, vs Team 3, W, 2-1"
- Form guide updates: [W] → [W, W]
- Overall stats recalculate

**Device A (Admin on Rounds):**

- Match 5 status changes to "completed"
- Score displays: 6-4, 3-6, 6-2
- Green checkmark appears

All updates happen automatically via Firestore listeners, no refresh needed.

***

## Critical Implementation Notes

**Firestore Security Rules:**

```
match /team_tournaments/{tournamentId} {
  allow read: if true; // Anyone with code can read
  allow create: if request.auth != null; // Only authenticated users create
  allow update: if resource.data.access.isOnline == false 
                || resource.data.access.adminUid == request.auth.uid
                || validateEditorPassword(request.auth.uid, tournamentId);
  allow delete: if resource.data.access.adminUid == request.auth.uid;
}
```

**Performance:**

- Use `ListView.builder` for match lists (lazy loading)
- Limit listeners to active screen only (dispose when navigating away)
- Cache standings locally, only recalculate when match data changes
- For tournaments >30 teams, consider paginated match views

**Offline Handling:**

- Enable Firestore persistence: `FirebaseFirestore.instance.settings = Settings(persistenceEnabled: true)`
- Queue writes when offline, auto-sync when back online
- Show offline indicator in UI
- Prevent edit conflicts with timestamp checks

**Testing Checklist (Each Phase):**

- ✓ Responsive on 3 screen sizes
- ✓ Real-time sync works (test with 2 devices)
- ✓ Validation prevents bad data
- ✓ Error messages clear and helpful
- ✓ Loading states show during async ops
- ✓ No crashes on edge cases (empty data, null values)

***

## Summary for Developer

**What to Build:**
Team Tournament feature for existing padel app. Firestore-based, real-time synced, role-based access (admin/editor/viewer). Admin creates tournament with unique 8-char code, enables online mode + editor password. Editors can quickly update match scores in floating sheets, system auto-calculates standings. Viewers see everything live but cannot edit.

**Key Technical Requirements:**

- Single Firestore document per tournament (nested structure)
- Real-time listeners with StreamBuilder
- Client-side standings calculation on match updates
- Floating bottom sheet for rapid match editing
- Set score validation (6-4, 7-5, 7-6 only)
- Responsive UI: use flexible layouts, scalable fonts, no overflow on any screen size
- Match existing app styles (colors, fonts, components)

**Priorities:**

1. Real-time sync must be instant (< 1 sec)
2. Quick edit flow must be seamless (edit multiple matches without leaving screen)
3. Standings must always be accurate (recalculate on every match update)
4. UI must scale perfectly on all devices (test small/medium/large screens each phase)
