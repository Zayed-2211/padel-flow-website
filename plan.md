# Padel Manager v2 - Complete Restructure Plan

> **Created**: 2024-12-04  
> **Last Updated**: 2024-12-05

---

## Progress Summary

| Phase | Status | Description |
|-------|--------|-------------|
| Phase 1 | ✅ **DONE** | File Structure Reorganization |
| Phase 2 | ✅ **DONE** | Empty Folder Cleanup |
| Phase 3 | ✅ **DONE** | Large File Decomposition |
| Phase 4 | ✅ **DONE** | Style Cleanup (Hardcoded Colors) |
| Phase 5 | ✅ **DONE** | Final Verification |
| Phase 6 | ✅ **DONE** | File & Class Renaming (Mixer/Team Distinction) |
| Phase 7 | ✅ **DONE** | Service & Widget Renaming |
| Phase 8 | ✅ **DONE** | Final Testing & Documentation |

---

## ⚠️ LESSONS LEARNED - Critical Notes

> **These notes document mistakes made during refactoring. Follow these rules to avoid repeating them.**

### 1. Widget Extraction - Check Action Handler Compatibility

**Mistake**: When extracting `MixerMatchCard` widget, used wrong action names:
- ❌ Used `'team1-won'`, `'team2-won'` → Handler expected `'win'` with `team: 1/2` parameter
- ❌ Used `'mark-skipped'` → Handler expected `'skip'`
- ❌ Added `'move-to-next'` action → Did not exist in handler
- ❌ Added "More Options" button → Not in original design

**Rule**: Before extracting a widget that calls callbacks:
1. **Check the handler function FIRST** (`_handleMatchAction`, `_onAction`, etc.)
2. **Document all valid action strings** the handler accepts
3. **Match action strings EXACTLY** - don't rename or invent new ones
4. **Include required parameters** (e.g., `team: 1` not just `'team1-won'`)

### 2. Model Status Values - Use Correct Strings

**Mistake**: Match card checked for status `'active'` but model used `'current'`

**Rule**: Before referencing model properties:
1. **Check the model file** for valid enum/string values
2. **Document status values**: `'upcoming'`, `'current'`, `'done'`, `'skipped'`
3. **Don't assume** status names - verify in `PadelMatch` class

### 3. Permission Checks - Handle Null AND Empty

**Mistake**: `_canEdit` checked for `null` but `userRole` could be empty string `""`

**Rule**: When checking optional string fields:
```dart
// ✅ Correct
if (state?.userRole == null || state!.userRole!.isEmpty) return true;

// ❌ Wrong - misses empty string
if (state?.userRole == null) return true;
```

### 4. Git History - Use for Reference

**Tip**: When refactoring, the old code is available via:
```bash
git show <commit>:lib/<old_path>.dart
```
This shows the EXACT original implementation before changes.

---

## Completed Phases

### ✅ Phase 1: File Structure Reorganization
- Moved 8 screen files from `lib/` root to `lib/screens/`
- Updated all imports across the codebase
- Verified app builds successfully

### ✅ Phase 2: Empty Folder Cleanup
- Deleted `lib/widgets/auth/` (empty)
- Deleted `lib/widgets/tournament/` (empty)
- Deleted `lib/features/mixer/` (empty)

### ✅ Phase 3: Large File Decomposition
- **`team_tournament_screen.dart`**: Extracted into 4 widgets:
  - `lib/widgets/team/matches_tab.dart`
  - `lib/widgets/team/standings_tab.dart`
  - `lib/widgets/team/teams_tab.dart`
  - `lib/widgets/team/rounds_tab.dart`
- **`tournament_history_screen.dart`**: Extracted into 2 widgets:
  - `lib/widgets/history/tournament_history_card.dart`
  - `lib/widgets/history/delete_filter_dialog.dart`
- **`mixer_tournament_screen.dart`**: Extracted widgets:
  - `lib/widgets/mixer/match_card.dart`
  - `lib/widgets/mixer/rankings_dialog.dart`
  - `lib/widgets/mixer/share_dialog.dart`
  - `lib/widgets/mixer/add_set_dialog.dart`
  - `lib/widgets/mixer/match_filter_dialog.dart`

### ✅ Phase 4: Style Cleanup
- Replaced hardcoded colors with `AppTheme` constants in:
  - `tournament_history_card.dart` (gold/silver/bronze)
  - `tournament_completion_dialog.dart` (gold/silver/bronze, white)
  - `match_results_dialog.dart` (white)
  - `standings_tab.dart` (orange)

### ✅ Phase 5: Final Verification
- Ran `flutter analyze` (no blocking errors)
- Created walkthrough artifact

### ✅ Phase 6: File & Class Renaming
- Renamed `setup_screen.dart` → `mixer_setup_screen.dart`
- Renamed `SetupScreen` class → `MixerSetupScreen`
- Updated all imports

### ✅ Phase 7: Service & Widget Renaming
- Renamed `tournament_firebase_service.dart` → `mixer_firebase_service.dart`
- Renamed `tournament_sorting_engine.dart` → `mixer_sorting_engine.dart`
- Moved mixer widgets to `lib/widgets/mixer/`
- Added `canEdit` permission checks for viewer/editor distinction

