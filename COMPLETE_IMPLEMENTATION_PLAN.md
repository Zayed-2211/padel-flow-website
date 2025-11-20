# 🎯 COMPLETE TOURNAMENT IMPROVEMENTS - DETAILED PLAN

## 📊 **OVERVIEW**

This plan implements 6 major improvements to the tournament system:
1. ✅ Third place match in Final stage (COMPLETED)
2. Sets/Games columns in group standings
3. Stage status with auto-updates
4. Winner auto-advancement between stages
5. Tie-breaker detection and match generation
6. Group completion logic with tie-breakers

---

## 🔄 **PHASE 1: DATA MODEL UPDATES**

### **Step 1.1: Add Stage Status Fields**
**File**: `lib/models/team_tournament_models.dart`

**Changes to Stage model**:
```dart
class Stage {
  final int stageNumber;
  final String stageName;
  final List<TeamMatch> matches;
  final RoundStatus status;           // NEW
  final DateTime? scheduledDate;      // NEW
  final String? scheduledTime;        // NEW
}
```

**Updates needed**:
- Constructor: Add new fields with defaults
- toJson(): Serialize new fields
- fromJson(): Deserialize new fields (with null safety)
- copyWith(): Add new fields

**Default values**:
- status: `RoundStatus.tbd`
- scheduledDate: `null`
- scheduledTime: `null`

---

### **Step 1.2: Add Tie-Breaker Fields to Group**
**File**: `lib/models/team_tournament_models.dart`

**Changes to Group model**:
```dart
class Group {
  // ... existing fields
  final List<TeamMatch>? tieBreakerMatches;  // NEW
  final bool hasPendingTieBreakers;          // NEW
}
```

**Updates needed**:
- Constructor: Add new fields
- toJson(): Serialize new fields
- fromJson(): Deserialize new fields
- copyWith(): Add new fields

**Default values**:
- tieBreakerMatches: `null`
- hasPendingTieBreakers: `false`

---

## 🔄 **PHASE 2: STANDINGS DISPLAY**

### **Step 2.1: Update Group Standings Table**
**File**: `lib/screens/group_detail_screen.dart`

**Current columns**:
- Team Name
- MP (Matches Played)
- W/D/L (Wins/Draws/Losses)
- Pts (Points)

**New columns to add**:
- SW (Sets Won)
- SL (Sets Lost)
- GW (Games Won)
- GL (Games Lost)

**Implementation**:
```dart
DataTable(
  columns: [
    DataColumn(label: Text('Team')),
    DataColumn(label: Text('MP')),
    DataColumn(label: Text('W')),
    DataColumn(label: Text('D')),
    DataColumn(label: Text('L')),
    DataColumn(label: Text('SW')),  // NEW
    DataColumn(label: Text('SL')),  // NEW
    DataColumn(label: Text('GW')),  // NEW
    DataColumn(label: Text('GL')),  // NEW
    DataColumn(label: Text('Pts')),
  ],
  rows: standings.map((standing) {
    return DataRow(cells: [
      DataCell(Text(standing.teamName)),
      DataCell(Text('${standing.matchesPlayed}')),
      DataCell(Text('${standing.wins}')),
      DataCell(Text('${standing.draws}')),
      DataCell(Text('${standing.losses}')),
      DataCell(Text('${standing.setsWon}')),      // NEW
      DataCell(Text('${standing.setsLost}')),     // NEW
      DataCell(Text('${standing.gamesWon}')),     // NEW
      DataCell(Text('${standing.gamesLost}')),    // NEW
      DataCell(Text('${standing.points}')),
    ]);
  }).toList(),
)
```

---

### **Step 2.2: Update Team Tournament Standings**
**File**: `lib/screens/team_tournament_screen.dart`

**Method**: `_buildGroupStandingsTabs()`

**Same changes as Step 2.1**: Add SW, SL, GW, GL columns

---

## 🔄 **PHASE 3: STAGE STATUS AUTO-UPDATES**

### **Step 3.1: Update Knockout Generator**
**File**: `lib/services/knockout_generator.dart`

