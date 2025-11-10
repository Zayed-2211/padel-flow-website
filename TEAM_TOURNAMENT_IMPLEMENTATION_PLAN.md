# Team Tournament Implementation Plan
## Comprehensive Flutter Implementation Guide

---

## OVERVIEW

This plan outlines the complete implementation of a Team Tournament system for the Padel Manager app. The system supports three tournament types (Round Robin, Knockout, Group+Knockout) with flexible match configurations and online/offline functionality.

**Key Principles:**
- Reuse existing mixer tournament infrastructure for online/offline sync
- Use 8-digit codes (XXXX-XXXX) instead of 6-digit codes
- Maintain consistent UI/UX with existing app theme
- Implement proper error handling and validation
- Support both English and Arabic (RTL) text

---

## PHASE 0: PROJECT SETUP & DATA MODELS

### Step 0.1: Create Data Models
**Files to Create:**
- `lib/models/team_tournament_models.dart`

**Models to Define:**
1. **TeamTournamentType** (enum)
   - `roundRobin`
   - `knockout`
   - `groupKnockout`

2. **GamesFormat** (enum)
   - `firstTo4`
   - `firstTo6`
   - `bestOf3`
   - `bestOf5`
   - `mixed`

3. **Team** (class)
   - `teamId`: int
   - `teamName`: String
   - `player1`: String
   - `player2`: String
   - `seedRank`: int?
   - Methods: `toJson()`, `fromJson()`

4. **TeamMatch** (class)
   - `matchId`: int
   - `roundNumber`: int?
   - `stage`: String? (for knockout)
   - `groupName`: String? (for group stage)
   - `teamHome`: Team
   - `teamAway`: Team?
   - `isBye`: bool
   - `status`: MatchStatus (enum: scheduled, inProgress, completed, pending)
   - `dependsOn`: List<int>? (for knockout)
   - `feedsIntoMatch`: int? (for knockout)
   - `result`: MatchResult?
   - Methods: `toJson()`, `fromJson()`

5. **MatchResult** (class)
   - `sets`: List<SetResult>
   - `setsWonHome`: int
   - `setsWonAway`: int
   - `totalGamesHome`: int
   - `totalGamesAway`: int
   - `winner`: String ('home' or 'away')
   - `completedAt`: DateTime
   - Methods: `toJson()`, `fromJson()`

6. **SetResult** (class)
   - `setNumber`: int
   - `gamesHome`: int
   - `gamesAway`: int
   - `tiebreakScore`: String?
   - `durationMinutes`: int?
   - Methods: `toJson()`, `fromJson()`

7. **TeamTournamentState** (class)
   - `tournamentId`: int?
   - `tournamentCode`: String? (8-digit)
   - `tournamentName`: String
   - `descriptionEn`: String?
   - `descriptionAr`: String?
   - `tournamentType`: TeamTournamentType
   - `teams`: List<Team>
   - `setsPerMatch`: int (1, 3, or 5)
   - `gamesFormat`: GamesFormat
   - `mixedFormatConfig`: Map<int, GamesFormat>?
   - `matchesPerPairing`: int (1 or 2, for round robin)
   - `rounds`: List<Round>? (for round robin)
   - `stages`: List<Stage>? (for knockout)
   - `groups`: List<Group>? (for group+knockout)
   - `standings`: Map<String, List<Standing>>? (group name -> standings)
   - `status`: String ('draft', 'active', 'completed')
   - `createdAt`: DateTime
   - `userRole`: String? ('Admin', 'Editor', 'Viewer')
   - `gameCode`: String? (for online tournaments)
   - Methods: `toJson()`, `fromJson()`

8. **Round** (class - for round robin)
   - `roundNumber`: int
   - `roundName`: String
   - `phase`: String? ('first_half', 'second_half')
   - `groupName`: String?
   - `matches`: List<TeamMatch>
   - Methods: `toJson()`, `fromJson()`

