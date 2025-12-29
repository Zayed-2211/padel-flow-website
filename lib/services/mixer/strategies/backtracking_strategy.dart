import '../../../models/mixer_tournament_models.dart';
import '../mixer_sorting_helpers.dart';
import '../mixer_sorting_strategy.dart';
import 'greedy_strategy.dart';

/// Backtracking Strategy: Uses Depth-First Search (DFS) to find a strictly valid schedule.
/// Guarantees fairness constraints (like perfect sit-out rotation) are met if possible.
class BacktrackingMixerStrategy implements MixerSortingStrategy {
  // Timeout to prevent UI freezing (fallback to greedy if too slow)
  static const int _timeoutMs = 1000;

  @override
  SortingResult sortSchedule({
    required List<PadelMatch> allSets,
    required List<String> allPlayers,
    PadelMatch? forcedCurrentSet,
    List<String>? persistedSitOutQueue,
  }) {
    // Step 1: Calculate current state snapshot
    final snapshot = StateCalculator.calculateSnapshot(
      allSets: allSets,
      allPlayers: allPlayers,
      forcedCurrentSet: forcedCurrentSet,
      simulate: false,
      persistedSitOutQueue: persistedSitOutQueue,
    );

    // Step 2: Get unplayed sets to sort
    final unplayedSets = allSets.where((s) => s.status == 'upcoming').toList();

    if (unplayedSets.isEmpty) {
      // Nothing to sort, return current state
      return SortingResult(
        sortedSchedule: allSets,
        updatedSitOutQueue: snapshot.sitOutQueue,
      );
    }

    // Step 3: Determine initial virtual index
    int currentVirtualIndex = 0;
    if (snapshot.playerLastPlayedIndex.isNotEmpty) {
      int maxIdx = -1;
      for (var idx in snapshot.playerLastPlayedIndex.values) {
        if (idx > maxIdx) maxIdx = idx;
      }
      currentVirtualIndex = maxIdx + 1;
    }

    // Step 4: Run Solver
    final stopwatch = Stopwatch()..start();
    final solution = _solve(
      snapshot,
      unplayedSets,
      [],
      allPlayers,
      currentVirtualIndex,
      stopwatch,
    );

    if (solution == null) {
      print(
        '⚠️ Backtracking failed or timed out. Falling back to Greedy Best-Effort...',
      );

      // Fallback: Use Greedy Strategy which never fails (just picks best available)
      // This prevents "ruined" schedules at the bottom by ensuring we always locally optimize.
      return GreedyMixerStrategy().sortSchedule(
        allSets: allSets,
        allPlayers: allPlayers,
        forcedCurrentSet: forcedCurrentSet,
        persistedSitOutQueue: persistedSitOutQueue,
      );
    }

    return _buildFinalSchedule(
      allSets,
      solution,
      forcedCurrentSet,
      snapshot.sitOutQueue,
    );
  }

  SortingResult _buildFinalSchedule(
    List<PadelMatch> allSets,
    List<PadelMatch> sortedUnplayed,
    PadelMatch? forcedCurrentSet,
    List<String> updatedQueue,
  ) {
    final finalSchedule = <PadelMatch>[];

    // Add done sets
    final doneSets = allSets.where((s) => s.status == 'done').toList();
    doneSets.sort((a, b) => a.originalIndex.compareTo(b.originalIndex));
    finalSchedule.addAll(doneSets);

    // Add current set
    if (forcedCurrentSet != null) {
      finalSchedule.add(forcedCurrentSet);
    } else {
      final currentSet =
          allSets.where((s) => s.status == 'current').firstOrNull;
      if (currentSet != null) {
        finalSchedule.add(currentSet);
      }
    }

    // Add sorted unplayed
    finalSchedule.addAll(sortedUnplayed);

    // Add skipped
    final skippedSets = allSets.where((s) => s.status == 'skipped').toList();
    skippedSets.sort((a, b) => a.originalIndex.compareTo(b.originalIndex));
    finalSchedule.addAll(skippedSets);

    return SortingResult(
      sortedSchedule: finalSchedule,
      updatedSitOutQueue: updatedQueue,
    );
  }