**Change**: Initialize stages with default status
```dart
Stage(
  stageNumber: stageNum,
  stageName: stageNames[stageNum - 1],
  matches: currentStageMatches,
  status: RoundStatus.tbd,        // NEW
  scheduledDate: null,            // NEW
  scheduledTime: null,            // NEW
)
```

---

### **Step 3.2: Add Stage Status Calculation**
**File**: `lib/screens/stage_detail_screen.dart`

**Add method**:
```dart
RoundStatus _calculateStageStatus(Stage stage) {
  if (stage.matches.isEmpty) return RoundStatus.tbd;
  
  // Priority 1: If any match is playing now
  final anyPlayingNow = stage.matches.any((m) =>
    m.status == MatchStatus.playingNow ||
    m.status == MatchStatus.inProgress
  );
  if (anyPlayingNow) return RoundStatus.playingNow;
  
  // Priority 2: If all matches are finished
  final allFinished = stage.matches.every((m) =>
    m.status == MatchStatus.finished ||
    m.status == MatchStatus.completed ||
    m.status == MatchStatus.cancelled
  );
  if (allFinished) return RoundStatus.finished;
  
  // Priority 3: If any match is scheduled
  final anyScheduled = stage.matches.any((m) =>
    m.status == MatchStatus.scheduled
  );
  if (anyScheduled) return RoundStatus.scheduled;
  
  return RoundStatus.tbd;
}
```

---

### **Step 3.3: Auto-Update Stage Status on Match Change**
**File**: `lib/screens/stage_detail_screen.dart`

**Update `_updateMatch()` method**:
```dart
void _updateMatch(TeamMatch updatedMatch) {
  // Update match in stage
  final updatedMatches = _stage.matches.map((m) {
    return m.matchId == updatedMatch.matchId ? updatedMatch : m;
  }).toList();
  
  // Auto-calculate stage status
  final updatedStage = _stage.copyWith(matches: updatedMatches);
  final calculatedStatus = _calculateStageStatus(updatedStage);
  final finalStage = updatedStage.copyWith(status: calculatedStatus);
  
  setState(() {
    _stage = finalStage;
  });
  
  widget.onStageUpdated(finalStage);
}
```

---

### **Step 3.4: Cascade Date/Time to Matches**
**File**: `lib/widgets/stage_edit_dialog.dart` (CREATE NEW)

**Similar to RoundEditDialog and GroupEditDialog**:
- Edit stage status, date, time
- Checkbox to cascade date/time to all matches
- Auto-set status to Scheduled when date AND time are set

---

## 🔄 **PHASE 4: WINNER AUTO-ADVANCEMENT**

### **Step 4.1: Create Winner Advancement Service**
**File**: `lib/services/winner_advancement_service.dart` (CREATE NEW)