9. **Stage** (class - for knockout)
   - `stageNumber`: int
   - `stageName`: String
   - `matches`: List<TeamMatch>
   - Methods: `toJson()`, `fromJson()`

10. **Group** (class - for group+knockout)
    - `groupName`: String
    - `groupLetter`: String
    - `teams`: List<Team>
    - `rounds`: List<Round>
    - `standings`: List<Standing>?
    - Methods: `toJson()`, `fromJson()`

11. **Standing** (class)
    - `teamId`: int
    - `teamName`: String
    - `rank`: int
    - `matchesPlayed`: int
    - `matchesWon`: int
    - `matchesDrawn`: int
    - `matchesLost`: int
    - `setsWon`: int
    - `setsLost`: int
    - `gamesWon`: int
    - `gamesLost`: int
    - `goalDifference`: int
    - `points`: int
    - Methods: `toJson()`, `fromJson()`

**Error Handling:**
- Add validation in constructors
- Throw `ArgumentError` for invalid values
- Add `isValid()` methods where appropriate

---

### Step 0.2: Create Tournament Code Generator Service
**Files to Create:**
- `lib/services/team_tournament_code_generator.dart`

**Functions:**
1. `generateTeamTournamentCode()`: Future<String>
   - Generate 8-character code (XXXX-XXXX format)
   - Use uppercase letters and numbers only
   - Exclude confusing characters (0, O, I, 1)
   - Check uniqueness in Firestore
   - Retry up to 10 times if collision

**Error Handling:**
- Throw exception if unable to generate unique code after 10 attempts
- Handle Firestore connection errors gracefully

---

### Step 0.3: Create Validation Service
**Files to Create:**
- `lib/services/team_tournament_validator.dart`

**Functions:**
1. `validateTournamentCreation(TeamTournamentState)`: List<String>
   - Validate tournament name (required, max 100 chars)
   - Validate descriptions (max 500 chars each)
   - Validate tournament type
   - Validate number of teams based on type:
     - Round Robin: 3-16 teams
     - Knockout: 2+ teams
     - Group+Knockout: divisible by 4, minimum 8
   - Validate sets per match (1, 3, or 5)
   - Validate games format
   - Validate mixed format config if applicable
   - Check for duplicate team names
   - Return list of error messages (empty if valid)

**Error Handling:**
- Return user-friendly error messages
- Support both English and Arabic error messages

---

## PHASE 1: TOURNAMENT CREATION UI

### Step 1.1: Create Team Tournament Setup Screen
**Files to Create:**
- `lib/screens/team_tournament_setup_screen.dart`

**UI Components:**
1. **AppBar**
   - Title: "Create Team Tournament"
   - Back button

2. **Form Sections** (ScrollView):
   
   a) **Basic Information Card**
   - Tournament Name (TextField, required)
   - Description English (TextField, optional, maxLength: 500)
   - Description Arabic (TextField, optional, maxLength: 500, dir: RTL)

   b) **Tournament Format Card**
   - Tournament Type (Dropdown with 3 options)
   - Show explanatory cards for each type
   - Dynamic validation message based on selection

   c) **Match Configuration Card**
   - Matches Per Pairing (Radio buttons, only for Round Robin)
     - Single Match
     - Double Match (Home & Away)
   - Sets Per Match (Dropdown: 1, 3, 5)
   - Games Format (Dropdown: firstTo4, firstTo6, bestOf3, bestOf5, mixed)
   - If mixed selected, show set-by-set configuration

   d) **Teams Section Card**
   - Number of Teams (Number input with +/- buttons)
   - Dynamic team input cards (generated based on count)
   - Each team card:
     - Team Name (TextField, default: "Team N")
     - Player 1 (TextField, default: "Player 1")
     - Player 2 (TextField, default: "Player 2")

   e) **Online Tournament Card** (similar to mixer)
   - Checkbox: "Create as online tournament"
   - If checked, show password field (optional)
   - Same logic as mixer: no password = all editors, with password = viewers/editors