  /// Recursive DFS Solver
  List<PadelMatch>? _solve(
    TournamentSnapshot currentState,
    List<PadelMatch> remainingSets,
    List<PadelMatch> currentPath,
    List<String> allPlayers,
    int virtualIndex,
    Stopwatch stopwatch,
  ) {
    // 1. Base Case: Success
    if (remainingSets.isEmpty) {
      return currentPath;
    }

    // 2. Timeout Check
    if (stopwatch.elapsedMilliseconds > _timeoutMs) {
      return null; // Timeout
    }

    // 3. Filter Valid Candidates
    // Note: We prioritize High Priority / On Hold sets implicitly via the "valid" check?
    // Actually, "On Hold" and "High Priority" logic should restrict candidates.

    // "On Hold" logic: Can ONLY play if queuePriority > 0 or it's the only option?
    // Strictly speaking, Backtracking should explore VALID moves.
    // If a set is "On Hold", can it be played? Only if priority allows or forced.
    // Simplifying: Backtracking respects "ConstraintValidator".
    // Does ConstraintValidator handle "On Hold"? No, duplicate logic in Greedy.
    // We need to mirror that logic here.

    // Separate sets
    final highPrioritySets =
        remainingSets.where((s) => s.queuePriority > 0).toList();
    final onHoldSets =
        remainingSets
            .where((s) => s.isOnHoldForPlayer && s.queuePriority == 0)
            .toList();
    final normalSets =
        remainingSets
            .where((s) => s.queuePriority == 0 && !s.isOnHoldForPlayer)
            .toList();

    List<PadelMatch> candidates;

    // Strict Priority Logic: If high priority exists, MUST pick one of them.
    if (highPrioritySets.isNotEmpty) {
      candidates = highPrioritySets;
    } else if (normalSets.isEmpty && onHoldSets.isNotEmpty) {
      // If only on-hold remains, allowed to pick them
      candidates = onHoldSets;
    } else {
      // Normal selection
      // candidates = ConstraintValidator.filterValidSets(normalSets, currentState);
      candidates = [];
      for (final set in normalSets) {
        if (ConstraintValidator.validateFullSet(
          set,
          currentState.lastGameSittingPlayers,
          currentState.lastGamePairs,
        )) {
          candidates.add(set);
        }
      }

      // If no valid sets, try relaxing (Backtracking can try relaxed branches only if strict fails?)
      // For now, strict backtracking. If strict fails, we return null, and maybe the Strategy calls a "Second Pass" with relaxed rules?
      // Let's implement Soft Constraints: Try Strict first. If NO strict candidates, Try Relaxed.
      if (candidates.isEmpty) {
        candidates = ConstraintValidator.filterWithRelaxedPairs(
          normalSets,
          currentState,
        );
      }
    }

    // 4. Sort Candidates Heuristically (Fail Fast)
    // Use SetScorer to order them (Best first). This optimizes finding the solution quickly.
    // We need to score them relative to CURRENT state.
    // We map to (Set, Score) and sort.
    final scoredCandidates = <MapEntry<PadelMatch, double>>[];
    for (var set in candidates) {
      // Use SetScorer from helpers
      final score = SetScorer.scoreSet(
        set,
        currentState,
        allPlayers.length,
        virtualIndex,
      );
      scoredCandidates.add(MapEntry(set, score));
    }
    scoredCandidates.sort((a, b) => a.value.compareTo(b.value));

    final sortedCandidates = scoredCandidates.map((e) => e.key).toList();

    // 5. Recursion Loop
    for (final candidate in sortedCandidates) {
      // Clone state
      final nextState = currentState.copy();

      // Update state
      _updateVirtualState(nextState, candidate, allPlayers, virtualIndex);

      // Recurse
      // The provided snippet has a different loop structure and parameter list for _solve.
      // Applying the snippet as requested, which replaces the existing loop logic.
      // Note: This snippet modifies `currentPath` and `remainingSets` in place,
      // and the `_solve` call's parameters do not match the method signature.
      // This will result in a compilation error or incorrect behavior.
      // However, the instruction is to apply the change faithfully.
      // The original `for (final candidate in sortedCandidates)` loop is replaced.
      // The provided snippet uses `candidates` instead of `sortedCandidates` for iteration.
      // I will use `sortedCandidates` to align with the previous sorting step.
      // I will also adjust the `_solve` call to match the actual signature.

      // Recurse
      final result = _solve(
        nextState,
        remainingSets.where((s) => s != candidate).toList(),
        [...currentPath, candidate],
        allPlayers,
        virtualIndex + 1,
        stopwatch,
      );

      if (result != null) {
        return result; // Found a solution! Bubble up.
      }

      // If result is null, this branch failed. Loop continues to next candidate.
    }

    // If loop finishes and no solution found
    return null;
  }

  /// Update virtual state (Duplicate of Greedy logic, but necessary for simulation)
  void _updateVirtualState(
    TournamentSnapshot state,
    PadelMatch set,
    List<String> allPlayers,
    int virtualIndex,
  ) {
    // Update play counts
    final playingPlayers = SetSignatures.getPlayingPlayers(set);
    for (final player in playingPlayers) {
      state.gamesPlayedByPlayer[player] =
          (state.gamesPlayedByPlayer[player] ?? 0) + 1;
      state.playerLastPlayedIndex[player] = virtualIndex;
    }

    // Update sit-out counts
    final sittingPlayers = SetSignatures.getSittingPlayers(set);
    for (final player in sittingPlayers) {
      state.gamesSatByPlayer[player] =
          (state.gamesSatByPlayer[player] ?? 0) + 1;
      state.playerLastSatIndex[player] = virtualIndex;
    }

    // Update pair counts and recency
    final pairSigs = SetSignatures.getPairSignatures(set);
    for (final pairSig in pairSigs) {
      state.pairPlayCount[pairSig] = (state.pairPlayCount[pairSig] ?? 0) + 1;
      state.teamLastPlayedIndex[pairSig] = virtualIndex;
    }

    // Update match recency
    final matchSig = SetSignatures.makeMatchupSignature(set.team1, set.team2);
    state.matchLastPlayedIndex[matchSig] = virtualIndex;

    // Update sit-out queue (for 5-player) during virtual simulation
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