```dart
class WinnerAdvancementService {
  /// Get winner from completed match
  static Team? getWinner(TeamMatch match) {
    if (match.result == null) return null;
    if (match.status != MatchStatus.finished && 
        match.status != MatchStatus.completed) return null;
    
    final homeWins = match.result!.sets.where((s) => s.gamesHome > s.gamesAway).length;
    final awayWins = match.result!.sets.where((s) => s.gamesAway > s.gamesHome).length;
    
    if (homeWins > awayWins) return match.teamHome;
    if (awayWins > homeWins) return match.teamAway;
    return null; // Draw (shouldn't happen in knockout)
  }
  
  /// Get loser from completed match
  static Team? getLoser(TeamMatch match) {
    if (match.result == null) return null;
    final winner = getWinner(match);
    if (winner == null) return null;
    
    return winner.teamId == match.teamHome.teamId 
        ? match.teamAway 
        : match.teamHome;
  }
  
  /// Advance winner to next stage
  static List<Stage> advanceWinner(
    List<Stage> stages,
    TeamMatch completedMatch,
  ) {
    final winner = getWinner(completedMatch);
    if (winner == null) return stages;
    
    // Find the match that this feeds into
    final feedsInto = completedMatch.feedsIntoMatch;
    if (feedsInto == null) return stages;
    
    // Find and update the next match
    List<Stage> updatedStages = [];
    
    for (var stage in stages) {
      List<TeamMatch> updatedMatches = [];
      
      for (var match in stage.matches) {
        if (match.matchId == feedsInto) {
          // This is the match to update
          // Determine if winner goes to home or away
          final dependsOn = match.dependsOn ?? [];
          final homeIndex = dependsOn.indexOf(completedMatch.matchId);
          
          TeamMatch updatedMatch;
          if (homeIndex == 0) {
            // Winner goes to home team
            updatedMatch = match.copyWith(teamHome: winner);
          } else {
            // Winner goes to away team
            updatedMatch = match.copyWith(teamAway: winner);
          }
          updatedMatches.add(updatedMatch);
        } else {
          updatedMatches.add(match);
        }
      }
      
      updatedStages.add(stage.copyWith(matches: updatedMatches));
    }
    
    return updatedStages;
  }
  
  /// Advance loser to third place match
  static List<Stage> advanceLoserToThirdPlace(
    List<Stage> stages,
    TeamMatch completedMatch,
  ) {
    final loser = getLoser(completedMatch);
    if (loser == null) return stages;
    
    // Find third place match in final stage
    List<Stage> updatedStages = [];
    
    for (var stage in stages) {
      List<TeamMatch> updatedMatches = [];
      
      for (var match in stage.matches) {
        if (match.isThirdPlaceMatch) {
          // Update third place match with loser
          final dependsOn = match.dependsOn ?? [];
          final homeIndex = dependsOn.indexOf(completedMatch.matchId);
          
          TeamMatch updatedMatch;
          if (homeIndex == 0) {
            updatedMatch = match.copyWith(teamHome: loser);
          } else {
            updatedMatch = match.copyWith(teamAway: loser);
          }
          updatedMatches.add(updatedMatch);
        } else {
          updatedMatches.add(match);
        }
      }
      
      updatedStages.add(stage.copyWith(matches: updatedMatches));
    }
    
    return updatedStages;
  }
}
```

---

### **Step 4.2: Integrate Winner Advancement**
**File**: `lib/screens/stage_detail_screen.dart`

**Update `_updateMatch()` method**:
```dart
void _updateMatch(TeamMatch updatedMatch) {
  // ... existing code to update match in stage
  
  // If match is completed, advance winner
  if (updatedMatch.status == MatchStatus.finished ||
      updatedMatch.status == MatchStatus.completed) {
    
    // Get all stages from parent
    final allStages = widget.allStages; // Need to pass this from parent
    
    // Advance winner to next stage
    List<Stage> updatedStages = WinnerAdvancementService.advanceWinner(
      allStages,
      updatedMatch,
    );
    
    // If semi-final, also advance loser to third place
    if (_stage.stageName.contains('Semi')) {
      updatedStages = WinnerAdvancementService.advanceLoserToThirdPlace(
        updatedStages,
        updatedMatch,
      );
    }
    
    // Update all stages in tournament
    widget.onAllStagesUpdated(updatedStages);
  }
  
  // ... rest of existing code
}
```

---

## 🔄 **PHASE 5: TIE-BREAKER SYSTEM**

### **Step 5.1: Create Tie-Breaker Service**
**File**: `lib/services/tie_breaker_service.dart` (CREATE NEW)