3. **Action Buttons**
   - Cancel (pop screen)
   - Preview Schedule (show preview dialog)
   - Create Tournament (validate and create)

**State Management:**
- Use StatefulWidget
- Track all form values in state
- Validate on submit
- Show loading indicator during creation

**Error Handling:**
- Show validation errors in SnackBar
- Highlight invalid fields
- Prevent submission if validation fails

**Reuse from Existing Code:**
- `AppTheme` for styling
- `AuthService` for user authentication
- Firebase initialization pattern from mixer tournament

---

### Step 1.2: Add Team Tournament Button to Home Screen
**Files to Modify:**
- `lib/main.dart` (HomeScreen)

**Changes:**
- Add "Team Tournament" button below "Mixer Tournament"
- Use different gradient color (e.g., blue/indigo)
- Icon: `Icons.groups` or `Icons.emoji_events`
- Navigate to `TeamTournamentSetupScreen`

---

## PHASE 2: TOURNAMENT GENERATION ALGORITHMS

### Step 2.1: Create Round Robin Generator Service
**Files to Create:**
- `lib/services/round_robin_generator.dart`

**Functions:**
1. `generateRoundRobin(List<Team>, bool doubleRound)`: List<Round>
   - Implement circle method algorithm
   - Handle odd number of teams (add BYE)
   - Generate balanced rounds
   - If doubleRound, create second half with reversed home/away
   - Return list of Round objects

**Algorithm:**
- Fix one team, rotate others clockwise
- Pair teams for each round
- Skip matches with BYE team
- Assign match IDs sequentially

**Error Handling:**
- Throw error if less than 3 teams
- Handle empty team list gracefully

---

### Step 2.2: Create Knockout Bracket Generator Service
**Files to Create:**
- `lib/services/knockout_generator.dart`

**Functions:**
1. `generateKnockoutBracket(List<Team>, bool seeded)`: List<Stage>
   - Calculate bracket size (next power of 2)
   - Determine number of byes
   - Seed teams if requested
   - Generate stages from first round to final
   - Create match dependencies
   - Return list of Stage objects

2. `seedTeams(List<Team>, int bracketSize)`: List<Team?>
   - Sort teams by seed rank
   - Apply standard seeding pattern
   - Return properly seeded list with nulls for byes

3. `getStageNames(int numStages)`: List<String>
   - Return proper stage names
   - Examples: "Final", "Semi-Finals", "Quarter-Finals", "Round of 16"

4. `advanceWinnerToNextMatch(TeamMatch, List<Stage>)`: TeamMatch?
   - Find next match using feedsIntoMatch
   - Place winner in correct slot
   - Update match status to scheduled if both teams ready
   - Return updated next match

**Error Handling:**
- Throw error if less than 2 teams
- Handle bracket size calculations carefully
- Validate match dependencies

---

### Step 2.3: Create Group+Knockout Generator Service
**Files to Create:**
- `lib/services/group_knockout_generator.dart`

**Functions:**
1. `generateGroupKnockout(List<Team>, int teamsPerGroup, int teamsAdvance)`: TeamTournamentState
   - Divide teams into groups using snake draft
   - Generate round robin for each group
   - Create knockout bracket structure with placeholders
   - Label knockout matches with group references
   - Return complete tournament state

2. `divideIntoGroups(List<Team>, int teamsPerGroup)`: List<List<Team>>
   - Sort teams by seed
   - Distribute using snake pattern for balance
   - Return list of groups

3. `advanceTeamsFromGroups(TeamTournamentState)`: TeamTournamentState
   - Calculate standings for each group
   - Take top N teams from each group
   - Populate knockout bracket with qualified teams
   - Return updated tournament state

**Error Handling:**
- Validate team count is divisible by teams per group
- Ensure minimum 8 teams
- Handle group calculation errors

