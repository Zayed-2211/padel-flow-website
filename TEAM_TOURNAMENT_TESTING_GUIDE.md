# Team Tournament Testing Guide
## Comprehensive Test Cases for Phases 0-3

---

## PHASE 0: DATA MODELS & SERVICES

### Test 1: Data Models JSON Serialization
**Objective:** Verify all models can serialize/deserialize correctly

**Steps:**
1. Create a Team object with all fields
2. Convert to JSON using `toJson()`
3. Convert back using `fromJson()`
4. Verify all fields match original

**Expected Result:** All data preserved through serialization

**Test Code:**
```dart
final team = Team(
  teamId: 1,
  teamName: 'Test Team',
  player1: 'Player 1',
  player2: 'Player 2',
  seedRank: 1,
);

final json = team.toJson();
final restored = Team.fromJson(json);

assert(team.teamId == restored.teamId);
assert(team.teamName == restored.teamName);
// ... verify all fields
```

---

### Test 2: Tournament Code Generator
**Objective:** Verify unique 8-digit codes are generated

**Steps:**
1. Generate 100 tournament codes
2. Verify all are 8 characters (XXXX-XXXX format)
3. Verify all are unique
4. Verify only valid characters (A-Z, 2-9, no 0,O,I,1)

**Expected Result:** 
- All codes match pattern: `^[A-Z2-9]{4}-[A-Z2-9]{4}$`
- No duplicates
- No confusing characters

**Manual Test:**
1. Open app
2. Navigate to Team Tournament Setup
3. Create tournament (code generated internally)
4. Check console logs for generated code
5. Verify format

---

### Test 3: Tournament Validation
**Objective:** Verify validation catches all error cases

**Test Cases:**

| Test Case | Input | Expected Error |
|-----------|-------|----------------|
| Empty name | name: "" | "Tournament name is required" |
| Long name | name: 101 chars | "Tournament name must be 100 characters or less" |
| Too few teams (RR) | type: RoundRobin, teams: 2 | "Round Robin requires minimum 3 teams" |
| Wrong team count (Group) | type: GroupKnockout, teams: 9 | "Group + Knockout requires teams divisible by 4" |
| Duplicate team names | teams: ["Team A", "Team A"] | "Duplicate team names found" |
| Invalid sets | setsPerMatch: 4 | "Sets per match must be 1, 3, or 5" |
| Mixed without config | format: mixed, config: null | "Mixed format requires configuration" |

**Manual Test:**
1. Open Team Tournament Setup
2. Try creating tournament with empty name → Should show error
3. Try Round Robin with 2 teams → Should show validation error
4. Try Group+Knockout with 9 teams → Should show error message

---

## PHASE 1: TOURNAMENT CREATION UI

### Test 4: Home Screen Button
**Objective:** Verify Team Tournament button appears and works

**Steps:**
1. Launch app
2. Locate "Team Tournament" button (blue gradient, trophy icon)
3. Verify it's between "Mixer Tournament" and "Join Tournament"
4. Tap button

**Expected Result:**
- Button visible with blue gradient
- Trophy icon displayed
- Tapping navigates to Team Tournament Setup Screen

---

### Test 5: Basic Information Section
**Objective:** Verify all input fields work correctly

**Steps:**
1. Open Team Tournament Setup
2. Enter tournament name: "Summer Championship 2025"
3. Enter English description: "Test tournament"
4. Enter Arabic description: "بطولة اختبار"
5. Verify character counters update
6. Try exceeding max length (100 for name, 500 for descriptions)

**Expected Result:**
- All fields accept input
- Arabic text displays RTL
- Character counters show remaining characters
- Max length enforced

---

### Test 6: Tournament Format Section
**Objective:** Verify tournament type selection and explanations

**Steps:**
1. Select "Round Robin" from dropdown
2. Verify explanation card shows Round Robin details
3. Verify recommended team count shows "3-16 teams recommended"
4. Select "Knockout"
5. Verify explanation changes
6. Select "Group Stage + Knockout"
7. Verify explanation and team count requirement

**Expected Result:**
- Each type shows correct explanation
- Icons and colors change per type
- Recommended team counts update

---

### Test 7: Match Configuration Section
**Objective:** Verify match settings work correctly

