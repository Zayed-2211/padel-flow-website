import '../main.dart';
import '../models/mixer_tournament_models.dart';

/// Tournament Sorting Engine - Phase 1: Data Structures
/// 
/// Implements a greedy constraint-based sorting algorithm for padel tournaments
/// that maintains strict fairness rules while handling dynamic user actions.

/// Snapshot of tournament state at a specific point in time
class TournamentSnapshot {
  // Play count tracking
  final Map<String, int> gamesPlayedByPlayer;
  final Map<String, int> gamesSatByPlayer;
  final Map<String, int> pairPlayCount;
  
  // Last game tracking (for consecutive prevention)
  final List<String> lastGameSittingPlayers;
  final List<String> lastGamePairs;
  final String? lastGameMatchup;
  
  // Sit-out queue (critical for 5-player)
  final List<String> sitOutQueue;
  
  // Last played/sat indices
  final Map<String, int> playerLastPlayedIndex;
  final Map<String, int> playerLastSatIndex;
  
  TournamentSnapshot({
    required this.gamesPlayedByPlayer,
    required this.gamesSatByPlayer,
    required this.pairPlayCount,
    required this.lastGameSittingPlayers,
    required this.lastGamePairs,
    this.lastGameMatchup,
    required this.sitOutQueue,
    required this.playerLastPlayedIndex,
    required this.playerLastSatIndex,
  });
  
  /// Create empty snapshot (for new tournaments)
  factory TournamentSnapshot.empty(List<String> allPlayers) {
    return TournamentSnapshot(
      gamesPlayedByPlayer: {for (var p in allPlayers) p: 0},
      gamesSatByPlayer: {for (var p in allPlayers) p: 0},
      pairPlayCount: {},
      lastGameSittingPlayers: [],
      lastGamePairs: [],
      lastGameMatchup: null,
      sitOutQueue: List<String>.from(allPlayers),
      playerLastPlayedIndex: {for (var p in allPlayers) p: -1},
      playerLastSatIndex: {for (var p in allPlayers) p: -1},
    );
  }
  
  /// Create a copy for virtual simulation
  TournamentSnapshot copy() {
    return TournamentSnapshot(
      gamesPlayedByPlayer: Map<String, int>.from(gamesPlayedByPlayer),
      gamesSatByPlayer: Map<String, int>.from(gamesSatByPlayer),
      pairPlayCount: Map<String, int>.from(pairPlayCount),
      lastGameSittingPlayers: List<String>.from(lastGameSittingPlayers),
      lastGamePairs: List<String>.from(lastGamePairs),
      lastGameMatchup: lastGameMatchup,
      sitOutQueue: List<String>.from(sitOutQueue),
      playerLastPlayedIndex: Map<String, int>.from(playerLastPlayedIndex),
      playerLastSatIndex: Map<String, int>.from(playerLastSatIndex),
    );
  }
}

/// Helper class for set signatures
class SetSignatures {
  /// Create pair signature (alphabetically sorted)
  static String makePairSignature(List<String> pair) {
    final sorted = List<String>.from(pair)..sort();
    return sorted.join('-');
  }
  
  /// Create matchup signature (both pairs, alphabetically sorted)
  static String makeMatchupSignature(List<String> team1, List<String> team2) {
    final pair1 = makePairSignature(team1);
    final pair2 = makePairSignature(team2);
    final pairs = [pair1, pair2]..sort();
    return pairs.join('_vs_');
  }
  
  /// Get both pair signatures from a set
  static List<String> getPairSignatures(PadelMatch set) {
    return [
      makePairSignature(set.team1),
      makePairSignature(set.team2),
    ];
  }
  
  /// Get sitting players from a set
  static List<String> getSittingPlayers(PadelMatch set) {
    if (set.sittingOut == null || set.sittingOut!.isEmpty) {
      return [];
    }
    return set.sittingOut!.split(',').map((s) => s.trim()).toList();
  }
  