---

## PHASE 3: MATCH MANAGEMENT & SCORING

### Step 3.1: Create Match Input Screen
**Files to Create:**
- `lib/screens/team_match_input_screen.dart`

**UI Components:**
1. **Match Header**
   - Match label (e.g., "Quarter-Finals - Match 1")
   - Team names and players
   - VS indicator

2. **Set Input Section** (dynamic based on setsPerMatch)
   - For each set:
     - Set number label
     - Home team games input (number picker or stepper)
     - Away team games input
     - Optional tiebreak score input
   - Real-time winner indication

3. **Match Summary**
   - Sets won by each team
   - Total games
   - Match winner (calculated automatically)

4. **Action Buttons**
   - Save Result
   - Cancel

**Logic:**
- Calculate winner based on sets won
- Validate game scores based on format
- Update match status to completed
- If knockout, advance winner to next match

**Error Handling:**
- Validate game scores are logical
- Prevent saving incomplete results
- Show confirmation dialog before saving

**Reuse:**
- Similar input pattern to mixer tournament score input
- Use AppTheme for consistent styling

---

### Step 3.2: Create Standings Calculator Service
**Files to Create:**
- `lib/services/standings_calculator.dart`

**Functions:**
1. `calculateStandings(List<Team>, List<TeamMatch>)`: List<Standing>
   - Initialize standings for all teams
   - Process all completed matches
   - Calculate points (Win: 3, Draw: 1, Loss: 0)
   - Track sets won/lost, games won/lost
   - Calculate goal difference
   - Sort by: points, games won, goal difference, team name
   - Assign ranks
   - Return sorted standings

**Error Handling:**
- Handle empty match list
- Skip incomplete matches
- Validate match results before processing

---

## PHASE 4: TOURNAMENT VIEWING & MANAGEMENT

### Step 4.1: Create Team Tournament Screen (Main View)
**Files to Create:**
- `lib/screens/team_tournament_screen.dart`

**UI Components:**
1. **AppBar**
   - Tournament name
   - Tournament code (if online)
   - Share button (if admin)
   - Settings menu

2. **Tab Bar**
   - Matches Tab
   - Standings Tab (for round robin / groups)
   - Bracket Tab (for knockout)
   - Teams Tab

3. **Matches Tab**
   - List of all matches grouped by round/stage
   - Each match card shows:
     - Match label
     - Teams and players
     - Status badge
     - Score (if completed)
     - Tap to view/edit (if admin/editor)

4. **Standings Tab**
   - For Round Robin: Single standings table
   - For Group+Knockout: Tabs for each group
   - Table columns: Rank, Team, MP, W, D, L, GW, GL, GD, Pts
   - Highlight qualified teams (for group stage)

5. **Bracket Tab** (for knockout/group+knockout)
   - Visual bracket display
   - Show team names and scores
   - Highlight completed matches
   - Show match dependencies

6. **Teams Tab**
   - List of all teams
   - Team name, players
   - Statistics (if available)

**State Management:**
- Use StreamBuilder for online tournaments (real-time updates)
- Load from local storage for offline
- Refresh on pull-to-refresh

**Error Handling:**
- Show loading states
- Handle missing data gracefully
- Show error messages for sync failures

**Reuse:**
- Similar structure to existing TournamentScreen
- Use same online/offline sync logic

---

### Step 4.2: Create Bracket Visualization Widget
**Files to Create:**
- `lib/widgets/tournament_bracket_widget.dart`

**UI Components:**
- Custom painter or nested containers
- Show stages horizontally
- Connect matches with lines
- Display team names and scores
- Tap match to view details
- Scroll horizontally for large brackets

**Responsive Design:**
- Scale based on screen size
- Horizontal scroll for many stages
- Vertical scroll for many matches per stage

---

