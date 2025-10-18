import '../main.dart';

/// Dynamic tournament sorting algorithm using penalty-based scoring
/// 
/// This algorithm builds the schedule incrementally by choosing the "best fit"
/// set at each step based on multiple balancing criteria.
/// 
/// For 5-6 player formats, uses a cyclic sit-out queue to ensure fair rotation:
/// - Queue initialized with players in input order
/// - When a player sits out, they move to the back of the queue
/// - Algorithm prioritizes players at the front of the queue to sit out next
/// - This ensures everyone gets equal turns sitting out in a predictable cycle
class TournamentSorter {
  // Penalty weights - tune these to adjust balancing priorities
  // Note: Hard constraints (consecutive sit-outs, team repeats) are filtered out before penalties
  static const double playCountWeight = 10.0;
  static const double sitOutBalanceWeight = 5.0; // Balance sit-out counts
  static const double sitOutQueueWeight = 3.0; // Prioritize players at front of sit-out queue
  static const double restPeriodWeight = 2.0;

  /// Main sorting function - returns optimally ordered list of sets
  static List<PadelMatch> sortSchedule({
    required List<PadelMatch> allSets,
    required List<String> allPlayers,
    PadelMatch? forcedCurrentSet,
    List<PadelMatch> playedSets = const [], // Sets already played/fixed before sorting
  }) {
    // Safety check: empty schedule
    if (allSets.isEmpty) return [];
    
    // Safety check: validate all sets have correct team sizes
    for (final set in allSets) {
      if (set.team1.length != 2 || set.team2.length != 2) {
        print('⚠️ Invalid set found with team sizes: ${set.team1.length}, ${set.team2.length}');
        // Skip validation in production, just log
      }
    }
    
    // Phase 1: Initialization
    final sortedSchedule = <PadelMatch>[];
    final availableSets = List<PadelMatch>.from(allSets);

    // Separate sets by status
    final doneSets = availableSets.where((s) => s.status == 'done').toList();
    final skippedSets = availableSets.where((s) => s.status == 'skipped').toList();
    availableSets.removeWhere((s) => s.status == 'done' || s.status == 'skipped');

    // Handle forced current set (find by matching teams, not object reference)
    PadelMatch? actualForcedSet;
    if (forcedCurrentSet != null) {
      // Find the set in availableSets that matches the forced set's teams
      actualForcedSet = availableSets.firstWhere(
        (s) => _setsMatch(s, forcedCurrentSet),
        orElse: () => forcedCurrentSet,
      );
      
      if (availableSets.contains(actualForcedSet)) {
        sortedSchedule.add(actualForcedSet);
        availableSets.remove(actualForcedSet);
      }
    }

    // Initialize state trackers from BOTH done sets AND pre-played sets (e.g., first set)
    final allPlayedSets = [...doneSets, ...playedSets];
    final state = _TournamentState.fromPlayedSets(
      playedSets: allPlayedSets,
      allPlayers: allPlayers,
    );

    // Note: We don't simulate the forced current set as played
    // because it hasn't been played yet - it's just prioritized

    // Phase 2: STRICT RULE-BASED SORTING
    // Priority order:
    // 1. MUST NOT: Consecutive sit-outs
    // 2. MUST NOT: Back-to-back teams
    // 3. SHOULD: Follow sit-out queue order
    // 4. SHOULD: Balance play counts
    
    while (availableSets.isNotEmpty) {
      PadelMatch? bestSet;
      
      // RULE 1: Filter out sets with consecutive sit-outs (ABSOLUTE RULE)
      var candidateSets = availableSets.where((set) {
        return !_hasConsecutiveSitOut(set, state, allPlayers);
      }).toList();
      
      if (candidateSets.isEmpty) {
        print('⚠️ CRITICAL: No sets without consecutive sit-outs at turn ${state.currentTurn}');
        candidateSets = availableSets; // Emergency fallback
      }
      
      // RULE 2: Filter out sets with same PAIR playing together consecutively (ABSOLUTE RULE)
      var filteredSets = candidateSets.where((set) {
        return !_hasSamePairConsecutive(set, state);
      }).toList();
      
      if (filteredSets.isEmpty) {
        print('⚠️ WARNING: No sets without pair repeats at turn ${state.currentTurn}');
        filteredSets = candidateSets; // Use sets without consecutive sit-outs
      }
      
      // RULE 3: Filter out sets with exact team repeats (additional check)
      var finalFiltered = filteredSets.where((set) {
        return !_hasBackToBackTeam(set, state);
      }).toList();
      
      if (finalFiltered.isEmpty) {
        print('⚠️ INFO: No sets without exact team repeats at turn ${state.currentTurn}');
        finalFiltered = filteredSets; // Use sets without pair repeats
      }
      
      // RULE 4: Choose set that follows sit-out queue (for 5-6 players)
      if (allPlayers.length > 4 && finalFiltered.isNotEmpty) {
        bestSet = _chooseBySitOutQueue(finalFiltered, state, allPlayers);
      }
      
      // RULE 5: If still no choice, balance play counts
      if (bestSet == null && finalFiltered.isNotEmpty) {
        bestSet = _chooseByPlayBalance(finalFiltered, state);
      }
      
      // Fallback: just take first available
      bestSet ??= finalFiltered.isNotEmpty ? finalFiltered.first : availableSets.first;
      
      // Debug logging for first 5 turns
      if (state.currentTurn <= 5 && allPlayers.length > 4) {
        final sittingOut = allPlayers.where((p) => 
          !bestSet!.team1.contains(p) && !bestSet.team2.contains(p)
        ).join(', ');
        print('🎾 Turn ${state.currentTurn}: $sittingOut sits out | Queue: ${state.sitOutQueue.take(3).join(", ")}');
      }
      
      sortedSchedule.add(bestSet);
      availableSets.remove(bestSet);
      state.simulateSetPlayed(bestSet);
    }

    // Combine: ONLY actually done sets + sorted upcoming + skipped sets
    // NOTE: We don't include the initialization playedSets because they're used
    // only for state tracking, not for inclusion in the final schedule
    final finalSchedule = <PadelMatch>[
      ...doneSets,  // Only sets with status='done', not initialization playedSets
      ...sortedSchedule,
      ...skippedSets,
    ];

    // Preserve original statuses where appropriate
    for (var set in finalSchedule) {
      if (actualForcedSet != null && _setsMatch(set, actualForcedSet)) {
        set.status = 'current';
      }
    }

    return finalSchedule;
  }
  