  /// Get all playing players from a set
  static List<String> getPlayingPlayers(PadelMatch set) {
    return [...set.team1, ...set.team2];
  }
}

/// Phase 2: State Calculation Engine
class StateCalculator {
  /// Generate complete snapshot from played/current sets
  static TournamentSnapshot calculateSnapshot({
    required List<PadelMatch> allSets,
    required List<String> allPlayers,
    PadelMatch? forcedCurrentSet,
  }) {
    // Initialize empty snapshot
    final snapshot = TournamentSnapshot.empty(allPlayers);
    
    // Get sets to analyze (done + current)
    final setsToAnalyze = <PadelMatch>[];
    for (final set in allSets) {
      if (set.status == 'done') {
        setsToAnalyze.add(set);
      }
    }
    
    // Add forced current set if provided
    if (forcedCurrentSet != null) {
      setsToAnalyze.add(forcedCurrentSet);
    } else {
      // Find current set
      for (final set in allSets) {
        if (set.status == 'current') {
          setsToAnalyze.add(set);
          break;
        }
      }
    }
    
    // Sort by originalIndex to process chronologically
    setsToAnalyze.sort((a, b) => a.originalIndex.compareTo(b.originalIndex));
    
    // Process each set
    for (var i = 0; i < setsToAnalyze.length; i++) {
      final set = setsToAnalyze[i];
      final gameIndex = set.originalIndex;
      
      // Update play counts
      final playingPlayers = SetSignatures.getPlayingPlayers(set);
      for (final player in playingPlayers) {
        snapshot.gamesPlayedByPlayer[player] = 
            (snapshot.gamesPlayedByPlayer[player] ?? 0) + 1;
        snapshot.playerLastPlayedIndex[player] = gameIndex;
      }
      
      // Update sit-out counts
      final sittingPlayers = SetSignatures.getSittingPlayers(set);
      for (final player in sittingPlayers) {
        snapshot.gamesSatByPlayer[player] = 
            (snapshot.gamesSatByPlayer[player] ?? 0) + 1;
        snapshot.playerLastSatIndex[player] = gameIndex;
      }
      
      // Update pair counts
      final pairSigs = SetSignatures.getPairSignatures(set);
      for (final pairSig in pairSigs) {
        snapshot.pairPlayCount[pairSig] = 
            (snapshot.pairPlayCount[pairSig] ?? 0) + 1;
      }
      
      // Reconstruct sit-out queue (for 5-player)
      if (allPlayers.length == 5 && sittingPlayers.isNotEmpty) {
        final sitter = sittingPlayers[0];
        // Move sitter to back of queue
        snapshot.sitOutQueue.remove(sitter);
        snapshot.sitOutQueue.add(sitter);
      }
      
      // Store last game info (for consecutive checks)
      if (i == setsToAnalyze.length - 1) {
        snapshot.lastGameSittingPlayers.clear();
        snapshot.lastGameSittingPlayers.addAll(sittingPlayers);
        
        snapshot.lastGamePairs.clear();
        snapshot.lastGamePairs.addAll(pairSigs);
      }
    }
    
    return snapshot;
  }
}

/// Phase 3: Constraint Validation System
class ConstraintValidator {
  /// Validator 1: Check if player can sit out (not consecutive)
  static bool canPlayerSitOut(String player, List<String> lastSittingPlayers) {
    return !lastSittingPlayers.contains(player);
  }
  
  /// Validator 2: Check if pair can play again (not consecutive)
  static bool canPairPlayAgain(String pairSignature, List<String> lastGamePairs) {
    return !lastGamePairs.contains(pairSignature);
  }
  
  /// Validator 3: Check if both pairs in set are valid
  static bool arePairsValid(PadelMatch set, List<String> lastGamePairs) {
    final pairSigs = SetSignatures.getPairSignatures(set);
    for (final pairSig in pairSigs) {
      if (!canPairPlayAgain(pairSig, lastGamePairs)) {
        return false;
      }
    }
    return true;
  }
  