### Step 4.3: Create Standings Table Widget
**Files to Create:**
- `lib/widgets/standings_table_widget.dart`

**UI Components:**
- DataTable or custom table
- Sortable columns
- Highlight current user's team (if applicable)
- Color-code qualified teams
- Show tooltips for abbreviations

**Responsive Design:**
- Horizontal scroll on small screens
- Adjust font sizes dynamically

---

## PHASE 5: ONLINE/OFFLINE FUNCTIONALITY

### Step 5.1: Create Team Tournament Firebase Service
**Files to Create:**
- `lib/services/team_tournament_firebase_service.dart`

**Functions:**
1. `createTournament(TeamTournamentState, bool allowViewers, bool allowEditors, String? password)`: Future<String>
   - Generate 8-digit code
   - Store tournament in Firestore collection 'team_tournaments'
   - Store access settings (same as mixer)
   - Return tournament code

2. `updateTournament(String code, TeamTournamentState)`: Future<void>
   - Update tournament data in Firestore
   - Merge changes carefully

3. `getTournament(String code)`: Future<Map<String, dynamic>?>
   - Fetch tournament by code
   - Return tournament data

4. `listenToTournament(String code)`: Stream<DocumentSnapshot>
   - Real-time listener for tournament updates
   - Return stream of snapshots

5. `canEdit(String creatorId, bool allowEditors, bool isJoiner)`: bool
   - Determine if user can edit (reuse from mixer logic)

**Error Handling:**
- Handle Firestore errors
- Retry on network failures
- Cache data locally

**Reuse:**
- Copy structure from `TournamentFirebaseService`
- Use same authentication and permission logic
- Adapt for 8-digit codes

---

### Step 5.2: Create Team Tournament Join Screen
**Files to Create:**
- `lib/screens/team_tournament_join_screen.dart`

**UI Components:**
- 8-digit code input (XXXX-XXXX format)
- Optional password input
- Join button
- Similar to `UnifiedJoinTournamentScreen`

**Logic:**
- Validate code format
- Fetch tournament from Firestore
- Determine role based on password
- Navigate to TeamTournamentScreen with role

**Error Handling:**
- Show error for invalid code
- Handle password validation
- Show retry dialog for wrong password

**Reuse:**
- Copy logic from `UnifiedJoinTournamentScreen`
- Adapt for 8-digit codes and team tournaments

---

### Step 5.3: Create Live Team Tournament Screen
**Files to Create:**
- `lib/screens/live_team_tournament_screen.dart`

**Purpose:**
- Similar to `LiveTournamentScreen` for mixer
- Listen to real-time updates
- Determine if user is viewer or editor
- Redirect to appropriate screen

**Logic:**
- Use StreamBuilder to listen to Firestore
- Check userRole parameter
- If Editor/Admin: show full TeamTournamentScreen
- If Viewer: show read-only version

**Reuse:**
- Copy structure from `LiveTournamentScreen`
- Adapt for team tournament data model

---

## PHASE 6: HISTORY & PERSISTENCE

### Step 6.1: Update Continue Tournament Screen
**Files to Modify:**
- `lib/continue_tournament_screen.dart`

**Changes:**
- Add support for team tournaments in history
- Show tournament type badge (Mixer vs Team)
- Filter by tournament type
- Handle both 6-digit and 8-digit codes
- Navigate to correct screen based on type

---

### Step 6.2: Create Local Storage Service for Team Tournaments
**Files to Create:**
- `lib/services/team_tournament_storage.dart`

**Functions:**
1. `saveTeamTournament(TeamTournamentState)`: Future<void>
   - Save to SharedPreferences
   - Use key: 'activeTeamTournament'

2. `loadTeamTournament()`: Future<TeamTournamentState?>
   - Load from SharedPreferences
   - Parse JSON

3. `saveToHistory(TeamTournamentState)`: Future<void>
   - Add to history list
   - Avoid duplicates by tournament ID

