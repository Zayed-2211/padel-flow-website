# 🎯 Comprehensive Test Guide - Team Tournament (Phases 0-6)

## Overview
This guide provides comprehensive testing for all implemented phases of the Team Tournament system.

**Implemented Phases:**
- ✅ Phase 0: Data Models & Services
- ✅ Phase 1: Tournament Creation UI
- ✅ Phase 2: Tournament Generation Algorithms
- ✅ Phase 3: Standings Calculator
- ✅ Phase 4: Tournament Viewing & Management
- ✅ Phase 5: Match Detail & Scoring
- ✅ Phase 6: Online/Offline Functionality (NEW!)

---

## 🚀 Quick Verification Tests (15 Minutes)

### Test 1: Create Offline Round Robin Tournament (3 min)
```
1. Open Padel Manager app
2. Tap "Team Tournament" button
3. Enter name: "Test RR Offline"
4. Keep "Round Robin" selected
5. Keep 8 teams
6. Ensure "Create Online Tournament" is UNCHECKED
7. Tap "Create Tournament"
8. ✅ Navigate to tournament screen (offline mode)
9. ✅ See 3 tabs: Matches, Standings, Teams
10. ✅ Tap a match → Enter scores → Save
11. ✅ Check standings update
```

### Test 2: Create Online Round Robin Tournament (4 min)
```
1. Go back to home
2. Tap "Team Tournament"
3. Enter name: "Test RR Online"
4. Keep "Round Robin" selected
5. Keep 8 teams
6. CHECK "Create Online Tournament"
7. Leave password empty (all joiners are editors)
8. Tap "Create Tournament"
9. ✅ See loading indicator
10. ✅ Success message with 8-digit code (XXXX-XXXX)
11. ✅ Navigate to live tournament screen
12. ✅ Tournament code displayed in app bar
13. ✅ Can edit matches (you're admin)
14. ✅ Enter a match score → Save
15. ✅ Check Firebase console - tournament exists
```

### Test 3: Join Online Tournament as Editor (4 min)
```
1. Copy the tournament code from Test 2
2. Go back to home
3. Tap "Join Team Tournament" (if button exists)
   OR manually navigate to join screen
4. Enter the 8-digit code
5. Leave password empty
6. Tap "Join Tournament"
7. ✅ Navigate to live tournament screen
8. ✅ Role is "Editor" (can edit matches)
9. ✅ See real-time updates
10. ✅ Edit a match → Save
11. ✅ Changes sync to Firebase
```

### Test 4: Create Online Tournament with Password (4 min)
```
1. Go back to home
2. Tap "Team Tournament"
3. Enter name: "Test Password"
4. Keep "Round Robin" selected
5. CHECK "Create Online Tournament"
6. Enter password: "test123"
7. Tap "Create Tournament"
8. ✅ Tournament created with code
9. Copy the code
10. Open in another device/browser (or logout and rejoin)
11. Join WITHOUT password
12. ✅ Role is "Viewer" (read-only)
13. ✅ Cannot edit matches
14. Join WITH correct password
15. ✅ Role is "Editor" (can edit)
```

---

## 📋 PHASE-BY-PHASE DETAILED TESTS

### PHASE 0-5 Tests
See `FINAL_TEST_GUIDE.md` and `PHASE_5_MATCH_SCORING_TESTS.md` for detailed tests of Phases 0-5.

---

## PHASE 6: ONLINE/OFFLINE FUNCTIONALITY

### Test 6.1: Firebase Service - Create Tournament
**Objective:** Verify tournament creation in Firestore

**Steps:**
1. Create online tournament with name "Firebase Test"
2. Note the 8-digit code
3. Open Firebase Console
4. Navigate to Firestore
5. Check `team_tournaments` collection

**Expected Results:**
- ✅ Document exists with code as ID
- ✅ Contains fields: `creatorId`, `allowViewers`, `allowEditors`, `editorPassword`, `createdAt`, `lastUpdated`, `status`, `tournamentType`, `tournamentData`
- ✅ `tournamentData` contains full tournament state
- ✅ `status` is "active"
- ✅ `tournamentType` matches selected type