  /// Validator 4: Validate full set (all constraints)
  static bool validateFullSet(
    PadelMatch set,
    List<String> lastSittingPlayers,
    List<String> lastGamePairs,
  ) {
    // Check sitting players
    final sittingPlayers = SetSignatures.getSittingPlayers(set);
    for (final player in sittingPlayers) {
      if (!canPlayerSitOut(player, lastSittingPlayers)) {
        return false;
      }
    }
    
    // Check pairs
    if (!arePairsValid(set, lastGamePairs)) {
      return false;
    }
    
    return true;
  }
  
  /// Filter sets to only valid ones
  static List<PadelMatch> filterValidSets(
    List<PadelMatch> sets,
    TournamentSnapshot snapshot,
  ) {
    final validSets = <PadelMatch>[];
    
    for (final set in sets) {
      if (validateFullSet(
        set,
        snapshot.lastGameSittingPlayers,
        snapshot.lastGamePairs,
      )) {
        validSets.add(set);
      }
    }
    
    return validSets;
  }
  
  /// Fallback filter: Relax pair constraint, keep sit-out constraint
  static List<PadelMatch> filterWithRelaxedPairs(
    List<PadelMatch> sets,
    TournamentSnapshot snapshot,
  ) {
    final validSets = <PadelMatch>[];
    
    for (final set in sets) {
      // Only check sitting players (relax pair constraint)
      final sittingPlayers = SetSignatures.getSittingPlayers(set);
      bool valid = true;
      
      for (final player in sittingPlayers) {
        if (!canPlayerSitOut(player, snapshot.lastGameSittingPlayers)) {
          valid = false;
          break;
        }
      }
      
      if (valid) {
        validSets.add(set);
      }
    }
    
    return validSets;
  }
}

/// Phase 4: Scoring and Prioritization System
class SetScorer {
  /// Score a set for 5-player format
  static double scoreSet5Player(PadelMatch set, TournamentSnapshot snapshot) {
    final sittingPlayers = SetSignatures.getSittingPlayers(set);
    if (sittingPlayers.isEmpty) return 999999.0;
    
    final sitter = sittingPlayers[0];
    
    // Primary: Queue position (lower is better)
    final queuePosition = snapshot.sitOutQueue.indexOf(sitter);
    final primaryScore = queuePosition * 1000.0;
    
    // Secondary: Sit-out balance (prefer who sat less)
    final sitCount = snapshot.gamesSatByPlayer[sitter] ?? 0;
    final secondaryScore = sitCount * 100.0;
    
    // Tertiary: Play balance (prefer players who played less)
    final playingPlayers = SetSignatures.getPlayingPlayers(set);
    var totalPlayed = 0;
    for (final player in playingPlayers) {
      totalPlayed += snapshot.gamesPlayedByPlayer[player] ?? 0;
    }
    final tertiaryScore = totalPlayed * 10.0;
    
    return primaryScore + secondaryScore + tertiaryScore;
  }
  
  /// Score a set for 6-player format
  static double scoreSet6Player(PadelMatch set, TournamentSnapshot snapshot) {
    final sittingPlayers = SetSignatures.getSittingPlayers(set);
    if (sittingPlayers.length != 2) return 999999.0;
    
    // Primary: Average sit-out count (prefer who sat less)
    final sit1Count = snapshot.gamesSatByPlayer[sittingPlayers[0]] ?? 0;
    final sit2Count = snapshot.gamesSatByPlayer[sittingPlayers[1]] ?? 0;
    final avgSitCount = (sit1Count + sit2Count) / 2.0;
    final primaryScore = avgSitCount * 1000.0;
    
    // Secondary: Periodicity adherence (prefer ~3 games since last sit)
    var periodicityScore = 0.0;
    for (final sitter in sittingPlayers) {
      final lastSatIndex = snapshot.playerLastSatIndex[sitter] ?? -1;
      final gamesSinceLastSit = set.originalIndex - lastSatIndex;
      // Prefer players where games_since_last_sit is close to 3
      final deviation = (gamesSinceLastSit - 3).abs();
      periodicityScore += deviation;
    }
    final secondaryScore = periodicityScore * 100.0;
    
    // Tertiary: Play balance (prefer players who played less)
    final playingPlayers = SetSignatures.getPlayingPlayers(set);
    var totalPlayed = 0;
    for (final player in playingPlayers) {
      totalPlayed += snapshot.gamesPlayedByPlayer[player] ?? 0;
    }
    final tertiaryScore = totalPlayed * 10.0;
    
    return primaryScore + secondaryScore + tertiaryScore;
  }
  