4. `loadHistory()`: Future<List<TeamTournamentState>>
   - Load all team tournaments from history

**Error Handling:**
- Handle JSON parsing errors
- Return null for missing data
- Log errors for debugging

---

## PHASE 7: POLISH & ENHANCEMENTS

### Step 7.1: Add Share Functionality
**Files to Modify:**
- `lib/screens/team_tournament_screen.dart`

**Features:**
- Share tournament code dialog
- Show QR code (optional)
- Copy code to clipboard
- Show access settings (viewers/editors)
- Display password for admin (with visibility toggle)

**Reuse:**
- Copy from mixer tournament share dialog
- Adapt for 8-digit codes

---

### Step 7.2: Add Tournament Settings Screen
**Files to Create:**
- `lib/screens/team_tournament_settings_screen.dart`

**Features:**
- Edit tournament name and descriptions
- View/edit access settings (admin only)
- Delete tournament
- Export tournament data (optional)

---

### Step 7.3: Add Statistics & Analytics
**Files to Create:**
- `lib/screens/team_tournament_stats_screen.dart`

**Features:**
- Team performance statistics
- Player statistics (across all teams)
- Match duration analytics
- Tournament progress indicators

---

### Step 7.4: Add Notifications (Optional)
**Features:**
- Notify when match is ready to play
- Notify when results are updated
- Notify when advancing to next stage

---

## PHASE 8: TESTING & VALIDATION

### Step 8.1: Unit Tests
**Files to Create:**
- `test/services/round_robin_generator_test.dart`
- `test/services/knockout_generator_test.dart`
- `test/services/group_knockout_generator_test.dart`
- `test/services/standings_calculator_test.dart`
- `test/services/team_tournament_validator_test.dart`

**Test Cases:**
- Round robin with 4, 6, 8, 10 teams
- Double round robin
- Knockout with perfect brackets (4, 8, 16)
- Knockout with byes (5, 7, 9, 12)
- Group+knockout with 8, 12, 16 teams
- Standings calculation with various scenarios
- Validation edge cases

---

### Step 8.2: Integration Tests
**Files to Create:**
- `integration_test/team_tournament_flow_test.dart`

**Test Flows:**
- Create round robin tournament → record matches → view standings
- Create knockout tournament → record matches → advance winners → view bracket
- Create group+knockout → complete groups → advance teams → complete knockout
- Create online tournament → join as viewer → verify read-only access
- Create online tournament → join as editor → verify edit access

---

### Step 8.3: Manual Testing Checklist
- [ ] Create all 3 tournament types
- [ ] Test with minimum and maximum team counts
- [ ] Test all match configurations
- [ ] Record match results
- [ ] Verify standings calculations
- [ ] Test bracket progression
- [ ] Test online/offline sync
- [ ] Test viewer/editor permissions
- [ ] Test on different screen sizes
- [ ] Test Arabic text (RTL)
- [ ] Test error scenarios

---

## PHASE 9: DOCUMENTATION & DEPLOYMENT

### Step 9.1: Update User Documentation
**Files to Create/Update:**
- `docs/team_tournament_user_guide.md`

**Content:**
- How to create each tournament type
- How to record match results
- How to view standings and brackets
- How to share tournaments
- How to join tournaments
- FAQ section

---

### Step 9.2: Update Developer Documentation
**Files to Update:**
- `CODEBASE_DOCUMENTATION.md`

**Content:**
- Add team tournament architecture
- Document new services and models
- Update Firebase rules documentation
- Add algorithm explanations

---

### Step 9.3: Firebase Rules Update
**Firebase Console:**
- Add rules for 'team_tournaments' collection
- Same permission structure as mixer tournaments
- Allow read for anyone with code
- Allow write for creator and editors

**Example Rules:**
```javascript
match /team_tournaments/{code} {
  allow read: if true; // Anyone with code can read
  allow create: if request.auth != null;
  allow update: if request.auth != null && 
    (resource.data.creatorId == request.auth.uid || 
     resource.data.allowEditors == true);
}
```