---

### Test 6.2: Firebase Service - Update Tournament
**Objective:** Verify tournament updates sync to Firestore

**Steps:**
1. Create online tournament
2. Enter a match score
3. Save the result
4. Check Firebase Console

**Expected Results:**
- ✅ `lastUpdated` timestamp changes
- ✅ `tournamentData` contains updated match result
- ✅ Standings are recalculated in tournament data
- ✅ Match status is "completed"

---

### Test 6.3: 8-Digit Code Generation
**Objective:** Verify unique 8-digit code generation

**Steps:**
1. Create 5 online tournaments
2. Note all codes

**Expected Results:**
- ✅ All codes are 8 digits in XXXX-XXXX format
- ✅ All codes are unique
- ✅ No confusing characters (0, O, I, 1)
- ✅ All uppercase letters and numbers

---

### Test 6.4: Join Tournament - Valid Code
**Objective:** Test joining with valid code

**Steps:**
1. Create online tournament
2. Copy code
3. Navigate to join screen
4. Enter code
5. Tap "Join Tournament"

**Expected Results:**
- ✅ Tournament loads successfully
- ✅ Navigate to live tournament screen
- ✅ All data displays correctly
- ✅ User role determined correctly

---

### Test 6.5: Join Tournament - Invalid Code
**Objective:** Test error handling for invalid codes

**Steps:**
1. Navigate to join screen
2. Enter invalid code: "ABCD-1234"
3. Tap "Join Tournament"

**Expected Results:**
- ✅ Error message: "Tournament not found"
- ✅ Stays on join screen
- ✅ Can try again

---

### Test 6.6: Join Tournament - Wrong Format
**Objective:** Test code format validation

**Steps:**
1. Navigate to join screen
2. Enter code without hyphen: "ABCD1234"
3. Tap "Join Tournament"

**Expected Results:**
- ✅ Error message: "Invalid code format. Use XXXX-XXXX"
- ✅ Validation prevents join attempt

---

### Test 6.7: Password Protection - No Password
**Objective:** Test tournament without password

**Steps:**
1. Create online tournament WITHOUT password
2. Join as another user
3. Check role

**Expected Results:**
- ✅ All joiners are "Editor"
- ✅ Can edit matches
- ✅ Can save results

---

### Test 6.8: Password Protection - With Password (Correct)
**Objective:** Test joining with correct password

**Steps:**
1. Create online tournament WITH password "test123"
2. Join with password "test123"
3. Check role

**Expected Results:**
- ✅ Role is "Editor"
- ✅ Can edit matches
- ✅ Full access to tournament

---

### Test 6.9: Password Protection - With Password (Incorrect)
**Objective:** Test joining with wrong password

**Steps:**
1. Create online tournament WITH password "test123"
2. Join with password "wrong"
3. Check role

**Expected Results:**
- ✅ Error message or warning
- ✅ Role is "Viewer"
- ✅ Read-only access
- ✅ Cannot edit matches

---

### Test 6.10: Password Protection - No Password Provided
**Objective:** Test joining password-protected tournament without password

**Steps:**
1. Create online tournament WITH password "test123"
2. Join WITHOUT entering password
3. Check role

**Expected Results:**
- ✅ Role is "Viewer"
- ✅ Read-only access
- ✅ Can view all data
- ✅ Cannot edit matches

---

### Test 6.11: Real-Time Sync - Two Devices
**Objective:** Verify real-time updates between devices

**Setup:** Need 2 devices or browsers

**Steps:**
1. Device A: Create online tournament
2. Device B: Join tournament with code
3. Device A: Enter match score → Save
4. Device B: Observe

**Expected Results:**
- ✅ Device B sees update immediately
- ✅ Match score appears
- ✅ Standings update
- ✅ No refresh needed

---

### Test 6.12: Real-Time Sync - Multiple Editors
**Objective:** Test concurrent editing

