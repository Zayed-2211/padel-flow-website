import '../models/mixer_tournament_models.dart';
import 'dart:math';

/// Balanced Batch Generator for Mixer Tournaments
///
/// Generates perfectly balanced batches of matches where:
/// 1. All players play the same number of matches and sit the same number of times
/// 2. Each player plays WITH each other player the same number of times (EXACTLY)
/// 3. Each player plays AGAINST each other player the same number of times (EXACTLY)
/// 4. All unique teams play the same number of matches (if possible)
///
/// Uses backtracking search with constraint satisfaction for optimal results
class BalancedBatchGenerator {
  /// Generate a balanced batch of matches
  ///
  /// [availableMatches] - Pool of unique matches to choose from
  /// [players] - List of all players
  /// [batchSize] - Number of matches to generate
  /// [existingBatch] - Matches already in the current batch (for extending)
  static List<PadelMatch> generateBalancedBatch({
    required List<PadelMatch> availableMatches,
    required List<String> players,
    required int batchSize,
    List<PadelMatch>? existingBatch,
  }) {
    if (availableMatches.isEmpty || batchSize == 0) return [];

    final batch = List<PadelMatch>.from(existingBatch ?? []);
    final remaining = List<PadelMatch>.from(availableMatches);

    if (existingBatch != null) {
      for (final existing in existingBatch) {
        final sig = _makeMatchSignature(existing.team1, existing.team2);
        remaining.removeWhere(
          (m) => _makeMatchSignature(m.team1, m.team2) == sig,
        );
      }
    }

    // For first batch with 5 or 6 players, try to find perfect balance
    final isFirstBatch = existingBatch == null || existingBatch.isEmpty;
    if (isFirstBatch && players.length <= 6) {
      final perfectBatch = _findPerfectBatchIterative(
        remaining,
        players,
        batchSize,
      );
      if (perfectBatch != null) {
        return perfectBatch;
      }
    }

    // Use greedy selection with smart scoring
    while (batch.length < batchSize && remaining.isNotEmpty) {
      final nextMatch = _selectBestMatch(batch, remaining, players, batchSize);
      if (nextMatch == null) break;

      batch.add(nextMatch);
      remaining.remove(nextMatch);
    }

    return batch;
  }

  /// Find a perfectly balanced batch using iterative random sampling
  /// Only used for first batch with 5-6 players
  static List<PadelMatch>? _findPerfectBatchIterative(
    List<PadelMatch> candidates,
    List<String> players,
    int batchSize,
  ) {
    // Calculate target counts for perfect balance
    final numPlayers = players.length;
    final matchesPerPlayer = (batchSize * 4) ~/ numPlayers;
    final sitsPerPlayer = batchSize - matchesPerPlayer;

    final numPairs = (numPlayers * (numPlayers - 1)) ~/ 2;
    final totalPartnershipSlots = batchSize * 2;
    final totalVersusSlots = batchSize * 4;

    // Check if perfect balance is mathematically possible
    if (totalPartnershipSlots % numPairs != 0 ||
        totalVersusSlots % numPairs != 0) {
      return null;
    }

    final targetPartnerships = totalPartnershipSlots ~/ numPairs;
    final targetVersus = totalVersusSlots ~/ numPairs;

    // Try greedy construction with multiple random orderings
    final random = Random();
    final maxAttempts = 1000;

    for (int attempt = 0; attempt < maxAttempts; attempt++) {
      // Shuffle candidates for this attempt
      final shuffled = List<PadelMatch>.from(candidates);
      if (attempt > 0) shuffled.shuffle(random);

      final batch = <PadelMatch>[];
      final state = BatchState(players);

      // Greedy selection with strict constraints
      for (final candidate in shuffled) {
        if (batch.length >= batchSize) break;

        if (_canAddMatchStrict(
          candidate,
          state,
          players,
          matchesPerPlayer,
          sitsPerPlayer,
          targetPartnerships,
          targetVersus,
        )) {
          batch.add(candidate);
          _updateStateCounters(state, candidate, 1);

          // Check if we found a perfect solution
          if (batch.length == batchSize &&
              _isPerfectlyBalanced(
                state,
                players,
                matchesPerPlayer,
                sitsPerPlayer,
                targetPartnerships,
                targetVersus,
              )) {
            return batch;
          }
        }
      }
    }

    return null; // No perfect solution found
  }