  /// Score a set (format-agnostic)
  static double scoreSet(
    PadelMatch set,
    TournamentSnapshot snapshot,
    int totalPlayers,
  ) {
    if (totalPlayers == 5) {
      return scoreSet5Player(set, snapshot);
    } else if (totalPlayers == 6) {
      return scoreSet6Player(set, snapshot);
    } else {
      // 4-player or other: simple play balance
      final playingPlayers = SetSignatures.getPlayingPlayers(set);
      var totalPlayed = 0;
      for (final player in playingPlayers) {
        totalPlayed += snapshot.gamesPlayedByPlayer[player] ?? 0;
      }
      return totalPlayed.toDouble();
    }
  }
}

/// Phase 5: Main Greedy Selection Algorithm
class MixerSortingEngine {
  /// Main sorting function - returns optimally ordered list of sets
  static List<PadelMatch> sortSchedule({
    required List<PadelMatch> allSets,
    required List<String> allPlayers,
    PadelMatch? forcedCurrentSet,
  }) {
    // Step 1: Calculate current state snapshot
    final snapshot = StateCalculator.calculateSnapshot(
      allSets: allSets,
      allPlayers: allPlayers,
      forcedCurrentSet: forcedCurrentSet,
    );
    
    // Step 2: Get unplayed sets to sort
    final unplayedSets = allSets.where((s) => s.status == 'upcoming').toList();
    
    if (unplayedSets.isEmpty) {
      return allSets; // Nothing to sort
    }
    
    // Step 3: Initialize sorting
    final sortedOrder = <PadelMatch>[];
    final remainingSets = List<PadelMatch>.from(unplayedSets);
    final virtualState = snapshot.copy();
    
    // Step 4: Main greedy loop
    while (remainingSets.isNotEmpty) {
      // 🔥 Separate high-priority sets (queuePriority > 0)
      final highPrioritySets = remainingSets.where((s) => s.queuePriority > 0).toList();
      // Filter out on-hold sets from normal priority candidates
      final normalPrioritySets = remainingSets
          .where((s) => s.queuePriority == 0 && !s.isOnHoldForPlayer)
          .toList();
      // Track on-hold sets separately
      final onHoldSets = remainingSets
          .where((s) => s.isOnHoldForPlayer && s.queuePriority == 0)
          .toList();
      
      // If there are high-priority sets, pick the highest priority one
      if (highPrioritySets.isNotEmpty) {
        // Sort by priority (highest first)
        highPrioritySets.sort((a, b) => b.queuePriority.compareTo(a.queuePriority));
        final chosenSet = highPrioritySets.first;
        
        // Add to sorted order
        sortedOrder.add(chosenSet);
        
        // Remove from remaining
        remainingSets.remove(chosenSet);
        
        // Update virtual state
        _updateVirtualState(virtualState, chosenSet, allPlayers);
        
        continue; // Skip to next iteration
      }
      
      // If only on-hold sets remain (no normal candidates), add first on-hold set
      if (normalPrioritySets.isEmpty && onHoldSets.isNotEmpty) {
        final chosenSet = onHoldSets.first;
        sortedOrder.add(chosenSet);
        remainingSets.remove(chosenSet);
        _updateVirtualState(virtualState, chosenSet, allPlayers);
        continue;
      }
      
      // Normal constraint-based selection for non-prioritized, non-held sets
      // Filter valid candidates
      var validCandidates = ConstraintValidator.filterValidSets(
        normalPrioritySets,
        virtualState,
      );
      
      // Fallback if no valid sets
      if (validCandidates.isEmpty) {
        print('⚠️ No valid sets with strict constraints, relaxing pair constraint...');
        validCandidates = ConstraintValidator.filterWithRelaxedPairs(
          normalPrioritySets,
          virtualState,
        );
      }
      
      // Last resort: take any remaining set (including on-hold if that's all that's left)
      if (validCandidates.isEmpty) {
        print('⚠️ No valid sets even with relaxed constraints, taking first remaining...');
        validCandidates = [remainingSets.first];
      }
      
      // Score all valid candidates
      final scoredSets = <MapEntry<PadelMatch, double>>[];
      for (final set in validCandidates) {
        final score = SetScorer.scoreSet(set, virtualState, allPlayers.length);
        scoredSets.add(MapEntry(set, score));
      }
      
      // Sort by score (lowest/best first)
      scoredSets.sort((a, b) => a.value.compareTo(b.value));
      
      // Select best set
      final chosenSet = scoredSets.first.key;
      
      // Add to sorted order
      sortedOrder.add(chosenSet);
      
      // Remove from remaining
      remainingSets.remove(chosenSet);
      
      // Update virtual state (simulate this game being played)
      _updateVirtualState(virtualState, chosenSet, allPlayers);
    }
    
    // Step 5: Combine done sets + current + sorted unplayed
    final finalSchedule = <PadelMatch>[];
    
    // Add done sets first
    final doneSets = allSets.where((s) => s.status == 'done').toList();
    doneSets.sort((a, b) => a.originalIndex.compareTo(b.originalIndex));
    finalSchedule.addAll(doneSets);
    
    // Add current set
    if (forcedCurrentSet != null) {
      finalSchedule.add(forcedCurrentSet);
    } else {
      final currentSet = allSets.where((s) => s.status == 'current').firstOrNull;
      if (currentSet != null) {
        finalSchedule.add(currentSet);
      }
    }
    
    // Add sorted unplayed sets
    finalSchedule.addAll(sortedOrder);
    
    // Add skipped sets at the end
    final skippedSets = allSets.where((s) => s.status == 'skipped').toList();
    skippedSets.sort((a, b) => a.originalIndex.compareTo(b.originalIndex));
    finalSchedule.addAll(skippedSets);
    
    return finalSchedule;
  }
  