  /// Check if two sets match (same teams)
  static bool _setsMatch(PadelMatch set1, PadelMatch set2) {
    final team1Key1 = _makeTeamKey(set1.team1);
    final team2Key1 = _makeTeamKey(set1.team2);
    final team1Key2 = _makeTeamKey(set2.team1);
    final team2Key2 = _makeTeamKey(set2.team2);
    
    return (team1Key1 == team1Key2 && team2Key1 == team2Key2) ||
           (team1Key1 == team2Key2 && team2Key1 == team1Key2);
  }

  /// Check if a set has a player sitting out consecutively
  static bool _hasConsecutiveSitOut(
    PadelMatch set,
    _TournamentState state,
    List<String> allPlayers,
  ) {
    if (allPlayers.length <= 4) return false;
    
    final playingPlayers = {...set.team1, ...set.team2};
    final sittingOutPlayers = allPlayers.where((p) => !playingPlayers.contains(p)).toList();
    
    for (final player in sittingOutPlayers) {
      final lastSatOut = state.playerLastSatOut[player] ?? 0;
      final previousTurn = state.currentTurn - 1;
      
      if (lastSatOut == previousTurn) {
        return true; // Consecutive sit-out detected
      }
    }
    
    return false;
  }
  
  /// Check if a set has a team playing back-to-back
  static bool _hasBackToBackTeam(
    PadelMatch set,
    _TournamentState state,
  ) {
    final team1Key = _makeTeamKey(set.team1);
    final team2Key = _makeTeamKey(set.team2);
    
    final lastPlayedTurn = state.currentTurn - 1;
    final team1LastPlayed = state.teamLastPlayed[team1Key] ?? 0;
    final team2LastPlayed = state.teamLastPlayed[team2Key] ?? 0;
    
    return (team1LastPlayed == lastPlayedTurn || team2LastPlayed == lastPlayedTurn);
  }
  