**Steps:**
1. For Round Robin: Verify "Matches Per Pairing" options visible
2. Select "Double Match (Home & Away)"
3. Change "Sets Per Match" to "Best of 3 Sets"
4. Change "Games Format" to "Mixed Format"
5. Verify set-by-set configuration appears
6. Configure each set with different formats

**Expected Result:**
- Matches per pairing only shows for Round Robin
- Mixed format only available when sets > 1
- Set configuration UI appears for mixed format
- All dropdowns work correctly

---

### Test 8: Teams Section
**Objective:** Verify dynamic team management

**Steps:**
1. Start with 4 teams
2. Click + button to add teams (up to 32)
3. Click - button to remove teams (down to 2)
4. Enter custom team names and player names
5. Leave some fields empty (should use defaults)
6. Try creating Round Robin with 2 teams
7. Verify validation warning appears

**Expected Result:**
- Team count adjusts correctly
- Team input cards add/remove dynamically
- Default values used when fields empty
- Validation warnings show for invalid counts

---

### Test 9: Online Tournament Section
**Objective:** Verify online tournament checkbox and password

**Steps:**
1. Check "Create as Online Tournament"
2. Verify password field appears
3. Enter password
4. Uncheck checkbox
5. Verify password field hides

**Expected Result:**
- Checkbox toggles online settings
- Password field shows/hides correctly
- Instructions displayed clearly

---

### Test 10: Form Validation
**Objective:** Verify complete form validation

**Steps:**
1. Leave tournament name empty
2. Click "Create Tournament"
3. Verify validation error shows
4. Fill name, select Round Robin, set 2 teams
5. Click "Create Tournament"
6. Verify validation dialog shows all errors

**Expected Result:**
- Empty name prevents submission
- Invalid team count shows error dialog
- All validation errors listed clearly

---

## PHASE 2: TOURNAMENT GENERATION ALGORITHMS

### Test 11: Round Robin Generation (4 Teams, Single)
**Objective:** Verify round robin schedule generation

**Input:**
- 4 teams: ["Team A", "Team B", "Team C", "Team D"]
- Single round robin (matches per pairing: 1)

**Expected Output:**
- 3 rounds
- 6 total matches
- Each team plays 3 matches
- Each team plays every other team exactly once

**Manual Test:**
1. Create Round Robin tournament with 4 teams
2. Single match per pairing
3. Click "Create Tournament"
4. Verify success message
5. Check console logs for generated schedule

**Verification:**
```
Round 1: A vs D, B vs C
Round 2: A vs C, D vs B
Round 3: A vs B, C vs D
```

---

### Test 12: Round Robin Generation (5 Teams with BYE)
**Objective:** Verify BYE handling for odd teams

**Input:**
- 5 teams
- Single round robin

**Expected Output:**
- 5 rounds
- 10 total matches
- Each team has 1 BYE round
- Each team plays 4 matches

**Manual Test:**
1. Create Round Robin with 5 teams
2. Verify success
3. Check that schedule handles BYE correctly

---

### Test 13: Double Round Robin
**Objective:** Verify home & away matches

**Input:**
- 4 teams
- Double round robin (matches per pairing: 2)

**Expected Output:**
- 6 rounds
- 12 total matches
- Each pairing plays twice (home/away reversed)

**Verification:**
- If Round 1 has "A vs B", later round should have "B vs A"

---

### Test 14: Knockout Generation (8 Teams, Perfect Bracket)
**Objective:** Verify knockout bracket with no byes

**Input:**
- 8 teams with seed ranks 1-8
- Seeded: true

**Expected Output:**
- 3 stages: Quarter-Finals, Semi-Finals, Final
- 7 total matches
- Proper seeding: 1v8, 4v5, 2v7, 3v6

**Manual Test:**
1. Create Knockout tournament with 8 teams
2. Verify success
3. Check console for bracket structure

**Verification:**
```
Quarter-Finals:
  Match 1: Seed 1 vs Seed 8
  Match 2: Seed 4 vs Seed 5
  Match 3: Seed 2 vs Seed 7
  Match 4: Seed 3 vs Seed 6
```

---

### Test 15: Knockout Generation (5 Teams with Byes)
**Objective:** Verify BYE handling in knockout

**Input:**
- 5 teams
- Bracket size: 8 (next power of 2)
- 3 byes needed