**Setup:** Need 2 devices

**Steps:**
1. Device A: Create tournament without password
2. Device B: Join as editor
3. Device A: Edit Match 1
4. Device B: Edit Match 2 (simultaneously)
5. Both save

**Expected Results:**
- ✅ Both updates save successfully
- ✅ No data loss
- ✅ Both devices see both updates
- ✅ Standings reflect all changes

---

### Test 6.13: Creator vs Joiner Permissions
**Objective:** Verify permission differences

**Steps:**
1. Create tournament with password
2. Join as viewer (no password)
3. Join as editor (with password)
4. Compare permissions

**Expected Results:**
- ✅ Creator: Full admin access
- ✅ Viewer: Read-only, no edit button
- ✅ Editor: Can edit matches
- ✅ All can view standings, bracket, teams

---

### Test 6.14: Offline to Online Transition
**Objective:** Test creating offline then going online

**Steps:**
1. Create OFFLINE tournament
2. Enter some match scores
3. Note: Currently no "convert to online" feature

**Expected Results:**
- ✅ Offline tournament works independently
- ✅ No Firebase sync
- ✅ Data stays local
- ✅ (Future: Add export/import feature)

---

### Test 6.15: Network Error Handling
**Objective:** Test behavior with no internet

**Steps:**
1. Disable internet connection
2. Try to create online tournament
3. Try to join tournament
4. Try to update match (if already joined)

**Expected Results:**
- ✅ Create: Error message
- ✅ Join: Error message
- ✅ Update: Error or queued for sync
- ✅ App doesn't crash

---

### Test 6.16: Live Tournament Screen - Loading State
**Objective:** Test loading indicators

**Steps:**
1. Join tournament with slow connection
2. Observe loading screen

**Expected Results:**
- ✅ Loading spinner appears
- ✅ "Loading tournament..." message
- ✅ Teal color scheme
- ✅ Transitions smoothly to tournament screen

---

### Test 6.17: Live Tournament Screen - Error State
**Objective:** Test error handling in live screen

**Steps:**
1. Join tournament
2. Delete tournament from Firebase Console
3. Observe error screen

**Expected Results:**
- ✅ Error icon appears
- ✅ Clear error message
- ✅ "Go Back" button works
- ✅ No crash

---

### Test 6.18: Tournament Code Display
**Objective:** Verify code is displayed in UI

**Steps:**
1. Create online tournament
2. Check app bar

**Expected Results:**
- ✅ Tournament name displayed
- ✅ Code displayed below name (XXXX-XXXX)
- ✅ Code is teal colored
- ✅ Easy to read and copy

---

### Test 6.19: Auto-Format Code Input
**Objective:** Test code input auto-formatting

**Steps:**
1. Navigate to join screen
2. Type "ABCD" (4 characters)
3. Observe

**Expected Results:**
- ✅ Hyphen auto-inserted: "ABCD-"
- ✅ Cursor positioned after hyphen
- ✅ Can continue typing
- ✅ Max length enforced (9 chars)

---

### Test 6.20: Multiple Tournaments
**Objective:** Test creating multiple online tournaments

**Steps:**
1. Create 3 different online tournaments
2. Note all codes
3. Join each one

**Expected Results:**
- ✅ All tournaments independent
- ✅ All codes unique
- ✅ Can switch between them
- ✅ No data mixing

---

## 🔄 INTEGRATION TESTS (All Phases)

### Integration Test 1: Full Offline Flow
```
1. Create offline Round Robin tournament (4 teams)
2. Complete all 6 matches with scores
3. Check final standings
4. Verify winner determined correctly
```

**Expected:**
- ✅ All matches completable
- ✅ Standings update after each match
- ✅ Final rankings correct
- ✅ No errors

---

### Integration Test 2: Full Online Flow
```
1. Create online Knockout tournament (8 teams)
2. Share code with friend
3. Friend joins as editor
4. Both complete matches
5. Verify bracket progression
6. Complete tournament
```