  /// Check if any PAIR of players in this set played together in the previous turn
  /// This is stricter than _hasBackToBackTeam because it checks all possible pairs
  /// Example: If P3&P4 were Team2 last turn, they can't be Team1 this turn
  static bool _hasSamePairConsecutive(
    PadelMatch set,
    _TournamentState state,
  ) {
    final lastPlayedTurn = state.currentTurn - 1;
    
    // Get all pairs in the current set
    final currentPairs = <String>[
      _makePairKey(set.team1), // Pair from team1
      _makePairKey(set.team2), // Pair from team2
    ];
    
    // Check if any of these pairs played together in the previous turn
    for (final pairKey in currentPairs) {
      final pairLastPlayed = state.pairLastPlayed[pairKey] ?? 0;
      if (pairLastPlayed == lastPlayedTurn) {
        return true; // This pair played together last turn!
      }
    }
    
    return false;
  }
  
  /// Create a unique key for a pair of players (sorted for consistency)
  static String _makePairKey(List<String> pair) {
    final sorted = List<String>.from(pair)..sort();
    return sorted.join('_');
  }
  
  /// Choose the best set based on sit-out queue order
  /// Prefers sets where the sitting player is at the FRONT of the queue
  static PadelMatch? _chooseBySitOutQueue(
    List<PadelMatch> sets,
    _TournamentState state,
    List<String> allPlayers,
  ) {
    if (sets.isEmpty || state.sitOutQueue.isEmpty) return null;
    
    PadelMatch? bestSet;
    int lowestQueuePosition = 999999;
    
    for (final set in sets) {
      final playingPlayers = {...set.team1, ...set.team2};
      final sittingOutPlayers = allPlayers.where((p) => !playingPlayers.contains(p)).toList();
      
      // Find the queue position of the sitting player(s)
      int totalQueuePosition = 0;
      for (final player in sittingOutPlayers) {
        final position = state.sitOutQueue.indexOf(player);
        totalQueuePosition += position >= 0 ? position : 999;
      }
      
      if (totalQueuePosition < lowestQueuePosition) {
        lowestQueuePosition = totalQueuePosition;
        bestSet = set;
      }
    }
    
    return bestSet;
  }
  
  /// Choose the best set based on play count balance
  static PadelMatch? _chooseByPlayBalance(
    List<PadelMatch> sets,
    _TournamentState state,
  ) {
    if (sets.isEmpty) return null;
    
    PadelMatch? bestSet;
    double lowestImbalance = double.infinity;
    
    for (final set in sets) {
      final players = [...set.team1, ...set.team2];
      double totalPlays = 0;
      
      for (final player in players) {
        totalPlays += (state.playerPlayCount[player] ?? 0).toDouble();
      }
      
      if (totalPlays < lowestImbalance) {
        lowestImbalance = totalPlays;
        bestSet = set;
      }
    }
    
    return bestSet;
  }

