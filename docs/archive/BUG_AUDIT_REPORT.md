# 🐛 BUG AUDIT REPORT

## Issue 1: Mixer Tournament Creation - Possible Duplicate

### Description:
When creating a mixer tournament with "online" checked, 2 tournaments appear to be created.

### Root Cause Analysis:
The tournament creation flow:
1. Tournament is generated in memory
2. Tournament is saved locally to SharedPreferences
3. If online is checked:
   - Tournament is sent to Firebase
   - Game code is received
   - Tournament is updated locally with game code
   - Tournament is updated in Firebase

**Potential Issue**: The tournament might be appearing twice because:
- One instance in local storage (offline copy)
- One instance in Firebase (online copy)

OR there might be a duplicate write happening in Firebase.

### Current Code Flow:
```
_startTournament()
  ├─ Generate tournament state
  ├─ Save to local (SharedPreferences)
  ├─ If online:
  │  ├─ Create in Firebase (generates game code)
  │  ├─ Update local with game code
  │  └─ Update Firebase with game code
  └─ Navigate to tournament screen
```

### Verification Needed:
- [ ] Check if 2 documents are created in Firebase `tournaments` collection
- [ ] Check if local storage has duplicate entries
- [ ] Verify if the issue happens in offline mode too

### Recommended Fix:
Need to check:
1. Firebase console - does it show 2 tournament documents?
2. Local storage - does SharedPreferences have duplicates?
3. If Firebase has duplicates, add deduplication logic

---

## Issue 2: Offline Tournament Creation

### Status:
Need to verify if offline tournaments also create duplicates.

### Test Case:
1. Create mixer tournament
2. DO NOT check "online"
3. Check if only 1 tournament is created locally

---

## Other Potential Bugs Found During Audit:

### 1. Google Sign-In Removed ✅
- Replaced with email/password authentication
- Login dialog added to home screen
- google_sign_in dependency removed from pubspec.yaml

### 2. Authentication Service Updated ✅
- Removed Google Sign-In methods
- Added `signUpWithEmail()` method
- Added `signInWithEmail()` method
- Kept `signOut()` method

### 3. Home Screen Updated ✅
- Replaced Google Sign-In button with email/password dialog
- Dialog supports both Sign In and Sign Up modes
- User avatar shows in top-left when logged in
- Sign Out option in dropdown menu

---

## Testing Checklist:

### Email/Password Authentication:
- [ ] Sign up with email and password works
- [ ] Sign in with email and password works
- [ ] Sign out works
- [ ] User avatar appears when logged in
- [ ] User info shows in dropdown menu
- [ ] Error messages display correctly

### Tournament Creation Bug:
- [ ] Create online mixer tournament - check if 1 or 2 created
- [ ] Create offline mixer tournament - check if 1 or 2 created
- [ ] Create online team tournament - check if 1 or 2 created
- [ ] Create offline team tournament - check if 1 or 2 created
- [ ] Check Firebase console for duplicate documents
- [ ] Check local storage for duplicates

### General App Functionality:
- [ ] Home screen loads correctly
- [ ] Tournament setup screen works
- [ ] Tournament screen displays matches
- [ ] Match editing works
- [ ] Tournament history works
- [ ] Joining tournaments works
- [ ] Auto-sorting works
- [ ] Statistics display correctly

---

## Next Steps:

1. **Verify Tournament Duplication**:
   - Open Firebase console
   - Create a test tournament with online checked
   - Count documents in `tournaments` collection
   - Check if 1 or 2 documents exist

2. **Fix if Needed**:
   - If 2 documents: Add deduplication logic
   - If 1 document: Issue might be UI-related (showing same tournament twice)

3. **Test All Scenarios**:
   - Online mixer
   - Offline mixer
   - Online team
   - Offline team
   - Join existing tournament
   - Edit tournament
   - End tournament

---

## Code Changes Made:

### 1. `lib/services/auth_service.dart`
- Removed Google Sign-In
- Added email/password methods
- Updated user document creation

### 2. `lib/main.dart`
- Updated `_HomeScreenState` with email/password login
- Added `_showLoginDialog()` method
- Updated login button to call new dialog
- Removed `_handleGoogleSignIn()` method

### 3. `pubspec.yaml`
- Removed `google_sign_in: ^6.2.1`

---

## Files to Review:

1. **Tournament Creation**:
   - `lib/main.dart` - `_startTournament()` method
   - `lib/services/tournament_firebase_service.dart` - `createTournament()` method

2. **Authentication**:
   - `lib/services/auth_service.dart` - Auth methods
   - `lib/main.dart` - Login UI

3. **Firebase**:
   - `firestore.rules` - Security rules
   - Firebase Console - Check for duplicate documents

---

## Summary:

✅ **Completed**:
- Email/password authentication implemented
- Google Sign-In removed
- Login dialog added to home screen

⚠️ **Needs Investigation**:
- Tournament duplication bug (1 or 2 tournaments created?)
- Offline tournament behavior
- Team tournament behavior

🔍 **Recommended Actions**:
1. Test tournament creation with Firebase console open
2. Check if 1 or 2 documents are created
3. If 2 documents, implement deduplication
4. Run full app audit for other bugs