**Expected:**
- ✅ Real-time sync works
- ✅ Bracket updates correctly
- ✅ Winner advances
- ✅ Final winner determined

---

### Integration Test 3: Mixed Permissions Flow
```
1. Create online Group+Knockout (8 teams) with password
2. User A joins as viewer (no password)
3. User B joins as editor (with password)
4. Creator completes group matches
5. User B completes knockout matches
6. User A observes all updates
```

**Expected:**
- ✅ Permissions enforced correctly
- ✅ Viewer can't edit
- ✅ Editor can edit
- ✅ All see updates
- ✅ Tournament completes successfully

---

## 📊 PERFORMANCE TESTS

### Performance Test 1: Large Tournament
```
1. Create online Round Robin with 16 teams
2. Complete 10 matches
3. Check responsiveness
```

**Expected:**
- ✅ No lag in UI
- ✅ Standings calculate quickly
- ✅ Firebase sync fast
- ✅ No crashes

---

### Performance Test 2: Rapid Updates
```
1. Create online tournament
2. Rapidly enter scores for multiple matches
3. Save all quickly
```

**Expected:**
- ✅ All updates save
- ✅ No data loss
- ✅ Sync handles load
- ✅ UI remains responsive

---

## 🐛 EDGE CASES

### Edge Case 1: Empty Password
```
1. Create tournament with password
2. Set password to empty string ""
3. Save
```

**Expected:**
- ✅ Treated as no password
- ✅ All joiners are editors

---

### Edge Case 2: Special Characters in Code
```
1. Try to join with code containing special chars
2. Example: "AB@D-1234"
```

**Expected:**
- ✅ Validation rejects
- ✅ Clear error message

---

### Edge Case 3: Concurrent Match Edits
```
1. Two editors open same match
2. Both edit scores
3. Both save
```

**Expected:**
- ✅ Last save wins (Firebase behavior)
- ✅ No crash
- ✅ Data consistent

---

## ✅ FINAL CHECKLIST

### Phase 6 Features
- [ ] Firebase service creates tournaments
- [ ] 8-digit codes generated correctly
- [ ] Tournaments save to Firestore
- [ ] Join screen works
- [ ] Code validation works
- [ ] Password protection works
- [ ] Real-time sync works
- [ ] Creator has admin access
- [ ] Editors can edit matches
- [ ] Viewers are read-only
- [ ] Live tournament screen loads
- [ ] Error handling works
- [ ] Network errors handled
- [ ] Multiple tournaments supported
- [ ] Code auto-formatting works

### All Phases (0-6)
- [ ] Tournament creation works (all types)
- [ ] Generation algorithms correct
- [ ] Standings calculate correctly
- [ ] Match scoring works
- [ ] Validation prevents errors
- [ ] UI is responsive
- [ ] Online/offline both work
- [ ] Real-time sync reliable
- [ ] Permissions enforced
- [ ] No critical bugs

---

## 🎊 SUCCESS CRITERIA

Phase 6 is successful if:
1. ✅ Online tournaments create successfully
2. ✅ 8-digit codes are unique and valid
3. ✅ Joining tournaments works
4. ✅ Password protection works correctly
5. ✅ Real-time sync is reliable
6. ✅ Permissions are enforced
7. ✅ Error handling is robust
8. ✅ Integration with Phases 0-5 works
9. ✅ No critical bugs
10. ✅ Performance is acceptable

---

## 📝 NOTES

### Known Limitations
- No "convert offline to online" feature yet
- No tournament deletion UI (admin only via Firebase)
- No tournament history/continue feature yet (Phase 7)

### Future Enhancements (Phase 7+)
- Local storage for offline tournaments
- Tournament history
- Continue from saved state
- Export/import functionality
- Share tournament link
- Push notifications for updates

---

## 🚀 READY FOR TESTING!

All Phase 6 features are implemented and ready for comprehensive testing. Follow this guide to verify all functionality works correctly.

**Happy Testing! 🎾🏆**