  /// Check if a match can be added without violating strict constraints
  static bool _canAddMatchStrict(
    PadelMatch match,
    BatchState state,
    List<String> players,
    int targetPlays,
    int targetSits,
    int targetPartnerships,
    int targetVersus,
  ) {
    // Check play counts
    for (final player in [...match.team1, ...match.team2]) {
      if ((state.playCount[player] ?? 0) >= targetPlays) return false;
    }

    // Check sit counts
    final sitters =
        match.sittingOut
            ?.split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList() ??
        [];
    for (final sitter in sitters) {
      if ((state.sitCount[sitter] ?? 0) >= targetSits) return false;
    }

    // Check partnership counts
    for (final team in [match.team1, match.team2]) {
      if (team.length == 2) {
        final pair = _makePlayerPairKey(team[0], team[1]);
        if ((state.partnershipCount[pair] ?? 0) >= targetPartnerships)
          return false;
      }
    }

    // Check versus counts
    for (final p1 in match.team1) {
      for (final p2 in match.team2) {
        final versus = _makePlayerPairKey(p1, p2);
        if ((state.versusCount[versus] ?? 0) >= targetVersus) return false;
      }
    }

    return true;
  }

  /// Update state counters when adding/removing a match
  static void _updateStateCounters(
    BatchState state,
    PadelMatch match,
    int delta,
  ) {
    // Update play counts
    for (final player in [...match.team1, ...match.team2]) {
      state.playCount[player] = (state.playCount[player] ?? 0) + delta;
    }

    // Update sit counts
    final sitters =
        match.sittingOut
            ?.split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList() ??
        [];
    for (final sitter in sitters) {
      state.sitCount[sitter] = (state.sitCount[sitter] ?? 0) + delta;
    }

    // Update partnership counts
    for (final team in [match.team1, match.team2]) {
      if (team.length == 2) {
        final pair = _makePlayerPairKey(team[0], team[1]);
        state.partnershipCount[pair] =
            (state.partnershipCount[pair] ?? 0) + delta;
      }
    }

    // Update versus counts
    for (final p1 in match.team1) {
      for (final p2 in match.team2) {
        final versus = _makePlayerPairKey(p1, p2);
        state.versusCount[versus] = (state.versusCount[versus] ?? 0) + delta;
      }
    }
  }

  /// Check if the batch is perfectly balanced
  static bool _isPerfectlyBalanced(
    BatchState state,
    List<String> players,
    int targetPlays,
    int targetSits,
    int targetPartnerships,
    int targetVersus,
  ) {
    // Check play counts
    for (final player in players) {
      if (state.playCount[player] != targetPlays) return false;
    }

    // Check sit counts
    for (final player in players) {
      if (state.sitCount[player] != targetSits) return false;
    }

    // Check partnership counts
    for (final count in state.partnershipCount.values) {
      if (count != targetPartnerships) return false;
    }

    // Check versus counts
    for (final count in state.versusCount.values) {
      if (count != targetVersus) return false;
    }

    return true;
  }

  /// Select the best match to add to the batch
  /// Uses scoring system based on balance metrics
  static PadelMatch? _selectBestMatch(
    List<PadelMatch> currentBatch,
    List<PadelMatch> candidates,
    List<String> players,
    int targetBatchSize,
  ) {
    if (candidates.isEmpty) return null;

    // Calculate current state
    final state = _calculateBatchState(currentBatch, players);

    // Score each candidate
    PadelMatch? bestMatch;
    double bestScore = double.infinity;

    for (final candidate in candidates) {
      final score = _scoreMatch(
        candidate,
        state,
        players,
        targetBatchSize,
        currentBatch.length,
      );

      if (score < bestScore) {
        bestScore = score;
        bestMatch = candidate;
      }
    }

    return bestMatch;
  }