```dart
class TieBreakerService {
  /// Check if two teams are tied
  static bool areTeamsTied(Standing team1, Standing team2) {
    return team1.points == team2.points &&
           team1.setsWon == team2.setsWon &&
           team1.gamesWon == team2.gamesWon;
  }
  
  /// Analyze if tie-breakers are needed
  static TieBreakerAnalysis analyzeTies(
    List<Standing> standings,
    int teamsAdvance,
  ) {
    if (standings.length < teamsAdvance + 1) {
      return TieBreakerAnalysis(needsTieBreaker: false);
    }
    
    // Sort standings
    final sorted = List<Standing>.from(standings);
    sorted.sort((a, b) {
      if (a.points != b.points) return b.points.compareTo(a.points);
      if (a.setsWon != b.setsWon) return b.setsWon.compareTo(a.setsWon);
      return b.gamesWon.compareTo(a.gamesWon);
    });
    
    // Check for 3-way tie (1st = 2nd = 3rd)
    if (sorted.length >= 3) {
      if (areTeamsTied(sorted[0], sorted[1]) && 
          areTeamsTied(sorted[1], sorted[2])) {
        return TieBreakerAnalysis(
          needsTieBreaker: true,
          tieType: TieType.threeWay,
          tiedTeams: [sorted[0], sorted[1], sorted[2]],
        );
      }
    }
    
    // Check for 2-way tie (2nd = 3rd)
    if (sorted.length >= 3 && teamsAdvance >= 2) {
      if (areTeamsTied(sorted[1], sorted[2])) {
        return TieBreakerAnalysis(
          needsTieBreaker: true,
          tieType: TieType.twoWay,
          tiedTeams: [sorted[1], sorted[2]],
        );
      }
    }
    
    // No tie-breakers needed
    return TieBreakerAnalysis(needsTieBreaker: false);
  }
  
  /// Generate tie-breaker matches
  static List<TeamMatch> generateTieBreakerMatches(
    List<Standing> tiedTeams,
    String groupName,
    int startingMatchId,
  ) {
    final matches = <TeamMatch>[];
    
    if (tiedTeams.length == 3) {
      // 3-way tie: Generate 3 matches (A vs B, B vs C, C vs A)
      final team1 = tiedTeams[0];
      final team2 = tiedTeams[1];
      final team3 = tiedTeams[2];
      
      matches.add(_createTieBreakerMatch(
        team1, team2, groupName, startingMatchId, 1,
      ));
      matches.add(_createTieBreakerMatch(
        team2, team3, groupName, startingMatchId + 1, 2,
      ));
      matches.add(_createTieBreakerMatch(
        team3, team1, groupName, startingMatchId + 2, 3,
      ));
    } else if (tiedTeams.length == 2) {
      // 2-way tie: Generate 1 match
      matches.add(_createTieBreakerMatch(
        tiedTeams[0], tiedTeams[1], groupName, startingMatchId, 1,
      ));
    }
    
    return matches;
  }
  
  static TeamMatch _createTieBreakerMatch(
    Standing team1,
    Standing team2,
    String groupName,
    int matchId,
    int matchNumber,
  ) {
    return TeamMatch(
      matchId: matchId,
      matchLabel: 'Tie-Breaker $matchNumber',
      groupName: groupName,
      teamHome: team1.team,
      teamAway: team2.team,
      status: MatchStatus.tbd,
      isBye: false,
      // Special marker for tie-breaker
      phase: 'tie-breaker',
    );
  }
  
  /// Check if all tie-breakers are completed
  static bool areTieBreakersCompleted(List<TeamMatch> tieBreakerMatches) {
    return tieBreakerMatches.every((m) =>
      m.status == MatchStatus.finished ||
      m.status == MatchStatus.completed
    );
  }
  
  /// Recalculate standings including tie-breaker results
  static List<Standing> recalculateWithTieBreakers(
    List<Standing> originalStandings,
    List<TeamMatch> tieBreakerMatches,
  ) {
    // Create a map of team ID to additional points from tie-breakers
    final tieBreakerPoints = <int, int>{};
    final tieBreakerSets = <int, int>{};
    final tieBreakerGames = <int, int>{};
    
    for (var match in tieBreakerMatches) {
      if (match.result == null) continue;
      
      final winner = WinnerAdvancementService.getWinner(match);
      if (winner != null) {
        tieBreakerPoints[winner.teamId] = 
          (tieBreakerPoints[winner.teamId] ?? 0) + 3;
      }
      
      // Add sets and games
      for (var set in match.result!.sets) {
        tieBreakerSets[match.teamHome.teamId] = 
          (tieBreakerSets[match.teamHome.teamId] ?? 0) + 
          (set.gamesHome > set.gamesAway ? 1 : 0);
        tieBreakerSets[match.teamAway!.teamId] = 
          (tieBreakerSets[match.teamAway!.teamId] ?? 0) + 
          (set.gamesAway > set.gamesHome ? 1 : 0);
        
        tieBreakerGames[match.teamHome.teamId] = 
          (tieBreakerGames[match.teamHome.teamId] ?? 0) + set.gamesHome;
        tieBreakerGames[match.teamAway!.teamId] = 
          (tieBreakerGames[match.teamAway!.teamId] ?? 0) + set.gamesAway;
      }
    }
    
    // Update standings with tie-breaker results
    final updatedStandings = originalStandings.map((standing) {
      final additionalPoints = tieBreakerPoints[standing.teamId] ?? 0;
      final additionalSets = tieBreakerSets[standing.teamId] ?? 0;
      final additionalGames = tieBreakerGames[standing.teamId] ?? 0;
      
      return Standing(
        teamId: standing.teamId,
        teamName: standing.teamName,
        matchesPlayed: standing.matchesPlayed,
        wins: standing.wins,
        draws: standing.draws,
        losses: standing.losses,
        setsWon: standing.setsWon + additionalSets,
        setsLost: standing.setsLost,
        gamesWon: standing.gamesWon + additionalGames,
        gamesLost: standing.gamesLost,
        goalDifference: standing.goalDifference,
        points: standing.points + additionalPoints,
      );
    }).toList();
    
    // Sort updated standings
    updatedStandings.sort((a, b) {
      if (a.points != b.points) return b.points.compareTo(a.points);
      if (a.setsWon != b.setsWon) return b.setsWon.compareTo(a.setsWon);
      return b.gamesWon.compareTo(a.gamesWon);
    });
    
    return updatedStandings;
  }
}

enum TieType { twoWay, threeWay }

class TieBreakerAnalysis {
  final bool needsTieBreaker;
  final TieType? tieType;
  final List<Standing>? tiedTeams;
  
  TieBreakerAnalysis({
    required this.needsTieBreaker,
    this.tieType,
    this.tiedTeams,
  });
}
```