  /// Update virtual state to simulate a game being played
  static void _updateVirtualState(
    TournamentSnapshot state,
    PadelMatch set,
    List<String> allPlayers,
  ) {
    // Update play counts
    final playingPlayers = SetSignatures.getPlayingPlayers(set);
    for (final player in playingPlayers) {
      state.gamesPlayedByPlayer[player] = 
          (state.gamesPlayedByPlayer[player] ?? 0) + 1;
      state.playerLastPlayedIndex[player] = set.originalIndex;
    }
    
    // Update sit-out counts
    final sittingPlayers = SetSignatures.getSittingPlayers(set);
    for (final player in sittingPlayers) {
      state.gamesSatByPlayer[player] = 
          (state.gamesSatByPlayer[player] ?? 0) + 1;
      state.playerLastSatIndex[player] = set.originalIndex;
    }
    
    // Update pair counts
    final pairSigs = SetSignatures.getPairSignatures(set);
    for (final pairSig in pairSigs) {
      state.pairPlayCount[pairSig] = 
          (state.pairPlayCount[pairSig] ?? 0) + 1;
    }
    
    // Update sit-out queue (for 5-player)
    if (allPlayers.length == 5 && sittingPlayers.isNotEmpty) {
      final sitter = sittingPlayers[0];
      state.sitOutQueue.remove(sitter);
      state.sitOutQueue.add(sitter);
    }
    
    // Update last game info
    state.lastGameSittingPlayers.clear();
    state.lastGameSittingPlayers.addAll(sittingPlayers);
    
    state.lastGamePairs.clear();
    state.lastGamePairs.addAll(pairSigs);
  }
}