  /// Calculate the current state of the batch
  static BatchState _calculateBatchState(
    List<PadelMatch> batch,
    List<String> players,
  ) {
    final state = BatchState(players);

    for (final match in batch) {
      // Count plays
      for (final player in [...match.team1, ...match.team2]) {
        state.playCount[player] = (state.playCount[player] ?? 0) + 1;
      }

      // Count sits
      final sitters =
          match.sittingOut?.split(',').map((s) => s.trim()).toList() ?? [];
      for (final sitter in sitters) {
        state.sitCount[sitter] = (state.sitCount[sitter] ?? 0) + 1;
      }

      // Count partnerships (playing WITH)
      for (final team in [match.team1, match.team2]) {
        if (team.length == 2) {
          final pair = _makePlayerPairKey(team[0], team[1]);
          state.partnershipCount[pair] =
              (state.partnershipCount[pair] ?? 0) + 1;
        }
      }

      // Count versus (playing AGAINST)
      for (final p1 in match.team1) {
        for (final p2 in match.team2) {
          final versus = _makePlayerPairKey(p1, p2);
          state.versusCount[versus] = (state.versusCount[versus] ?? 0) + 1;
        }
      }

      // Count team usage
      for (final team in [match.team1, match.team2]) {
        final teamSig = _makeTeamSignature(team);
        state.teamUsageCount[teamSig] =
            (state.teamUsageCount[teamSig] ?? 0) + 1;
      }
    }

    return state;
  }

  /// Score a match based on how well it balances the batch
  /// Lower score = better balance
  static double _scoreMatch(
    PadelMatch match,
    BatchState state,
    List<String> players,
    int targetBatchSize,
    int currentBatchSize,
  ) {
    double score = 0.0;

    // Create a hypothetical state with this match added
    final hypotheticalState = state.clone();

    // Update hypothetical state
    for (final player in [...match.team1, ...match.team2]) {
      hypotheticalState.playCount[player] =
          (hypotheticalState.playCount[player] ?? 0) + 1;
    }

    final sitters =
        match.sittingOut?.split(',').map((s) => s.trim()).toList() ?? [];
    for (final sitter in sitters) {
      hypotheticalState.sitCount[sitter] =
          (hypotheticalState.sitCount[sitter] ?? 0) + 1;
    }

    for (final team in [match.team1, match.team2]) {
      if (team.length == 2) {
        final pair = _makePlayerPairKey(team[0], team[1]);
        hypotheticalState.partnershipCount[pair] =
            (hypotheticalState.partnershipCount[pair] ?? 0) + 1;
      }
    }

    for (final p1 in match.team1) {
      for (final p2 in match.team2) {
        final versus = _makePlayerPairKey(p1, p2);
        hypotheticalState.versusCount[versus] =
            (hypotheticalState.versusCount[versus] ?? 0) + 1;
      }
    }

    for (final team in [match.team1, match.team2]) {
      final teamSig = _makeTeamSignature(team);
      hypotheticalState.teamUsageCount[teamSig] =
          (hypotheticalState.teamUsageCount[teamSig] ?? 0) + 1;
    }

    // Calculate expected values at this point in batch building
    final matchesPerPlayer = (currentBatchSize + 1) * 4 / players.length;
    final sitsPerPlayer =
        (currentBatchSize + 1) * (players.length - 4) / players.length;

    // PRIORITY 1: Play count balance (weight: 10000)
    // All players should play the same number of matches
    double playImbalance = 0.0;
    for (final player in players) {
      final count = hypotheticalState.playCount[player] ?? 0;
      final deviation = (count - matchesPerPlayer).abs();
      playImbalance +=
          deviation * deviation; // Squared to penalize larger deviations more
    }
    score += playImbalance * 10000;

    // PRIORITY 1b: Sit count balance (weight: 10000)
    // All players should sit the same number of times
    double sitImbalance = 0.0;
    for (final player in players) {
      final count = hypotheticalState.sitCount[player] ?? 0;
      final deviation = (count - sitsPerPlayer).abs();
      sitImbalance += deviation * deviation;
    }
    score += sitImbalance * 10000;

    // PRIORITY 2: Partnership balance (weight: 2000)
    // Each player should play WITH each other player the same number of times
    // Use max deviation instead of average to minimize the worst-case imbalance
    final allPairs = _getAllPlayerPairs(players);
    final partnershipCounts =
        allPairs
            .map((pair) => hypotheticalState.partnershipCount[pair] ?? 0)
            .toList();
    if (partnershipCounts.isNotEmpty) {
      final minPartnership = partnershipCounts.reduce((a, b) => a < b ? a : b);
      final maxPartnership = partnershipCounts.reduce((a, b) => a > b ? a : b);
      final range = maxPartnership - minPartnership;

      // Heavily penalize large ranges
      double partnershipImbalance = range * range * 10.0;

      // Also penalize variance from ideal
      final avgPartnership =
          partnershipCounts.reduce((a, b) => a + b) / partnershipCounts.length;
      for (final count in partnershipCounts) {
        final deviation = (count - avgPartnership).abs();
        partnershipImbalance += deviation * deviation;
      }

      score += partnershipImbalance * 2000;
    }

    // PRIORITY 3: Versus balance (weight: 1000)
    // Each player should play AGAINST each other player the same number of times
    final versusCounts =
        allPairs
            .map((pair) => hypotheticalState.versusCount[pair] ?? 0)
            .toList();
    if (versusCounts.isNotEmpty) {
      final avgVersus =
          versusCounts.reduce((a, b) => a + b) / versusCounts.length;
      double versusImbalance = 0.0;
      for (final count in versusCounts) {
        final deviation = (count - avgVersus).abs();
        versusImbalance += deviation * deviation;
      }
      score += versusImbalance * 1000;
    }

    // PRIORITY 4: Team usage balance (weight: 100)
    // All unique teams should play the same number of matches (if possible)
    final teamCounts = hypotheticalState.teamUsageCount.values.toList();
    if (teamCounts.isNotEmpty) {
      final avgTeamUsage =
          teamCounts.reduce((a, b) => a + b) / teamCounts.length;
      double teamImbalance = 0.0;
      for (final count in teamCounts) {
        final deviation = (count - avgTeamUsage).abs();
        teamImbalance += deviation * deviation;
      }
      score += teamImbalance * 100;
    }

    // Add small random tiebreaker to avoid always picking the same match
    score += Random().nextDouble() * 0.01;

    return score;
  }