---

### **Step 5.2: Update GroupDetailScreen with Tie-Breakers**
**File**: `lib/screens/group_detail_screen.dart`

**Add tie-breaker section**:
```dart
Widget _buildTieBreakerSection() {
  if (_group.tieBreakerMatches == null || 
      _group.tieBreakerMatches!.isEmpty) {
    return SizedBox.shrink();
  }
  
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.warning_amber, color: Colors.orange),
            SizedBox(width: 8),
            Text(
              'TIE-BREAKER MATCHES',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.orange,
              ),
            ),
          ],
        ),
      ),
      ..._group.tieBreakerMatches!.map((match) {
        return MatchCardWidget(
          match: match,
          onTap: () => _openMatchDetail(match),
          canEdit: widget.canEdit,
        );
      }).toList(),
    ],
  );
}
```

---

### **Step 5.3: Auto-Generate Tie-Breakers**
**File**: `lib/screens/group_detail_screen.dart`

**Add method**:
```dart
void _checkAndGenerateTieBreakers() {
  // Calculate current standings
  List<TeamMatch> allMatches = [];
  for (var round in _group.rounds) {
    allMatches.addAll(round.matches);
  }
  
  final standings = StandingsCalculator.calculateStandings(
    _group.teams,
    allMatches,
  );
  
  // Check if all regular matches are finished
  final allFinished = allMatches.every((m) =>
    m.status == MatchStatus.finished ||
    m.status == MatchStatus.completed
  );
  
  if (!allFinished) return;
  
  // Analyze ties
  final analysis = TieBreakerService.analyzeTies(standings, 2);
  
  if (analysis.needsTieBreaker && _group.tieBreakerMatches == null) {
    // Generate tie-breaker matches
    final tieBreakerMatches = TieBreakerService.generateTieBreakerMatches(
      analysis.tiedTeams!,
      _group.groupName,
      1000 + _group.groupLetter.codeUnitAt(0), // Unique ID
    );
    
    final updatedGroup = _group.copyWith(
      tieBreakerMatches: tieBreakerMatches,
      hasPendingTieBreakers: true,
    );
    
    setState(() {
      _group = updatedGroup;
    });
    
    widget.onGroupUpdated(updatedGroup);
    
    // Show notification
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Tie-breaker matches generated!'),
        backgroundColor: Colors.orange,
      ),
    );
  }
}
```

