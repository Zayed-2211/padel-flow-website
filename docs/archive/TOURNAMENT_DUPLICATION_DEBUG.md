# 🔍 TOURNAMENT DUPLICATION DEBUG GUIDE

## Issue Description
When creating a mixer tournament with "online" checked, it appears 2 tournaments are created instead of 1.

---

## Hypothesis

### Possible Cause 1: Local + Firebase Storage Confusion
- Tournament saved locally to SharedPreferences
- Tournament also saved to Firebase
- User sees both and thinks there are 2 tournaments

**Evidence**: 
- Local: `padelTournamentState` in SharedPreferences
- Firebase: Document in `tournaments` collection

**Solution**: This is normal behavior - one is local backup, one is online

### Possible Cause 2: Duplicate Firebase Document
- Firebase `createTournament()` creates 2 documents
- Both have same game code or different codes

**Evidence**: Check Firebase console

**Solution**: Add deduplication logic

### Possible Cause 3: Tournament Saved Twice in Firebase
- Initial save without game code
- Second save with game code
- Both appear as separate documents

**Evidence**: Check Firebase timestamps

**Solution**: Use update instead of set for second save

---

## DEBUG STEPS

### Step 1: Check Local Storage

```bash
# Open Flutter DevTools
flutter pub global activate devtools
devtools

# Then in app:
# 1. Create a test tournament with online checked
# 2. In DevTools, check SharedPreferences
# 3. Look for:
#    - padelTournamentState (should have 1 entry)
#    - padelTournamentsHistory (should have previous tournaments)
```

### Step 2: Check Firebase Console

```
1. Go to Firebase Console
2. Select project: padel-manager-47248
3. Go to Firestore Database
4. Check "tournaments" collection
5. Create a test tournament with online checked
6. Count documents:
   - Should be: 1 document
   - If 2: Duplication bug confirmed
   - If 1: Issue is elsewhere
```

### Step 3: Check Game Codes

```
If 2 documents exist:
- Check if they have same game code (BUG)
- Check if they have different game codes (DIFFERENT BUG)
- Check timestamps (when were they created)
```

### Step 4: Check Tournament Screen

```
1. After creating tournament
2. Go to tournament screen
3. Check if:
   - 1 tournament is displayed (correct)
   - 2 tournaments are displayed (bug)
   - Same tournament shown twice (UI bug)
```

---

## CODE FLOW ANALYSIS

### Current Tournament Creation Flow:

```
_startTournament()
  │
  ├─ Generate tournament state in memory
  │  └─ state = TournamentState(...)
  │
  ├─ Save to local storage (SAVE #1)
  │  └─ prefs.setString('padelTournamentState', jsonEncode(state.toJson()))
  │
  ├─ If online && Firebase initialized:
  │  │
  │  ├─ Create in Firebase (SAVE #2)
  │  │  └─ tournamentService.createTournament(state)
  │  │     └─ _firestore.collection('tournaments').doc(gameCode).set({...})
  │  │
  │  ├─ Get game code from Firebase
  │  │  └─ gameCode = "ABC123"
  │  │
  │  ├─ Update state with game code
  │  │  └─ state.gameCode = gameCode
  │  │
  │  └─ Update local storage (SAVE #3)
  │     └─ prefs.setString('padelTournamentState', jsonEncode(state.toJson()))
  │
  └─ Navigate to tournament screen
```

### Potential Issues:

1. **SAVE #2 might be creating 2 documents**
   - Check `createTournament()` in `tournament_firebase_service.dart`
   - Verify only 1 `.set()` call

2. **SAVE #3 might be creating another document**
   - Unlikely since it's updating local storage
   - But check if there's a Firebase sync happening

3. **Tournament history might be showing both**
   - Check if history includes current tournament
   - Might appear as 2 when viewing history

---

## INSPECTION CHECKLIST

### Firebase Console:
- [ ] Open tournaments collection
- [ ] Create test tournament online
- [ ] Count total documents (should be 1)
- [ ] Check document fields:
  - [ ] gameCode exists
  - [ ] creatorId exists
  - [ ] tournamentData exists
  - [ ] createdAt exists
- [ ] Check if document was updated (check timestamps)

### Local Storage:
- [ ] Open DevTools
- [ ] Check SharedPreferences
- [ ] Look for `padelTournamentState`
- [ ] Verify it has gameCode after creation
- [ ] Check `padelTournamentsHistory`

### App UI:
- [ ] After creating tournament, check tournament screen
- [ ] Verify only 1 tournament is active
- [ ] Check history screen
- [ ] Count how many tournaments appear

---

## LIKELY DIAGNOSIS

Based on code analysis, the most likely scenario is:

**NOT A BUG** - User confusion between:
1. **Local tournament** (saved to device)
2. **Online tournament** (saved to Firebase)

Both are shown because:
- Local copy is for offline access
- Firebase copy is for sharing/joining
- Both are valid and necessary

**However**, if Firebase console shows 2 documents with same game code, then it IS a bug.

---

## VERIFICATION COMMAND

To verify if it's a real bug:

```
1. Create tournament with online checked
2. Note the game code (e.g., "ABC123")
3. Open Firebase Console
4. Go to tournaments collection
5. Search for documents with that game code
6. Count results:
   - 1 result = NOT A BUG (working as intended)
   - 2+ results = BUG (needs fixing)
```

---

## IF BUG IS CONFIRMED

### Fix Option 1: Deduplicate on Read
```dart
// In tournament_firebase_service.dart
Future<Map<String, dynamic>?> getTournament(String gameCode) async {
  final docs = await _firestore
    .collection('tournaments')
    .where('gameCode', isEqualTo: gameCode)
    .limit(1)  // Only get first one
    .get();
  
  if (docs.docs.isEmpty) return null;
  return docs.docs.first.data();
}
```

### Fix Option 2: Prevent Duplicate on Write
```dart
// In tournament_firebase_service.dart
Future<String> createTournament(...) async {
  final gameCode = await generateUniqueGameCode();
  
  // Check if already exists
  final existing = await _firestore
    .collection('tournaments')
    .doc(gameCode)
    .get();
  
  if (existing.exists) {
    // Generate new code
    return createTournament(...);
  }
  
  // Create only once
  await _firestore.collection('tournaments').doc(gameCode).set({...});
  return gameCode;
}
```

### Fix Option 3: Use Transaction
```dart
Future<String> createTournament(...) async {
  return _firestore.runTransaction((transaction) async {
    final gameCode = await generateUniqueGameCode();
    
    transaction.set(
      _firestore.collection('tournaments').doc(gameCode),
      {...}
    );
    
    return gameCode;
  });
}
```

---

## TESTING AFTER FIX

```
1. Create 5 test tournaments online
2. Check Firebase console
3. Verify exactly 5 documents exist
4. Verify each has unique game code
5. Verify each has correct data
6. Join one tournament
7. Verify it loads correctly
8. Verify no duplicates in history
```

---

## SUMMARY

**Current Status**: NEEDS VERIFICATION

**Next Action**: Check Firebase console to confirm if bug exists

**If Bug Exists**: Apply one of the fixes above

**If No Bug**: User confusion - document that both local and Firebase copies are normal

---

**Recommendation**: Before major updates, verify this bug and fix if needed.