  /// Calculate soft penalties for optimization (smaller numbers for fine-tuning)
  static double _calculateSoftPenalties({
    required PadelMatch candidateSet,
    required _TournamentState state,
    required List<String> allPlayers,
  }) {
    double penalty = 0.0;
    
    // Soft Penalty 1: Play count balance
    penalty += playCountWeight * _calculatePlayCountPenalty(candidateSet, state);
    
    // Soft Penalty 2: Sit-out balance (for 5-6 players)
    if (allPlayers.length > 4) {
      penalty += _calculateSitOutSoftPenalties(candidateSet, state, allPlayers);
    }
    
    // Soft Penalty 3: Rest period balance
    penalty += restPeriodWeight * _calculateRestPeriodPenalty(candidateSet, state);
    
    return penalty;
  }

  /// Penalty Component 1: Player Play-Count Penalty
  /// Prioritizes sets with players who have played the least
  static double _calculatePlayCountPenalty(
    PadelMatch candidateSet,
    _TournamentState state,
  ) {
    if (state.playerPlayCount.isEmpty) return 0.0;

    // Safety check: ensure we have play counts
    final counts = state.playerPlayCount.values.where((c) => c >= 0).toList();
    if (counts.isEmpty) return 0.0;
    
    final minPlays = counts.reduce((a, b) => a < b ? a : b);
    final players = [...candidateSet.team1, ...candidateSet.team2];

    double penalty = 0.0;
    for (final player in players) {
      final plays = state.playerPlayCount[player] ?? 0;
      penalty += (plays - minPlays).abs().toDouble();
    }

    return penalty;
  }

  /// Penalty Component 2: Team Repeat Prevention
  /// Heavily penalizes teams playing back-to-back
  static double _calculateTeamRepeatPenalty(
    PadelMatch candidateSet,
    _TournamentState state,
  ) {
    final team1 = _makeTeamKey(candidateSet.team1);
    final team2 = _makeTeamKey(candidateSet.team2);
    final lastPlayedTurn = state.currentTurn - 1;

    // Check if either team played in the immediately previous turn
    final team1LastPlayed = state.teamLastPlayed[team1] ?? -999;
    final team2LastPlayed = state.teamLastPlayed[team2] ?? -999;

    if (team1LastPlayed == lastPlayedTurn || team2LastPlayed == lastPlayedTurn) {
      return 1.0; // Return 1.0, will be multiplied by high weight
    }

    return 0.0;
  }

  /// Soft penalties for sit-out optimization (used after hard constraints)
  /// Uses sit-out queue to prioritize players who should sit next
  static double _calculateSitOutSoftPenalties(
    PadelMatch candidateSet,
    _TournamentState state,
    List<String> allPlayers,
  ) {
    if (allPlayers.length <= 4) return 0.0; // Not applicable for 4-player

    final playingPlayers = {...candidateSet.team1, ...candidateSet.team2};
    final sittingOutPlayers = allPlayers.where((p) => !playingPlayers.contains(p)).toList();

    if (state.playerSitOutCount.isEmpty || state.sitOutQueue.isEmpty) return 0.0;

    double penalty = 0.0;
    
    // Penalty 1: Balance sit-out counts
    final counts = state.playerSitOutCount.values.where((c) => c >= 0).toList();
    if (counts.isNotEmpty) {
      final minSits = counts.reduce((a, b) => a < b ? a : b);
      
      for (final player in sittingOutPlayers) {
        final sits = state.playerSitOutCount[player] ?? 0;
        penalty += (sits - minSits).abs().toDouble() * sitOutBalanceWeight;
      }
    }
    
    // Penalty 2: Prioritize players at front of sit-out queue (cyclic rotation)
    // This is the KEY to fair rotation - players who haven't sat recently should sit next
    for (final player in sittingOutPlayers) {
      final queuePosition = state.sitOutQueue.indexOf(player);
      if (queuePosition >= 0) {
        // Players at front of queue (position 0, 1) get LOW penalty (should sit next)
        // Players at back of queue get HIGH penalty (just sat out, shouldn't sit again soon)
        penalty += queuePosition.toDouble() * sitOutQueueWeight;
      } else {
        // Player not in queue (shouldn't happen), give moderate penalty
        penalty += state.sitOutQueue.length.toDouble() * sitOutQueueWeight;
      }
    }

    return penalty;
  }