**Call this method**:
- When round is updated
- When group detail screen loads

---

## 🔄 **PHASE 6: GROUP COMPLETION LOGIC**

### **Step 6.1: Update Group Status Calculation**
**File**: `lib/screens/group_detail_screen.dart`

**Update `_calculateGroupStatus()` method**:
```dart
RoundStatus _calculateGroupStatus(Group group) {
  if (group.rounds.isEmpty) return RoundStatus.tbd;
  
  // Check if all regular matches are finished
  List<TeamMatch> allMatches = [];
  for (var round in group.rounds) {
    allMatches.addAll(round.matches);
  }
  
  final allRegularFinished = allMatches.every((m) =>
    m.status == MatchStatus.finished ||
    m.status == MatchStatus.completed
  );
  
  // If regular matches not finished, use normal logic
  if (!allRegularFinished) {
    if (group.rounds.any((r) => r.status == RoundStatus.playingNow)) {
      return RoundStatus.playingNow;
    }
    if (group.rounds.any((r) => r.status == RoundStatus.scheduled)) {
      return RoundStatus.scheduled;
    }
    return RoundStatus.tbd;
  }
  
  // Regular matches finished, check for tie-breakers
  if (group.hasPendingTieBreakers) {
    if (group.tieBreakerMatches == null) {
      return RoundStatus.playingNow; // Generating tie-breakers
    }
    
    final tieBreakersDone = TieBreakerService.areTieBreakersCompleted(
      group.tieBreakerMatches!
    );
    
    if (!tieBreakersDone) {
      return RoundStatus.playingNow; // Tie-breakers in progress
    }
    
    // Tie-breakers done, check if we have clear winners
    final standings = StandingsCalculator.calculateStandings(
      group.teams,
      allMatches,
    );
    
    final finalStandings = TieBreakerService.recalculateWithTieBreakers(
      standings,
      group.tieBreakerMatches!,
    );
    
    // Check if still tied
    final analysis = TieBreakerService.analyzeTies(finalStandings, 2);
    if (analysis.needsTieBreaker) {
      return RoundStatus.playingNow; // Still tied, need more tie-breakers
    }
  }
  
  // Everything finished
  return RoundStatus.finished;
}
```

---

## 📊 **IMPLEMENTATION ORDER**

### **Phase 1: Data Models** (30 min)
1. Add Stage status fields
2. Add Group tie-breaker fields
3. Update JSON serialization

### **Phase 2: Standings Display** (30 min)
4. Add sets/games columns to group standings
5. Update team tournament standings

### **Phase 3: Stage Status** (1 hour)
6. Update knockout generator
7. Add stage status calculation
8. Auto-update on match change
9. Create stage edit dialog (optional)

### **Phase 4: Winner Advancement** (2 hours)
10. Create winner advancement service
11. Integrate in stage detail screen
12. Handle third place match losers

### **Phase 5: Tie-Breakers** (3 hours)
13. Create tie-breaker service
14. Update group detail screen UI
15. Auto-generate tie-breakers
16. Handle tie-breaker results

### **Phase 6: Group Completion** (1 hour)
17. Update group status calculation
18. Test all scenarios

---

## ✅ **VALIDATION CHECKLIST**

### **Stage Status**
- [ ] Stage has status field
- [ ] Status auto-updates when match changes
- [ ] Date/time cascade to matches
- [ ] Status changes to Scheduled when date/time set

### **Winner Advancement**
- [ ] Winner advances to next stage automatically
- [ ] Loser advances to third place match
- [ ] Teams appear in correct positions

### **Tie-Breakers**
- [ ] 3-way tie detected correctly
- [ ] 2-way tie detected correctly
- [ ] Tie-breaker matches generated
- [ ] Standings recalculated with tie-breakers
- [ ] Recursive tie-breaking works

### **Group Completion**
- [ ] Group not finished until tie-breakers resolved
- [ ] Group finished when 2 clear winners exist
- [ ] Status updates correctly throughout

---

## 🎯 **TOTAL ESTIMATED TIME: 8 hours**

Ready to start implementation!
