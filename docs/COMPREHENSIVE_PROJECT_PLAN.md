# 🎾 PADEL MANAGER - COMPREHENSIVE PROJECT ANALYSIS & IMPROVEMENT PLAN

**Generated**: November 26, 2025  
**Project Version**: 1.0.0  
**Analysis Scope**: Full codebase review covering bugs, enhancements, optimizations, and Firebase cost efficiency

---

## 📋 TABLE OF CONTENTS

1. [Project Overview](#1-project-overview)
2. [Architecture Analysis](#2-architecture-analysis)
3. [Bug Report](#3-bug-report)
4. [Enhancement Proposals](#4-enhancement-proposals)
5. [Performance Optimizations](#5-performance-optimizations)
6. [Firebase Cost Optimization](#6-firebase-cost-optimization)
7. [Style System Refactoring](#7-style-system-refactoring)
8. [Implementation Priority](#8-implementation-priority)
9. [Technical Debt](#9-technical-debt)

---

## 1. PROJECT OVERVIEW

### 1.1 Application Description
Padel Manager is a Flutter application for managing padel tournaments. It supports:
- **Mixer Tournaments**: Players rotate and mix partners across matches
- **Team Tournaments**: Fixed teams compete in various formats
  - Round Robin
  - Single Elimination Knockout
  - Group Stage + Knockout

### 1.2 Tech Stack
| Component | Technology |
|-----------|------------|
| Framework | Flutter 3.7.2+ |
| Language | Dart |
| Backend | Firebase (Firestore, Auth) |
| Local Storage | SharedPreferences |
| State Management | StatefulWidget + setState |

### 1.3 File Structure Summary
```
lib/
├── main.dart                    (2,753 lines) - Mixer tournament + app entry
├── tournament_screen.dart       (102,839 bytes) - Mixer tournament screen
├── app_theme.dart               (261 lines) - Design system
├── models/
│   └── team_tournament_models.dart (1,041 lines) - All data models
├── screens/                     (9 files, ~244KB total)
├── services/                    (17 files, ~102KB total)
└── widgets/                     (13 files, ~133KB total)
```

### 1.4 Feature Completeness
| Feature | Status | Notes |
|---------|--------|-------|
| Round Robin | ✅ Complete | Full functionality |
| Knockout | ✅ Complete | With third-place match |
| Group+Knockout | ✅ Complete | Auto-qualification logic |
| Real-time Sync | ✅ Complete | Firebase StreamBuilder |
| Offline Mode | ✅ Complete | SharedPreferences |
| Role-based Access | ✅ Complete | Admin/Editor/Viewer |
| Status Auto-update | ✅ Complete | Cascading status changes |
| Tie-breaker System | ✅ Complete | Points → GD → GW |

---

## 2. ARCHITECTURE ANALYSIS

### 2.1 Data Flow Pattern
```
[Firebase Firestore]
        ↓ StreamBuilder
[TeamTournamentState]
        ↓ Props
[Screen Widgets]
        ↓ Callbacks (onUpdate)
[Parent Screen] → Firebase Update
```

### 2.2 State Management Issues
**Current**: Using `setState` with local state copies in each screen

**Problems Identified**:
1. Multiple copies of tournament state exist simultaneously
2. Deep nested updates require full state reconstruction
3. No centralized state management (Provider defined but unused)

### 2.3 Model Layer Analysis
**Strengths**:
- Clean separation of models
- `copyWith` methods on all major models
- Proper JSON serialization/deserialization
- Null-safe backward compatibility

**Weaknesses**:
- Large monolithic `TeamTournamentState` model
- No computed properties for standings (recalculated every build)
- Some redundant enum values (legacy compatibility)

---

## 3. BUG REPORT

### 3.1 CRITICAL BUGS

#### BUG-001: Match copyWith Doesn't Clear Result
**Severity**: High  
**Location**: `team_tournament_models.dart` line 466-504  
**Description**: The `copyWith` method cannot set `result` to `null` once set, making it impossible to properly "undo" a match result.

```dart
// Current problematic code
TeamMatch copyWith({
  MatchResult? result,  // Can't pass null to clear it
}) {
  return TeamMatch(
    result: result ?? this.result,  // Always falls back to existing
  );
}
```

**Fix Required**: Add nullable wrapper or explicit clear flag

---

#### BUG-002: Winner Advancement Race Condition
**Severity**: High  
**Location**: `winner_advancement_service.dart`  
**Description**: When two semi-final matches complete near-simultaneously, both may try to advance winners/losers, potentially causing data inconsistency.

**Fix Required**: Add mutex/transaction for advancement operations

---

#### BUG-003: Third Place Match Team ID Collision
**Severity**: Medium  
**Location**: `knockout_generator.dart` line 169-185  
**Description**: TBD teams use negative IDs calculated as `-1000 - matchIdCounter`, but multiple TBD teams can get similar IDs causing comparison issues.

```dart
teamHome: Team(
  teamId: -1000 - matchIdCounter,  // Potential collision
  teamName: 'Semi-Final Loser 1',
```

**Fix Required**: Use UUIDs or more unique negative ID scheme

---

### 3.2 MEDIUM BUGS

#### BUG-004: MatchStatus.completed vs MatchStatus.finished Inconsistency
**Severity**: Medium  
**Location**: Multiple files  
**Description**: Code inconsistently checks for `completed` vs `finished` status. Both represent the same state but different parts of the app check different values.

**Files Affected**:
- `standings_calculator.dart`: checks both
- `stage_card_widget.dart`: checks both
- `team_tournament_screen.dart`: checks only `completed`

**Fix Required**: Consolidate to single status or add explicit equivalence check

---

#### BUG-005: Group Status Not Persisted on First Save
**Severity**: Medium  
**Location**: `group_edit_dialog.dart`  
**Description**: When creating a group, the initial status is `RoundStatus.tbd` but the `toJson` conversion uses string split which may not match `fromJson`.

```dart
// toJson: status.toString().split('.').last → "tbd"
// But RoundStatusExtension.fromJson expects exact match
```

---

#### BUG-006: Infinite Loop Potential in StandingsCalculator
**Severity**: Medium  
**Location**: `standings_calculator.dart` line 32-97  
**Description**: If `teamHome.teamId == teamAway?.teamId` (shouldn't happen but no guard), the loop processes incorrectly.

**Fix Required**: Add guard clause for same-team matches

---

### 3.3 LOW BUGS

#### BUG-007: Keyboard Not Dismissing on Dialog Close
**Severity**: Low  
**Location**: Various dialog widgets  
**Description**: When closing dialogs with text fields, keyboard sometimes persists.

**Fix Required**: Add `FocusScope.of(context).unfocus()` on dialog close

---

#### BUG-008: Pull-to-Refresh Doesn't Update Offline Data
**Severity**: Low  
**Location**: `team_tournament_screen.dart`  
**Description**: `_refreshTournament()` returns empty Future for offline tournaments, giving no feedback.

---

#### BUG-009: Date Picker Shows Past Dates
**Severity**: Low  
**Location**: `match_edit_dialog.dart`, `round_edit_dialog.dart`  
**Description**: Date picker allows selecting past dates for scheduling.

**Fix Required**: Set `firstDate: DateTime.now()` for future scheduling

---

#### BUG-010: Missing Dispose for StreamSubscription
**Severity**: Low  
**Location**: Various screens  
**Description**: Some screens create stream subscriptions but don't properly dispose them in all code paths.

---

## 4. ENHANCEMENT PROPOSALS

### 4.1 HIGH PRIORITY ENHANCEMENTS

#### ENH-001: Undo/Redo for Match Results
**Priority**: High  
**Effort**: Medium (2-3 days)  
**Description**: Allow undoing match result entries, especially important for knockout tournaments where advancing wrong winners is problematic.

**Implementation**:
1. Add `previousResult` field to `TeamMatch`
2. Create `UndoService` with stack-based history
3. Add undo button to match detail screen

---

#### ENH-002: Tournament Status Dashboard
**Priority**: High  
**Effort**: Low (1 day)  
**Description**: Add a summary view showing:
- Overall completion percentage
- Matches by status (TBD, Scheduled, Playing, Finished)
- Teams with most wins
- Next scheduled matches

---

#### ENH-003: Match Notifications/Reminders
**Priority**: High  
**Effort**: Medium (3-4 days)  
**Description**: Integrate local notifications for:
- Upcoming scheduled matches
- Match status changes (for viewers)
- Tournament completion

**Dependencies**: Add `flutter_local_notifications` package

---

### 4.2 MEDIUM PRIORITY ENHANCEMENTS

#### ENH-004: Export Tournament Data
**Priority**: Medium  
**Effort**: Low (1 day)  
**Description**: Export tournament to:
- PDF (standings, brackets)
- CSV (match results)
- Share image (final standings)

---

#### ENH-005: Match Notes/Comments
**Priority**: Medium  
**Effort**: Low (0.5 day)  
**Description**: Add optional notes field to matches for recording:
- Court number
- Referee name
- Special circumstances

---

#### ENH-006: Team Statistics Screen
**Priority**: Medium  
**Effort**: Medium (2 days)  
**Description**: Detailed stats per team:
- Win/loss history chart
- Head-to-head records
- Average sets won/lost
- Performance trend

---

#### ENH-007: Bracket Visualization
**Priority**: Medium  
**Effort**: High (4-5 days)  
**Description**: Visual bracket tree for knockout tournaments showing:
- Tournament bracket layout
- Connection lines between matches
- Visual winner progression

---

### 4.3 LOW PRIORITY ENHANCEMENTS

#### ENH-008: Dark/Light Theme Toggle
**Priority**: Low  
**Effort**: Medium (2 days)  
**Description**: Add light theme option for outdoor visibility.

---

#### ENH-009: Multi-language Support (i18n)
**Priority**: Low  
**Effort**: High (5+ days)  
**Description**: Support English, Arabic, Spanish initially.

---

#### ENH-010: Tournament Templates
**Priority**: Low  
**Effort**: Low (1 day)  
**Description**: Save and reuse tournament configurations.

---

## 5. PERFORMANCE OPTIMIZATIONS

### 5.1 BUILD PERFORMANCE

#### OPT-001: Excessive Widget Rebuilds
**Impact**: High  
**Location**: `team_tournament_screen.dart`  
**Issue**: Full `ListView.builder` rebuilds on any state change

**Current**:
```dart
setState(() {
  _tournament = updatedTournament;  // Triggers full rebuild
});
```

**Optimization**:
```dart
// Use ValueNotifier for specific updates
final _roundsNotifier = ValueNotifier<List<Round>>([]);

// Only rebuild affected widgets
ValueListenableBuilder<List<Round>>(
  valueListenable: _roundsNotifier,
  builder: (context, rounds, child) => RoundsList(rounds),
)
```

**Estimated Improvement**: 40-60% fewer rebuilds

---

#### OPT-002: Standings Recalculation on Every Build
**Impact**: Medium  
**Location**: `team_tournament_screen.dart` line 637-654  
**Issue**: `StandingsCalculator.calculateStandings()` called on every build, even when data unchanged.

**Current**:
```dart
Widget _buildSingleStandingsTable() {
  // Called on every build!
  final standings = StandingsCalculator.calculateStandings(
    _tournament.teams,
    allMatches,
  );
}
```

**Optimization**:
```dart
// Cache standings, recalculate only when matches change
late List<Standing> _cachedStandings;
int _lastMatchesHash = 0;

void _updateStandingsIfNeeded() {
  final currentHash = _calculateMatchesHash();
  if (currentHash != _lastMatchesHash) {
    _cachedStandings = StandingsCalculator.calculateStandings(...);
    _lastMatchesHash = currentHash;
  }
}
```

**Estimated Improvement**: 80% fewer calculations

---

#### OPT-003: Image/Icon Caching
**Impact**: Low  
**Location**: Various widget files  
**Issue**: Icons recreated on every build instead of being const

**Current**:
```dart
Icon(_getStageIcon(), color: AppTheme.primaryTeal, size: 32)
```

**Optimization**:
```dart
// Pre-define icons as static const
static const _trophyIcon = Icon(Icons.emoji_events, color: AppTheme.primaryTeal, size: 32);
```

---

### 5.2 MEMORY OPTIMIZATION

#### OPT-004: Large Tournament State in Memory
**Impact**: Medium  
**Issue**: Entire tournament state kept in memory, including all match results

**Optimization**: Implement lazy loading for match history/results:
```dart
// Only load visible rounds/stages
// Fetch match details on demand
```

---

#### OPT-005: Stream Listener Cleanup
**Impact**: Low  
**Issue**: Multiple active stream listeners for same tournament

**Optimization**: Implement singleton pattern for tournament streams

---

### 5.3 STARTUP PERFORMANCE

#### OPT-006: Firebase Initialization Blocking
**Impact**: Medium  
**Location**: `main.dart` line 50-70  
**Issue**: App waits for Firebase initialization before rendering

**Current**:
```dart
void main() async {
  await FirebaseService().initialize().timeout(...);  // Blocking
  runApp(const PadelManagerApp());
}
```

**Optimization**:
```dart
void main() {
  runApp(const PadelManagerApp());  // Start immediately
  // Initialize Firebase in background
  WidgetsBinding.instance.addPostFrameCallback((_) {
    FirebaseService().initialize();
  });
}
```

---

## 6. FIREBASE COST OPTIMIZATION

### 6.1 CURRENT USAGE ANALYSIS

**Document Structure**:
```
team_tournaments/{gameCode}
  └── tournamentData: {...}  // Entire tournament (5-50 KB)
```

**Cost Drivers**:
| Operation | Current Pattern | Cost Impact |
|-----------|----------------|-------------|
| Match update | Full doc write (~20KB) | HIGH |
| Status change | Full doc write (~20KB) | HIGH |
| Score entry | Full doc write (~20KB) | HIGH |
| Real-time sync | Full doc read (~20KB) | MEDIUM |

### 6.2 OPTIMIZATION STRATEGIES

#### FIREBASE-001: Field-Level Updates (RECOMMENDED)
**Savings**: 90-95% on writes  
**Effort**: Medium (3-4 days)  
**Risk**: Low

**Current**:
```dart
await _firestore.collection('team_tournaments').doc(gameCode).update({
  'tournamentData': tournamentData.toJson(),  // Full 20KB write
});
```

**Optimized**:
```dart
await _firestore.collection('team_tournaments').doc(gameCode).update({
  'tournamentData.stages.1.matches.2.status': 'finished',
  'tournamentData.stages.1.matches.2.result': resultJson,
});
// Only ~500 bytes written
```

---

#### FIREBASE-002: Debounced Writes
**Savings**: 70-80% on rapid changes  
**Effort**: Low (0.5 day)  
**Risk**: Low

```dart
Timer? _saveDebounceTimer;

void _debouncedSave() {
  _saveDebounceTimer?.cancel();
  _saveDebounceTimer = Timer(Duration(seconds: 2), () {
    _saveToFirebase();
  });
}
```

---

#### FIREBASE-003: Subcollections for Matches
**Savings**: 95%+ on match updates  
**Effort**: High (5+ days)  
**Risk**: Medium (migration required)

**Proposed Structure**:
```
team_tournaments/{gameCode}
  ├── (metadata, teams, settings)
  └── matches/{matchId}
      └── (individual match data)
```

**Benefits**:
- Update single match: ~200 bytes vs 20KB
- Query specific matches
- No document size limit

---

#### FIREBASE-004: Periodic Sync (30-second intervals)
**Savings**: 80-90% on writes  
**Effort**: Low (1 day)  
**Risk**: Medium (delayed visibility)

```dart
Timer.periodic(Duration(seconds: 30), (timer) {
  if (_hasUnsyncedChanges) {
    _syncToFirebase();
  }
});
```

---

#### FIREBASE-005: Optimistic UI Updates
**Savings**: 50% on reads  
**Effort**: Medium (2 days)  
**Risk**: Low

Update UI immediately, sync to Firebase in background:
```dart
void _updateMatchResult(MatchResult result) {
  // 1. Update local state immediately
  setState(() => _match = _match.copyWith(result: result));
  
  // 2. Sync to Firebase in background (non-blocking)
  _firebaseService.updateMatch(result).catchError(_handleSyncError);
}
```

---

### 6.3 COST PROJECTION

| Strategy | Implementation | Monthly Savings* |
|----------|---------------|------------------|
| Field-level updates | 3-4 days | 90% |
| Debouncing | 0.5 days | 70% |
| Subcollections | 5+ days | 95% |
| Periodic sync | 1 day | 80% |
| Optimistic UI | 2 days | 50% reads |

*Savings estimates based on typical tournament with 50 matches, 100 updates/day

### 6.4 RECOMMENDED APPROACH

**Phase 1 (Quick Wins)**:
1. Implement debouncing (0.5 days) → 70% savings
2. Implement field-level updates for match status (1 day) → additional 20%

**Phase 2 (Medium-term)**:
3. Full field-level updates (2 days)
4. Optimistic UI updates (2 days)

**Phase 3 (Long-term - if needed)**:
5. Subcollections migration for high-volume tournaments

---

## 7. STYLE SYSTEM REFACTORING

### 7.1 CURRENT STATE ANALYSIS

**Hardcoded Styles Found**:
| Category | Count | Files Affected |
|----------|-------|----------------|
| Colors | 47 | 24 files |
| Font sizes | 38 | 18 files |
| Padding/Margin | 65 | 26 files |
| Border radius | 28 | 15 files |
| Text styles | 52 | 22 files |

### 7.2 HARDCODED EXAMPLES

**Colors**:
```dart
// Scattered across codebase
color: Colors.green,                    // stage_card_widget.dart
color: Colors.orange,                   // match_results_dialog.dart
color: const Color(0xFF4CAF50),         // stage_detail_screen.dart
color: const Color(0xFFCD7F32),         // Bronze for 3rd place
color: Colors.grey,                     // multiple files
```

**Font Sizes**:
```dart
fontSize: 18,  // Headers - inconsistent
fontSize: 16,  // Body - sometimes 14, 15, 16
fontSize: 12,  // Small - sometimes 11, 12, 13
```

**Spacing**:
```dart
padding: EdgeInsets.all(16),            // Sometimes 12, 14, 16, 20
margin: EdgeInsets.symmetric(vertical: 8),  // Sometimes 4, 8, 10, 12
```

### 7.3 PROPOSED STYLE SYSTEM

#### 7.3.1 Extended AppTheme Class

```dart
// lib/app_theme.dart - ADDITIONS

class AppTheme {
  // Existing colors...
  
  // === STATUS COLORS ===
  static const Color statusTbd = Color(0xFF9E9E9E);      // Grey
  static const Color statusScheduled = Color(0xFF2196F3); // Blue
  static const Color statusPlayingNow = Color(0xFFFF9800); // Orange
  static const Color statusFinished = Color(0xFF4CAF50);   // Green
  static const Color statusCancelled = Color(0xFFF44336);  // Red
  
  // === TEAM RESULT COLORS ===
  static const Color winnerColor = Color(0xFF4CAF50);
  static const Color loserColor = Color(0xFFF44336);
  static const Color drawColor = Color(0xFFFF9800);
  
  // === SPECIAL MATCH COLORS ===
  static const Color thirdPlaceBronze = Color(0xFFCD7F32);
  static const Color finalGold = Color(0xFFFFD700);
  
  // === TEXT STYLES - EXTENDED ===
  static const TextStyle matchTeamName = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.bold,
    color: textPrimary,
  );
  
  static const TextStyle matchScore = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.bold,
    color: textPrimary,
  );
  
  static const TextStyle statusBadge = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.bold,
  );
  
  static const TextStyle cardTitle = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.bold,
    color: textPrimary,
  );
  
  static const TextStyle cardSubtitle = TextStyle(
    fontSize: 14,
    color: textSecondary,
  );
  
  // === SPACING - EXTENDED ===
  static const double cardPadding = 16.0;
  static const double cardMarginVertical = 8.0;
  static const double cardMarginHorizontal = 16.0;
  static const double dialogPadding = 24.0;
  static const double listItemSpacing = 8.0;
  
  // === COMPONENT DECORATIONS ===
  static BoxDecoration statusBadgeDecoration(Color color) {
    return BoxDecoration(
      color: color.withOpacity(0.2),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color, width: 1.5),
    );
  }
  
  static BoxDecoration matchCardDecoration({bool isWinner = false}) {
    return BoxDecoration(
      color: surfaceDark,
      borderRadius: BorderRadius.circular(borderRadiusMedium),
      border: Border.all(
        color: isWinner ? primaryTeal : borderGray,
        width: isWinner ? borderWidthMedium : borderWidthThin,
      ),
    );
  }
  
  // === STATUS HELPERS ===
  static Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'tbd': return statusTbd;
      case 'scheduled': return statusScheduled;
      case 'playingnow':
      case 'playing now': return statusPlayingNow;
      case 'finished':
      case 'completed': return statusFinished;
      case 'cancelled': return statusCancelled;
      default: return statusTbd;
    }
  }
  
  static Color getMatchStatusColor(MatchStatus status) {
    switch (status) {
      case MatchStatus.tbd: return statusTbd;
      case MatchStatus.scheduled: return statusScheduled;
      case MatchStatus.playingNow:
      case MatchStatus.inProgress: return statusPlayingNow;
      case MatchStatus.finished:
      case MatchStatus.completed: return statusFinished;
      case MatchStatus.cancelled: return statusCancelled;
      case MatchStatus.pending: return statusTbd;
    }
  }
}
```

### 7.4 REFACTORING PLAN

#### Phase 1: Create Extended Theme (1 day)
1. Add all new constants to `app_theme.dart`
2. Add helper methods for dynamic styling
3. Add documentation comments

#### Phase 2: Refactor Widgets (2-3 days)
1. `stage_card_widget.dart` - Replace 8 hardcoded values
2. `stage_detail_screen.dart` - Replace 12 hardcoded values
3. `match_card_widget.dart` - Replace 10 hardcoded values
4. `round_card_widget.dart` - Replace 8 hardcoded values
5. `group_card_widget.dart` - Replace 7 hardcoded values

#### Phase 3: Refactor Dialogs (1-2 days)
1. `match_results_dialog.dart` - Replace 15 hardcoded values
2. `match_edit_dialog.dart` - Replace 12 hardcoded values
3. `round_edit_dialog.dart` - Replace 10 hardcoded values
4. `stage_edit_dialog.dart` - Replace 8 hardcoded values
5. `group_edit_dialog.dart` - Replace 8 hardcoded values

#### Phase 4: Refactor Screens (2-3 days)
1. `team_tournament_screen.dart` - Replace 25+ hardcoded values
2. `stage_detail_screen.dart` - Replace 15 hardcoded values
3. `round_detail_screen.dart` - Replace 15 hardcoded values
4. `group_detail_screen.dart` - Replace 12 hardcoded values
5. `team_match_detail_screen.dart` - Replace 18 hardcoded values

### 7.5 BEFORE/AFTER EXAMPLES

**Status Badge - Before**:
```dart
Container(
  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
  decoration: BoxDecoration(
    color: Colors.green.withOpacity(0.2),
    borderRadius: BorderRadius.circular(12),
    border: Border.all(color: Colors.green, width: 1.5),
  ),
  child: Text(
    status,
    style: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.bold,
      color: Colors.green,
    ),
  ),
)
```

**Status Badge - After**:
```dart
Container(
  padding: const EdgeInsets.symmetric(
    horizontal: AppTheme.spacingSmall + 4,
    vertical: AppTheme.spacingXSmall + 2,
  ),
  decoration: AppTheme.statusBadgeDecoration(
    AppTheme.getStatusColor(status),
  ),
  child: Text(
    status,
    style: AppTheme.statusBadge.copyWith(
      color: AppTheme.getStatusColor(status),
    ),
  ),
)
```

---

## 8. IMPLEMENTATION PRIORITY

### 8.1 PRIORITY MATRIX

| Item | Impact | Effort | Priority |
|------|--------|--------|----------|
| BUG-001: copyWith null result | High | Low | P1 |
| BUG-002: Winner race condition | High | Medium | P1 |
| BUG-004: Status inconsistency | Medium | Low | P1 |
| FIREBASE-001: Field-level updates | High | Medium | P1 |
| FIREBASE-002: Debouncing | High | Low | P1 |
| OPT-002: Cache standings | Medium | Low | P2 |
| ENH-002: Status dashboard | High | Low | P2 |
| STYLE: Phase 1-2 | Medium | Medium | P2 |
| ENH-001: Undo/Redo | High | Medium | P2 |
| BUG-003: Team ID collision | Medium | Low | P3 |
| ENH-004: Export data | Medium | Low | P3 |
| STYLE: Phase 3-4 | Low | Medium | P3 |
| ENH-007: Bracket visualization | Medium | High | P4 |
| FIREBASE-003: Subcollections | High | High | P4 |

### 8.2 SPRINT PLAN

#### Sprint 1 (Week 1): Critical Fixes + Quick Wins
- [ ] BUG-001: Fix copyWith null result
- [ ] BUG-004: Consolidate status checks
- [ ] FIREBASE-002: Implement debouncing
- [ ] FIREBASE-001: Field-level updates (partial)

#### Sprint 2 (Week 2): Performance + Firebase
- [ ] FIREBASE-001: Complete field-level updates
- [ ] OPT-002: Cache standings calculations
- [ ] BUG-002: Winner advancement transaction
- [ ] OPT-001: ValueNotifier optimization (partial)

#### Sprint 3 (Week 3): Style Refactoring
- [ ] STYLE Phase 1: Extended theme
- [ ] STYLE Phase 2: Widget refactoring
- [ ] ENH-002: Status dashboard

#### Sprint 4 (Week 4): Enhancements
- [ ] STYLE Phase 3-4: Dialogs + Screens
- [ ] ENH-001: Undo/Redo system
- [ ] ENH-004: Export functionality

---

## 9. TECHNICAL DEBT

### 9.1 IDENTIFIED DEBT

| Item | Type | Impact | Location |
|------|------|--------|----------|
| main.dart 2,753 lines | Code smell | Maintainability | main.dart |
| tournament_screen.dart ~3,000 lines | Code smell | Maintainability | tournament_screen.dart |
| Unused Provider dependency | Dead code | Bundle size | pubspec.yaml |
| Legacy MatchStatus values | Tech debt | Confusion | team_tournament_models.dart |
| Duplicate TBD team creation | DRY violation | Bug risk | knockout_generator.dart |
| Hardcoded strings | i18n blocker | Localization | Multiple files |

### 9.2 REFACTORING RECOMMENDATIONS

1. **Split main.dart**: Extract mixer tournament to separate files
2. **Extract constants**: Move magic numbers to AppTheme
3. **Remove unused code**: Clean up legacy status values
4. **Add tests**: Current test coverage ~0%
5. **Document public APIs**: Add dartdoc comments

---

## NEXT STEPS

This document will be updated as implementation progresses. Each section has been designed to be independently actionable.

**Immediate Actions**:
1. Review bug priorities with team
2. Begin Firebase optimization (highest ROI)
3. Start style system refactoring
4. Create test plan for critical bugs

---

*Document maintained by: Development Team*  
*Last updated: November 26, 2025*