**Expected Output:**
- 3 stages
- Top 3 seeds get byes
- 7 total matches (including bye matches)

**Verification:**
- Bye matches marked as completed
- Winners auto-advance to next round

---

### Test 16: Group + Knockout Generation (8 Teams)
**Objective:** Verify group stage + knockout

**Input:**
- 8 teams
- 2 groups of 4 teams each
- Top 2 from each group advance

**Expected Output:**
- 2 groups (A and B)
- Each group: 3 rounds, 6 matches (round robin)
- Knockout: 2 stages (Semi-Finals, Final)
- 4 teams in knockout (2 from each group)

**Manual Test:**
1. Create Group+Knockout with 8 teams
2. Verify success
3. Check group divisions
4. Verify knockout bracket references groups

**Verification:**
```
Group A: Teams 1, 4, 5, 8 (snake draft)
Group B: Teams 2, 3, 6, 7

Knockout:
  Semi 1: Group A Winner vs Group B Runner-up
  Semi 2: Group B Winner vs Group A Runner-up
```

---

### Test 17: Group + Knockout Generation (16 Teams)
**Objective:** Verify larger group+knockout

**Input:**
- 16 teams
- 4 groups of 4 teams each
- Top 2 from each group advance

**Expected Output:**
- 4 groups (A, B, C, D)
- Each group: 3 rounds, 6 matches
- Knockout: 3 stages (Quarter-Finals, Semi-Finals, Final)
- 8 teams in knockout

**Verification:**
- Proper snake draft distribution
- Knockout bracket properly labeled with group references

---

## PHASE 3: MATCH MANAGEMENT & SCORING

### Test 18: Standings Calculator (Basic)
**Objective:** Verify standings calculation

**Input:**
- 4 teams
- Completed matches with results

**Test Scenario:**
```
Match 1: Team A beats Team B (6-4, 6-2)
Match 2: Team C beats Team D (6-3, 6-4)
Match 3: Team A beats Team C (6-4, 7-5)
Match 4: Team B beats Team D (6-2, 6-3)
Match 5: Team A beats Team D (6-1, 6-2)
Match 6: Team C beats Team B (6-4, 6-4)
```

**Expected Standings:**
1. Team A: 3 wins, 9 points, 36 games won
2. Team C: 2 wins, 6 points, 30 games won
3. Team B: 1 win, 3 points, 22 games won
4. Team D: 0 wins, 0 points, 14 games won

**Verification:**
- Points calculated correctly (3 per win)
- Games won/lost tracked
- Goal difference calculated
- Proper sorting

---

### Test 19: Standings Tie-Breaker
**Objective:** Verify tie-breaking rules

**Test Scenario:**
- Team A: 6 points, 24 games won, +8 GD
- Team B: 6 points, 26 games won, +6 GD
- Team C: 6 points, 24 games won, +10 GD

**Expected Order:**
1. Team B (more games won)
2. Team C (better GD than A)
3. Team A

---

### Test 20: Match Result Validation
**Objective:** Verify match result validation

**Test Cases:**

| Test Case | Input | Expected Error |
|-----------|-------|----------------|
| Negative games | Set 1: -1 vs 4 | "Games cannot be negative" |
| Equal games | Set 1: 6 vs 6 | "There must be a winner" |
| Too many games (First to 4) | Set 1: 8 vs 4 | "Maximum 7 games in First to 4" |
| Too many games (First to 6) | Set 1: 14 vs 6 | "Maximum 13 games in First to 6" |
| Incomplete match | Best of 3, only 1 set | "Match is not complete" |

---

## INTEGRATION TESTS

### Test 21: End-to-End Round Robin Tournament
**Complete Flow:**
1. Open app
2. Tap "Team Tournament"
3. Enter name: "Test Round Robin"
4. Select Round Robin
5. Set 4 teams with custom names
6. Best of 3 sets, First to 6 games
7. Click "Create Tournament"
8. Verify success message
9. Verify navigation back to home

**Expected Result:** Tournament created successfully

---

### Test 22: End-to-End Knockout Tournament
**Complete Flow:**
1. Create Knockout tournament
2. 8 teams
3. Single set, First to 4 games
4. Verify bracket generated
5. Check seeding is correct

**Expected Result:** Bracket created with proper seeding

---