---

## IMPLEMENTATION PRIORITY & TIMELINE

### Week 1: Foundation
- Phase 0: Data models and services
- Phase 1: Creation UI

### Week 2: Core Logic
- Phase 2: Tournament generation algorithms
- Phase 3: Match management

### Week 3: Viewing & Management
- Phase 4: Tournament screens and widgets

### Week 4: Online Features
- Phase 5: Firebase integration
- Phase 6: History and persistence

### Week 5: Polish
- Phase 7: Enhancements
- Phase 8: Testing

### Week 6: Launch
- Phase 9: Documentation and deployment

---

## KEY REUSABLE COMPONENTS

From Existing Mixer Tournament:
1. **AuthService** - User authentication
2. **FirebaseService** - Firebase initialization
3. **AppTheme** - Consistent styling
4. **Online/Offline sync pattern** - Adapt for team tournaments
5. **Permission system** - Viewer/Editor/Admin roles
6. **Share dialog pattern** - Adapt for 8-digit codes
7. **Join screen pattern** - Adapt for team tournaments
8. **History management** - Extend for team tournaments

---

## ERROR HANDLING STRATEGY

### User-Facing Errors:
- Show SnackBar with clear message
- Highlight invalid form fields
- Provide retry options
- Show loading indicators

### Developer Errors:
- Log to console with context
- Use try-catch blocks
- Validate data before processing
- Add assertions for critical paths

### Network Errors:
- Cache data locally
- Retry with exponential backoff
- Show offline indicator
- Sync when connection restored

---

## ACCESSIBILITY CONSIDERATIONS

- Support screen readers
- Proper contrast ratios
- Scalable text sizes
- Touch targets minimum 44x44
- Keyboard navigation (web)
- RTL support for Arabic

---

## PERFORMANCE OPTIMIZATION

- Lazy load tournament history
- Paginate large match lists
- Cache standings calculations
- Optimize bracket rendering
- Use const constructors
- Minimize rebuilds with keys

---

## FUTURE ENHANCEMENTS (Post-MVP)

- Third-place playoff for knockout
- Custom point systems for round robin
- Match scheduling with dates/times
- Player substitutions
- Tournament templates
- Export to PDF/Excel
- Multi-language support beyond English/Arabic
- Tournament cloning
- Advanced statistics and charts

---

## NOTES FOR IMPLEMENTATION

1. **Code Organization:**
   - Keep team tournament code separate from mixer tournament
   - Share common utilities in services folder
   - Use clear naming conventions (prefix with "Team" where needed)

2. **Testing Strategy:**
   - Write tests alongside implementation
   - Test edge cases thoroughly
   - Use golden tests for UI components

3. **Git Strategy:**
   - Create feature branch: `feature/team-tournament`
   - Commit after each phase
   - Create PR for review before merge

4. **Code Quality:**
   - Follow existing code style
   - Add comments for complex logic
   - Use meaningful variable names
   - Keep functions small and focused

---

## COMPLETION CHECKLIST

- [ ] Phase 0: Data models created and tested
- [ ] Phase 1: Creation UI implemented
- [ ] Phase 2: All generators working correctly
- [ ] Phase 3: Match input and scoring functional
- [ ] Phase 4: All viewing screens complete
- [ ] Phase 5: Online/offline sync working
- [ ] Phase 6: History and persistence working
- [ ] Phase 7: Polish features added
- [ ] Phase 8: All tests passing
- [ ] Phase 9: Documentation complete
- [ ] Firebase rules updated
- [ ] Manual testing complete
- [ ] Ready for production

---

**END OF IMPLEMENTATION PLAN**

This plan provides a complete roadmap for implementing the team tournament system. Each phase builds on the previous one, and the modular approach allows for incremental development and testing.
