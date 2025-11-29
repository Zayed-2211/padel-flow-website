# 🎯 Quick Test Guide for Team Tournament System (Phases 0-7)

## 🎯 QUICK 5-MINUTE TEST

### Test 1: Basic Round Robin (2 minutes)
```
1. Open app
2. Tap "Team Tournament" (blue button with trophy)
3. Enter name: "Test RR"
4. Keep "Round Robin" selected
5. See 8 teams by default ✓
6. Tap "Create Tournament"
7. ✅ Should see success message
```

### Test 2: Knockout Tournament (2 minutes)
```
1. Open Team Tournament
2. Enter name: "Test KO"
3. Select "Knockout"
4. Keep 8 teams
5. Tap "Create Tournament"
6. ✅ Should create successfully
```

### Test 3: UI Improvements (1 minute)
```
1. Open Team Tournament
2. Tap ⓘ icon on "Basic Information" → See styled dialog ✓
3. Tap ⓘ icon on "Tournament Format" → See 3 formats ✓
4. Tap ⓘ icon on "Match Configuration" → See explanation ✓
5. Check icon is on the right side ✓
6. Select Round Robin → See dropdown (not radio) ✓
```

---

## 📋 COMPREHENSIVE TEST GUIDE

### Phase 0-3 Tests (Already Implemented)

#### Test 1: Data Models ✅
**What to test:** JSON serialization
```dart
// Create a Team
final team = Team(teamId: 1, teamName: "Team A", player1: "P1", player2: "P2");
final json = team.toJson();
final restored = Team.fromJson(json);
// ✅ Should match original
```

#### Test 2: Code Generation ✅
**What to test:** Unique 8-digit codes
```
Expected format: XXXX-XXXX
No confusing characters: 0, O, I, 1
Always unique in Firestore
```

#### Test 3: Validation ✅
**What to test:** Error messages
```
1. Empty tournament name → "Tournament name is required"
2. Round Robin with 2 teams → "Minimum 3 teams"
3. Knockout with 2 teams → "Minimum 3 teams"
4. Group+Knockout with 4 teams → "Minimum 8 teams"
```

#### Test 4: UI Components ✅
**What to test:** All sections render
```
✅ Basic Information section
✅ Tournament Format section
✅ Match Configuration section
✅ Teams & Players section
✅ Online Tournament section
✅ Create button
```

#### Test 5: Team Count Adjustment ✅
**What to test:** +/- buttons
```
Round Robin/Knockout:
- Default: 8 teams
- Min: 3 teams
- Max: 32 teams
- Increment: 1

Group+Knockout:
- Default: 8 teams
- Min: 8 teams
- Max: 32 teams
- Increment: 4 (8→12→16→20→24→28→32)
```

#### Test 6: Format Change Reset ✅
**What to test:** Reset to 8 on format change
```
1. Select Round Robin, set 12 teams
2. Switch to Knockout → Resets to 8 ✓
3. Set 16 teams
4. Switch to Group+Knockout → Resets to 8 ✓
```

#### Test 7: Info Icons ✅
**What to test:** Styled dialogs
```
1. Tap ⓘ on Basic Information
   → See explanation in styled container ✓
2. Tap ⓘ on Tournament Format
   → See 3 formats in separate containers ✓
3. Tap ⓘ on Match Configuration
   → See sets/games explanation ✓
4. All icons on the right side ✓
```

#### Test 8: Placeholders ✅
**What to test:** Hint text behavior
```
1. Team Name field empty → Shows "Team 1" hint
2. Start typing → Hint disappears
3. Delete text → Hint reappears
4. Same for Player 1 and Player 2
```

#### Test 9: Dropdown ✅
**What to test:** Matches per pairing
```
1. Select Round Robin
2. See "Matches Per Team Pairing" dropdown
3. Options: "Single Match (Home only)", "Double Match (Home & Away)"
4. No radio buttons ✓
```

#### Test 10: Bilingual Description ✅
**What to test:** Single field
```
1. See one "Description (Optional)" field
2. Hint shows English and Arabic
3. Type English → Displays LTR
4. Type Arabic → Displays RTL (automatic)
```

---

### Round Robin Tests

#### Test 11: 4-Team Round Robin ✅
**Expected:**
- 3 rounds
- 6 total matches
- Each team plays 3 matches
- No byes

#### Test 12: 5-Team Round Robin (BYE) ✅
**Expected:**
- 5 rounds
- 10 total matches
- Each team plays 4 matches
- 1 bye per round
- Each team gets exactly 1 bye

#### Test 13: Double Round Robin ✅
**Expected:**
- 2x matches of single round robin
- Home & Away for each pairing
- Proper labeling

---

### Knockout Tests

#### Test 14: 8-Team Knockout ✅
**Expected:**
- 3 stages: Quarter-Finals, Semi-Finals, Final
- 7 total matches
- Proper seeding: 1v8, 4v5, 2v7, 3v6
- Winner advancement logic

#### Test 15: 6-Team Knockout (BYE) ✅
**Expected:**
- Top 2 seeds get byes
- 3 stages
- 5 total matches
- Byes auto-advance

---

### Group+Knockout Tests

#### Test 16: 8-Team Group+Knockout ✅
**Expected:**
- 2 groups of 4 teams
- Round robin within each group
- Top 2 from each group advance
- 4-team knockout bracket

#### Test 17: 12-Team Group+Knockout ✅
**Expected:**
- 3 groups of 4 teams
- Round robin within each group
- Proper knockout seeding

---

### Standings Tests

#### Test 18: Points Calculation ✅
**Expected:**
- Win: 3 points
- Draw: 1 point
- Loss: 0 points

#### Test 19: Tie-Breakers ✅
**Order:**
1. Points
2. Games won
3. Goal difference
4. Team name (alphabetical)

#### Test 20: Group Standings ✅
**Expected:**
- Separate standings per group
- Qualified teams highlighted
- Proper ranking

---

### Edge Cases

#### Test 21: Maximum Teams (32) ✅
**Expected:**
- Round Robin: 496 matches
- Knockout: 31 matches
- Group+Knockout: 8 groups of 4

#### Test 22: Minimum Teams ✅
**Expected:**
- Round Robin: 3 teams minimum
- Knockout: 3 teams minimum
- Group+Knockout: 8 teams minimum

#### Test 23: Odd Teams ✅
**Expected:**
- Proper BYE handling
- Each team gets equal byes
- No team plays against BYE twice

---

## 🎉 SUMMARY

**Phases 0-3:** ✅ COMPLETE
- All data models working
- UI fully functional with improvements
- All 3 tournament types generate correctly
- Validation working
- Standings calculator ready

**Phase 4:** ⏳ NEXT
- Tournament viewing screen
- Matches, Standings, Bracket, Teams tabs
- Match detail screen
- Score entry

**Phase 5:** ⏳ PENDING
- Online functionality
- Firebase sync
- Real-time updates

---

## 🚀 READY TO PROCEED

All foundational work is complete. The system can:
- ✅ Create tournaments
- ✅ Generate schedules
- ✅ Calculate standings
- ✅ Validate inputs
- ✅ Handle edge cases

**Next:** Implement Phase 4 to view and manage tournaments!