  /// Penalty Component 4: Rest Period Balance
  /// Promotes balanced rhythm - penalizes players with short rest
  static double _calculateRestPeriodPenalty(
    PadelMatch candidateSet,
    _TournamentState state,
  ) {
    final players = [...candidateSet.team1, ...candidateSet.team2];
    double penalty = 0.0;

    for (final player in players) {
      final lastPlayed = state.playerLastPlayed[player] ?? 0;
      final turnsSinceLastPlay = state.currentTurn - lastPlayed;

      if (turnsSinceLastPlay > 0) {
        // Inverse relationship: shorter rest = higher penalty
        // Clamp to reasonable values to avoid division issues
        final clampedTurns = turnsSinceLastPlay.clamp(1, 100);
        penalty += 1.0 / clampedTurns;
      } else {
        // Player hasn't played yet, no penalty
        penalty += 0.0;
      }
    }

    return penalty;
  }

  /// Create consistent team key (sorted tuple)
  static String _makeTeamKey(List<String> team) {
    final sorted = List<String>.from(team)..sort();
    return '${sorted[0]}_${sorted[1]}';
  }
}

/// Internal state tracker for the sorting simulation
class _TournamentState {
  final Map<String, int> playerPlayCount;
  final Map<String, int> teamPlayCount;
  final Map<String, int> playerSitOutCount;
  final Map<String, int> playerLastPlayed;
  final Map<String, int> playerLastSatOut; // Track when each player last sat out
  final Map<String, int> teamLastPlayed;
  final Map<String, int> pairLastPlayed; // Track when each PAIR last played together
  final List<String> sitOutQueue; // Cyclic queue for sit-out rotation
  int currentTurn;

  _TournamentState({
    required this.playerPlayCount,
    required this.teamPlayCount,
    required this.playerSitOutCount,
    required this.playerLastPlayed,
    required this.playerLastSatOut,
    required this.teamLastPlayed,
    required this.pairLastPlayed,
    required this.sitOutQueue,
    required this.currentTurn,
  });

