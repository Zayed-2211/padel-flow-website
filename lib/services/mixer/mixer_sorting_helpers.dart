import '../../models/mixer_tournament_models.dart';
import 'simple_sitout_queue.dart';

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

  // Recency tracking (NEW)
  final Map<String, int> teamLastPlayedIndex;
  final Map<String, int> matchLastPlayedIndex;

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
    required this.teamLastPlayedIndex,
    required this.matchLastPlayedIndex,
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
      teamLastPlayedIndex: {},
      matchLastPlayedIndex: {},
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
      teamLastPlayedIndex: Map<String, int>.from(teamLastPlayedIndex),
      matchLastPlayedIndex: Map<String, int>.from(matchLastPlayedIndex),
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
    return [makePairSignature(set.team1), makePairSignature(set.team2)];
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
    bool simulate = false, // If true, includes all sets regardless of status
    List<String>?
    persistedSitOutQueue, // CRITICAL: Use persisted queue if available
  }) {
    // SIMPLIFIED: Use simple queue calculation
    // Calculate the correct queue from completed matches
    final calculatedQueue = SimpleSitOutQueue.calculateQueue(
      allPlayers: allPlayers,
      allMatches: allSets,
      initialQueue: persistedSitOutQueue,
    );

    // Initialize snapshot with calculated queue
    final snapshot = TournamentSnapshot(
      gamesPlayedByPlayer: {for (var p in allPlayers) p: 0},
      gamesSatByPlayer: {for (var p in allPlayers) p: 0},
      pairPlayCount: {},
      lastGameSittingPlayers: [],
      lastGamePairs: [],
      lastGameMatchup: null,
      sitOutQueue: calculatedQueue,
      playerLastPlayedIndex: {for (var p in allPlayers) p: -1},
      playerLastSatIndex: {for (var p in allPlayers) p: -1},
      teamLastPlayedIndex: {},
      matchLastPlayedIndex: {},
    );

    // Get sets to analyze
    final setsToAnalyze = <PadelMatch>[];

    if (simulate) {
      // In simulation mode (e.g. sorting), we treat ALL passed sets as valid history
      setsToAnalyze.addAll(allSets);
    } else {
      // In live mode, only look at done/current sets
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
    }

    // Sort by originalIndex to process chronologically ONLY if not simulating
    // In simulation, we typically pass sets in the order we want to process them
    if (!simulate) {
      setsToAnalyze.sort((a, b) => a.originalIndex.compareTo(b.originalIndex));
    }

    // Process each set
    for (var i = 0; i < setsToAnalyze.length; i++) {
      final set = setsToAnalyze[i];
      // CRITICAL FIX: Use sequential processing index (i) for recency tracking,
      // NOT originalIndex. This ensures that when "Play Now" disrupts order,
      // recency is calculated based on ACTUAL play order, not design order.
      final gameIndex = i;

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
        snapshot.teamLastPlayedIndex[pairSig] = gameIndex; // Track last played
      }

      // Track match recency
      final matchSig = SetSignatures.makeMatchupSignature(set.team1, set.team2);
      snapshot.matchLastPlayedIndex[matchSig] = gameIndex;

      // NOTE: Queue rotation is now handled by SimpleSitOutQueue.calculateQueue()
      // No need to manually rotate here - the queue is already correct!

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
  static bool canPairPlayAgain(
    String pairSignature,
    List<String> lastGamePairs,
  ) {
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
  static double scoreSet5Player(
    PadelMatch set,
    TournamentSnapshot snapshot,
    int currentVirtualIndex,
  ) {
    final sittingPlayers = SetSignatures.getSittingPlayers(set);
    if (sittingPlayers.isEmpty) return 999999.0;

    final sitter = sittingPlayers[0];

    // Primary: Queue position (lower is better)
    final queuePosition = snapshot.sitOutQueue.indexOf(sitter);
    // Drastically increased weight to prioritize rotation over recency penalties (was 1000.0)
    final primaryScore = queuePosition * 100000.0;

    // Secondary: Sit-out balance (prefer who sat less)
    final sitCount = snapshot.gamesSatByPlayer[sitter] ?? 0;
    final secondaryScore = sitCount * 10000.0;

    // Tertiary: Play balance (prefer players who played less)
    final playingPlayers = SetSignatures.getPlayingPlayers(set);
    var totalPlayed = 0;
    for (final player in playingPlayers) {
      totalPlayed += snapshot.gamesPlayedByPlayer[player] ?? 0;
    }
    final tertiaryScore = totalPlayed * 100.0;

    // Quaternary: Player Recency (Prefer those waiting longer)
    final playerRecency = _calculatePlayerRecencyPenalty(
      set,
      snapshot,
      currentVirtualIndex,
    );

    // Pair Recency Penalty
    final pairRecency = _calculateRecencyPenalty(
      set,
      snapshot,
      currentVirtualIndex,
    );

    // Tie-breaker: FIFO (Reduced from 2000.0 since Queue is now fixed)
    // Keep small weight to maintain deterministic order for identical candidates.
    final indexPenalty = set.originalIndex * 0.1;

    return primaryScore +
        secondaryScore +
        tertiaryScore +
        playerRecency +
        pairRecency +
        indexPenalty;
  }

  /// Score a set for 6-player format
  static double scoreSet6Player(
    PadelMatch set,
    TournamentSnapshot snapshot,
    int currentVirtualIndex,
  ) {
    final sittingPlayers = SetSignatures.getSittingPlayers(set);
    if (sittingPlayers.length != 2) return 999999.0;

    // Primary: Average sit-out count (prefer who sat less)
    final sit1Count = snapshot.gamesSatByPlayer[sittingPlayers[0]] ?? 0;
    final sit2Count = snapshot.gamesSatByPlayer[sittingPlayers[1]] ?? 0;
    final avgSitCount = (sit1Count + sit2Count) / 2.0;
    // Increased weight for fairness
    final primaryScore = avgSitCount * 50000.0;

    // Secondary: Periodicity adherence (prefer ~3 games since last sit)
    var periodicityScore = 0.0;
    for (final sitter in sittingPlayers) {
      final lastSatIndex = snapshot.playerLastSatIndex[sitter] ?? -1;
      final gamesSinceLastSit = currentVirtualIndex - lastSatIndex;
      // Prefer players where games_since_last_sit is close to 3
      final deviation = (gamesSinceLastSit - 3).abs();
      periodicityScore += deviation;
    }
    final secondaryScore = periodicityScore * 1000.0;

    // Tertiary: Play balance (prefer players who played less)
    final playingPlayers = SetSignatures.getPlayingPlayers(set);
    var totalPlayed = 0;
    for (final player in playingPlayers) {
      totalPlayed += snapshot.gamesPlayedByPlayer[player] ?? 0;
    }
    final tertiaryScore = totalPlayed * 100.0;

    // Quaternary: Player Recency (Prefer those waiting longer)
    final playerRecency = _calculatePlayerRecencyPenalty(
      set,
      snapshot,
      currentVirtualIndex,
    );

    // Recency Penalty (Pair/Match)
    final pairRecency = _calculateRecencyPenalty(
      set,
      snapshot,
      currentVirtualIndex,
    );

    // Low index penalty for stable sorting
    final indexPenalty = set.originalIndex * 0.1;

    return primaryScore +
        secondaryScore +
        tertiaryScore +
        playerRecency +
        pairRecency +
        indexPenalty;
  }

  /// Score a set for 7-player format
  static double scoreSet7Player(
    PadelMatch set,
    TournamentSnapshot snapshot,
    int currentVirtualIndex,
  ) {
    final sittingPlayers = SetSignatures.getSittingPlayers(set);
    if (sittingPlayers.length != 3) return 999999.0;

    // Primary: Sit-out balance (Goal: 3 players sit)
    // We want the 3 players who have sat the least to sit now.
    var sitScore = 0.0;
    for (final sitter in sittingPlayers) {
      final sitCount = snapshot.gamesSatByPlayer[sitter] ?? 0;
      // If you've sat a lot, high penalty to sit again.
      sitScore += sitCount * 50000.0;
    }

    // Secondary: Play balance
    var playScore = 0.0;
    final playingPlayers = SetSignatures.getPlayingPlayers(set);
    for (final player in playingPlayers) {
      final playCount = snapshot.gamesPlayedByPlayer[player] ?? 0;
      playScore += playCount * 10.0;
    }

    // Tertiary: Recency (Pair/Match)
    final pairRecency = _calculateRecencyPenalty(
      set,
      snapshot,
      currentVirtualIndex,
    );

    // Quaternary: Player Recency (Prefer those waiting longer)
    final playerRecency = _calculatePlayerRecencyPenalty(
      set,
      snapshot,
      currentVirtualIndex,
    );

    // Low index penalty
    final indexPenalty = set.originalIndex * 0.1;

    return sitScore + playScore + pairRecency + playerRecency + indexPenalty;
  }

  /// Calculate penalty for recent repeats (Teams or Matchups)
  static double _calculateRecencyPenalty(
    PadelMatch set,
    TournamentSnapshot snapshot,
    int currentVirtualIndex,
  ) {
    double penalty = 0.0;
    final currentIndex =
        currentVirtualIndex; // Use virtual index for simulation time

    // 1. Team Recency (avoid same pair playing too soon)
    final pairSigs = SetSignatures.getPairSignatures(set);
    for (final sig in pairSigs) {
      if (snapshot.teamLastPlayedIndex.containsKey(sig)) {
        final lastIdx = snapshot.teamLastPlayedIndex[sig]!;
        final diff = currentIndex - lastIdx;
        // Severe penalty if played within last 2 games
        if (diff < 2)
          penalty += 50000.0;
        // Moderate penalty if within last 5 games
        else if (diff < 5)
          penalty += (5 - diff) * 500.0;
      }
    }

    // 2. Match Recency (avoid exact same match too soon)
    final matchSig = SetSignatures.makeMatchupSignature(set.team1, set.team2);
    if (snapshot.matchLastPlayedIndex.containsKey(matchSig)) {
      final lastIdx = snapshot.matchLastPlayedIndex[matchSig]!;
      final diff = currentIndex - lastIdx;
      // Avoid exact rematch within 10 games if possible
      if (diff < 10) penalty += (10 - diff) * 100.0;
    }

    return penalty;
  }

  /// Calculate penalty based on individual player recency (Fatigue/Wait Balance)
  /// LOWER score = BETTER. Prioritizes players who waited longest.
  /// - Recently played players get HIGH penalty (bad)
  /// - Long-waiting players get BONUS (good, negative penalty)
  static double _calculatePlayerRecencyPenalty(
    PadelMatch set,
    TournamentSnapshot snapshot,
    int currentVirtualIndex,
  ) {
    double penalty = 0.0;
    final playingPlayers = SetSignatures.getPlayingPlayers(set);

    for (final player in playingPlayers) {
      final lastIdx = snapshot.playerLastPlayedIndex[player] ?? -1;
      if (lastIdx == -1) {
        // Never played = Highest priority (give them a big BONUS)
        penalty -= 5000.0;
        continue;
      }

      final gamesWaited = currentVirtualIndex - lastIdx;

      if (gamesWaited <= 1) {
        // Just played last game. High penalty (pushes them back).
        penalty += 2000.0;
      } else if (gamesWaited >= 3) {
        // Waited 3+ games. Give them a BONUS to prioritize playing.
        // The longer they waited, the bigger the bonus.
        penalty -= gamesWaited * 500.0;
      } else {
        // Waited 2 games. Neutral (small penalty).
        penalty += 200.0;
      }
    }
    return penalty;
  }

  /// Score a set (format-agnostic)
  static double scoreSet(
    PadelMatch set,
    TournamentSnapshot snapshot,
    int totalPlayers,
    int currentVirtualIndex,
  ) {
    if (totalPlayers == 5) {
      return scoreSet5Player(set, snapshot, currentVirtualIndex);
    } else if (totalPlayers == 6) {
      return scoreSet6Player(set, snapshot, currentVirtualIndex);
    } else if (totalPlayers == 7) {
      return scoreSet7Player(set, snapshot, currentVirtualIndex);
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