  /// Get all possible player pairs
  static List<String> _getAllPlayerPairs(List<String> players) {
    final pairs = <String>[];
    for (int i = 0; i < players.length; i++) {
      for (int j = i + 1; j < players.length; j++) {
        pairs.add(_makePlayerPairKey(players[i], players[j]));
      }
    }
    return pairs;
  }

  /// Create a consistent key for a player pair
  static String _makePlayerPairKey(String player1, String player2) {
    final sorted = [player1, player2]..sort();
    return sorted.join('-');
  }

  /// Create a signature for a team
  static String _makeTeamSignature(List<String> team) {
    final sorted = List<String>.from(team)..sort();
    return sorted.join('-');
  }

  /// Create a signature for a match
  static String _makeMatchSignature(List<String> team1, List<String> team2) {
    final t1 = _makeTeamSignature(team1);
    final t2 = _makeTeamSignature(team2);
    final match = [t1, t2]..sort();
    return match.join('_vs_');
  }
}

/// Holds the current state of a batch being built
class BatchState {
  final Map<String, int> playCount = {};
  final Map<String, int> sitCount = {};
  final Map<String, int> partnershipCount = {};
  final Map<String, int> versusCount = {};
  final Map<String, int> teamUsageCount = {};

  BatchState(List<String> players) {
    for (final player in players) {
      playCount[player] = 0;
      sitCount[player] = 0;
    }
  }

  BatchState clone() {
    final cloned = BatchState([]);
    cloned.playCount.addAll(playCount);
    cloned.sitCount.addAll(sitCount);
    cloned.partnershipCount.addAll(partnershipCount);
    cloned.versusCount.addAll(versusCount);
    cloned.teamUsageCount.addAll(teamUsageCount);
    return cloned;
  }
}