  /// Initialize state from played sets
  factory _TournamentState.fromPlayedSets({
    required List<PadelMatch> playedSets,
    required List<String> allPlayers,
  }) {
    final playerPlayCount = <String, int>{};
    final teamPlayCount = <String, int>{};
    final playerSitOutCount = <String, int>{};
    final playerLastPlayed = <String, int>{};
    final playerLastSatOut = <String, int>{}; // Track last sit-out turn
    final teamLastPlayed = <String, int>{};
    final pairLastPlayed = <String, int>{}; // Track last time each pair played together
    
    // Initialize sit-out queue with players in input order
    final sitOutQueue = List<String>.from(allPlayers);

    // Initialize all players
    for (final player in allPlayers) {
      playerPlayCount[player] = 0;
      playerSitOutCount[player] = 0;
      playerLastPlayed[player] = 0;
      playerLastSatOut[player] = 0; // No one has sat out yet
    }

    // Process played sets
    for (var i = 0; i < playedSets.length; i++) {
      final set = playedSets[i];
      final turn = i + 1;

      // Update play counts and last played
      for (final player in [...set.team1, ...set.team2]) {
        playerPlayCount[player] = (playerPlayCount[player] ?? 0) + 1;
        playerLastPlayed[player] = turn;
      }

      // Update team counts
      final team1Key = TournamentSorter._makeTeamKey(set.team1);
      final team2Key = TournamentSorter._makeTeamKey(set.team2);
      teamPlayCount[team1Key] = (teamPlayCount[team1Key] ?? 0) + 1;
      teamPlayCount[team2Key] = (teamPlayCount[team2Key] ?? 0) + 1;
      teamLastPlayed[team1Key] = turn;
      teamLastPlayed[team2Key] = turn;
      
      // Update pair counts (track when each pair last played together)
      final pair1Key = TournamentSorter._makePairKey(set.team1);
      final pair2Key = TournamentSorter._makePairKey(set.team2);
      pairLastPlayed[pair1Key] = turn;
      pairLastPlayed[pair2Key] = turn;

      // Update sit-out counts (for 5-6 player formats)
      if (allPlayers.length > 4) {
        final playingPlayers = {...set.team1, ...set.team2};
        for (final player in allPlayers) {
          if (!playingPlayers.contains(player)) {
            playerSitOutCount[player] = (playerSitOutCount[player] ?? 0) + 1;
            playerLastSatOut[player] = turn; // Track when they sat out
          }
        }
      }
    }

    // Reconstruct sit-out queue based on played sets
    // Players who sat out more recently should be at the back
    final playerSitOutTurns = <String, int>{};
    for (var i = 0; i < playedSets.length; i++) {
      final set = playedSets[i];
      final turn = i + 1;
      final playingPlayers = {...set.team1, ...set.team2};
      
      for (final player in allPlayers) {
        if (!playingPlayers.contains(player)) {
          playerSitOutTurns[player] = turn; // Record last sit-out turn
        }
      }
    }
    
    // Sort queue: players who sat out earlier should be at front
    sitOutQueue.sort((a, b) {
      final aTurn = playerSitOutTurns[a] ?? -1;
      final bTurn = playerSitOutTurns[b] ?? -1;
      return aTurn.compareTo(bTurn);
    });
    
    return _TournamentState(
      playerPlayCount: playerPlayCount,
      teamPlayCount: teamPlayCount,
      playerSitOutCount: playerSitOutCount,
      playerLastPlayed: playerLastPlayed,
      playerLastSatOut: playerLastSatOut,
      teamLastPlayed: teamLastPlayed,
      pairLastPlayed: pairLastPlayed,
      sitOutQueue: sitOutQueue,
      currentTurn: playedSets.length + 1,
    );
  }

  /// Simulate a set being played (update all trackers)
  void simulateSetPlayed(PadelMatch set) {
    final players = [...set.team1, ...set.team2];

    // Update play counts
    for (final player in players) {
      playerPlayCount[player] = (playerPlayCount[player] ?? 0) + 1;
      playerLastPlayed[player] = currentTurn;
    }

    // Update team counts
    final team1Key = TournamentSorter._makeTeamKey(set.team1);
    final team2Key = TournamentSorter._makeTeamKey(set.team2);
    teamPlayCount[team1Key] = (teamPlayCount[team1Key] ?? 0) + 1;
    teamPlayCount[team2Key] = (teamPlayCount[team2Key] ?? 0) + 1;
    teamLastPlayed[team1Key] = currentTurn;
    teamLastPlayed[team2Key] = currentTurn;
    
    // Update pair counts (track when each pair last played together)
    final pair1Key = TournamentSorter._makePairKey(set.team1);
    final pair2Key = TournamentSorter._makePairKey(set.team2);
    pairLastPlayed[pair1Key] = currentTurn;
    pairLastPlayed[pair2Key] = currentTurn;

    // Update sit-out counts and rotate queue (for 5-6 player formats)
    if (playerSitOutCount.isNotEmpty && sitOutQueue.isNotEmpty) {
      final playingPlayers = players.toSet();
      final sittingOutPlayers = <String>[];
      
      for (final player in playerPlayCount.keys) {
        if (!playingPlayers.contains(player)) {
          playerSitOutCount[player] = (playerSitOutCount[player] ?? 0) + 1;
          playerLastSatOut[player] = currentTurn; // Track when they sat out
          sittingOutPlayers.add(player);
        }
      }
      
      // Rotate sit-out queue: players who sat out move to the back
      for (final player in sittingOutPlayers) {
        sitOutQueue.remove(player);
        sitOutQueue.add(player); // Add to back of queue
      }
    }

    // Increment turn counter
    currentTurn++;
  }
}