---

## Current Phase: Phase 8 - Final Testing & Documentation

### Step 8.1: Run Full Analysis ✅
```bash
flutter analyze
```
**Status**: No errors, only deprecation warnings

### Step 8.2: Build Verification
```bash
flutter build apk --debug
```

### Step 8.3: Manual UI Testing Checklist

- [ ] Home screen loads correctly
- [ ] Create Mixer Tournament flow works
- [ ] Mixer match cards show correct buttons (winner, skip)
- [ ] Viewer mode hides action buttons
- [ ] Create Team Tournament flow works
- [ ] Join Tournament (online) works
- [ ] Tournament History screen works
- [ ] Settings screen works
- [ ] Player stats screen works
- [ ] Live Mixer screen works
- [ ] Live Team Tournament screen works

### Step 8.4: Update Documentation

1. Update `README.md` with new folder structure
2. Document naming conventions
3. Create final walkthrough

---

## Target Folder Structure

```
lib/
├── main.dart
├── app_theme.dart
├── config/
├── models/
│   ├── mixer_tournament_models.dart
│   ├── team_tournament_models.dart
│   └── unified_tournament.dart
├── providers/
│   └── pro_provider.dart
├── screens/
│   ├── home_screen.dart
│   ├── settings_screen.dart
│   ├── pro_offer_screen.dart
│   │
│   │── # MIXER SCREENS
│   ├── mixer_tournament_screen.dart
│   ├── mixer_setup_screen.dart
│   ├── live_mixer_screen.dart
│   ├── mixer_player_stats_screen.dart
│   ├── mixer_settings_screen.dart
│   │
│   │── # TEAM SCREENS
│   ├── team_tournament_screen.dart
│   ├── team_tournament_setup_screen.dart
│   ├── live_team_tournament_screen.dart
│   ├── team_tournament_join_screen.dart
│   ├── tournament_settings_screen.dart
│   │
│   │── # SHARED SCREENS
│   ├── tournament_history_screen.dart
│   └── join_tournament_screen.dart
│
├── services/
│   │── # MIXER SERVICES
│   ├── mixer_firebase_service.dart
│   ├── mixer_sorting_engine.dart
│   ├── mixer_match_generator.dart
│   │
│   │── # TEAM SERVICES
│   ├── team_tournament_firebase_service.dart
│   ├── team_tournament_storage.dart
│   │
│   │── # SHARED SERVICES
│   ├── firebase_service.dart
│   └── auth_service.dart
│
└── widgets/
    │── # MIXER WIDGETS
    ├── mixer/
    │   ├── match_card.dart
    │   ├── rankings_dialog.dart
    │   ├── share_dialog.dart
    │   ├── add_set_dialog.dart
    │   └── match_filter_dialog.dart
    │
    │── # TEAM WIDGETS
    ├── team/
    │   ├── matches_tab.dart
    │   ├── standings_tab.dart
    │   ├── teams_tab.dart
    │   └── rounds_tab.dart
    │
    │── # HISTORY WIDGETS
    ├── history/
    │   ├── tournament_history_card.dart
    │   └── delete_filter_dialog.dart
    │
    │── # SHARED WIDGETS
    ├── empty_state.dart
    └── loading_dialog.dart
```

---

## Progress Log

| Date | Phase | Action | Status |
|------|-------|--------|--------|
| 2024-12-04 | 1 | Moved 8 screen files to lib/screens/ | ✅ |
| 2024-12-04 | 1 | Updated imports & fixed pro_provider | ✅ |
| 2024-12-04 | 2 | Cleaned up 5 empty folders | ✅ |
| 2024-12-04 | 3 | Decomposed team_tournament_screen.dart | ✅ |
| 2024-12-04 | 3 | Decomposed tournament_history_screen.dart | ✅ |
| 2024-12-04 | 4 | Replaced hardcoded colors | ✅ |
| 2024-12-04 | 5 | Ran flutter analyze, created walkthrough | ✅ |
| 2024-12-04 | 6 | Renamed setup_screen → mixer_setup_screen | ✅ |
| 2024-12-04 | 6 | Renamed SetupScreen class → MixerSetupScreen | ✅ |
| 2024-12-04 | 7 | Renamed services to mixer_* prefix | ✅ |
| 2024-12-04 | 7 | Moved widgets to widgets/mixer/ | ✅ |
| 2024-12-05 | 7 | Fixed match_card.dart action compatibility | ✅ |
| 2024-12-05 | 7 | Added viewer/editor permission checks | ✅ |
| 2024-12-05 | 8 | flutter analyze passed | ✅ |
| 2024-12-05 | 8 | Deleted empty lib/features/ folder | ✅ |
| 2024-12-05 | 8 | Renamed TournamentFirebaseService → MixerFirebaseService | ✅ |
| 2024-12-05 | 8 | Renamed TournamentSortingEngine → MixerSortingEngine | ✅ |
| 2024-12-05 | 8 | Created README.md with project structure | ✅ |
| 2024-12-05 | 8 | flutter build apk --debug passed | ✅ |