### Test 23: End-to-End Group+Knockout Tournament
**Complete Flow:**
1. Create Group+Knockout
2. 12 teams (3 groups of 4)
3. Best of 3 sets, Mixed format
4. Configure different formats for each set
5. Create tournament
6. Verify groups and knockout bracket

**Expected Result:** Complex tournament created successfully

---

## EDGE CASES

### Test 24: Maximum Teams (32)
**Steps:**
1. Set team count to 32
2. Create Round Robin tournament
3. Verify it handles large schedule

**Expected Result:** Should work but may show warning for Round Robin

---

### Test 25: Minimum Teams (2)
**Steps:**
1. Try creating Round Robin with 2 teams
2. Should show validation error
3. Create Knockout with 2 teams
4. Should work (just a Final)

**Expected Result:** Validation prevents invalid configurations

---

### Test 26: Special Characters in Names
**Steps:**
1. Enter team name with emojis: "Team 🎾"
2. Enter Arabic team name: "فريق الأبطال"
3. Create tournament

**Expected Result:** All characters preserved correctly

---

### Test 27: Very Long Names
**Steps:**
1. Enter 100-character tournament name
2. Enter 500-character description
3. Try exceeding limits

**Expected Result:** Limits enforced, no overflow

---

## PERFORMANCE TESTS

### Test 28: Large Tournament Generation Speed
**Steps:**
1. Create Round Robin with 16 teams
2. Measure time to generate schedule
3. Should complete in < 2 seconds

**Expected Result:** Fast generation even for large tournaments

---

### Test 29: Complex Group+Knockout
**Steps:**
1. Create Group+Knockout with 32 teams
2. 8 groups of 4
3. Measure generation time

**Expected Result:** Completes in reasonable time (< 5 seconds)

---

## VISUAL/UI TESTS

### Test 30: Responsive Layout
**Steps:**
1. Test on different screen sizes
2. Verify no overflow
3. Check scrolling works
4. Verify all buttons accessible

**Expected Result:** UI adapts to all screen sizes

---

### Test 31: Dark Theme Consistency
**Steps:**
1. Verify all screens use dark theme
2. Check text contrast
3. Verify colors match app theme

**Expected Result:** Consistent dark theme throughout

---

### Test 32: Arabic RTL Support
**Steps:**
1. Enter Arabic description
2. Verify text direction is RTL
3. Check alignment

**Expected Result:** Proper RTL rendering

---

## ERROR HANDLING TESTS

### Test 33: Network Errors (Future)
**Steps:**
1. Disable network
2. Try creating online tournament
3. Verify graceful error handling

**Expected Result:** Clear error message, no crash

---

### Test 34: Invalid Data Recovery
**Steps:**
1. Enter invalid data
2. See validation errors
3. Fix errors
4. Retry creation

**Expected Result:** Can recover from errors

---

## SUMMARY CHECKLIST

- [ ] All data models serialize/deserialize correctly
- [ ] Tournament codes are unique and valid format
- [ ] All validation rules work correctly
- [ ] UI displays all sections properly
- [ ] Round Robin generation works for all team counts
- [ ] Knockout brackets handle byes correctly
- [ ] Group+Knockout divides teams properly
- [ ] Standings calculator produces correct results
- [ ] Form validation prevents invalid submissions
- [ ] Success/error messages display correctly
- [ ] Navigation works properly
- [ ] No crashes or exceptions
- [ ] Performance is acceptable
- [ ] UI is responsive on all screen sizes
- [ ] Arabic text displays correctly (RTL)

---

## KNOWN ISSUES

1. **Firebase Build Error on Windows**: C++ SDK compilation warning treated as error
   - **Workaround**: Test on Android/iOS or fix Firebase SDK settings
   - **Impact**: Does not affect core functionality

2. **Minor Lint Warnings**: 
   - `_editorPassword` unused (will be used in Phase 5)
   - `matchesPerRound` unused (informational variable)
   - `withOpacity` deprecation (Flutter version difference)
   - **Impact**: None, code works correctly

---

## NEXT STEPS

After completing these tests:
1. Fix any bugs found
2. Proceed to Phase 4: Tournament Viewing & Management
3. Implement match input screen
4. Create standings display
5. Add bracket visualization

---

**END OF TESTING GUIDE**
