import '../../../models/mixer_tournament_models.dart';
import '../mixer_sorting_helpers.dart';
import '../mixer_sorting_strategy.dart';

/// Greedy Strategy: The original "Points System" sorting engine.
/// Fast, but can get stuck in local optima.
class GreedyMixerStrategy implements MixerSortingStrategy {
  @override
  SortingResult sortSchedule({
    required List<PadelMatch> allSets,
    required List<String> allPlayers,
    PadelMatch? forcedCurrentSet,
    List<String>? persistedSitOutQueue,
  }) {
    // Step 1: Calculate current state snapshot
    // First, construct the list of sets that represent the current state for simulation.
    // This includes all 'done' sets and the 'forcedCurrentSet' if it exists.
    final currentSortedSets = <PadelMatch>[];
    currentSortedSets.addAll(allSets.where((s) => s.status == 'done'));
    if (forcedCurrentSet != null) {
      currentSortedSets.add(forcedCurrentSet);
    } else {
      final currentSet =
          allSets.where((s) => s.status == 'current').firstOrNull;
      if (currentSet != null) {
        currentSortedSets.add(currentSet);
      }
    }

    final snapshot = StateCalculator.calculateSnapshot(
      allSets: currentSortedSets,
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

    // Step 3: Initialize sorting
    final sortedOrder = <PadelMatch>[];
    final remainingSets = List<PadelMatch>.from(unplayedSets);
    final virtualState = snapshot.copy();

    // Determine initial virtual index based on max played index
    int currentVirtualIndex = 0;
    if (snapshot.playerLastPlayedIndex.isNotEmpty) {
      int maxIdx = -1;
      for (var idx in snapshot.playerLastPlayedIndex.values) {
        if (idx > maxIdx) maxIdx = idx;
      }
      currentVirtualIndex = maxIdx + 1;
    }

    // Step 4: Main greedy loop
    while (remainingSets.isNotEmpty) {
      // 🔥 Separate high-priority sets (queuePriority > 0)
      final highPrioritySets =
          remainingSets.where((s) => s.queuePriority > 0).toList();
      // Filter out on-hold sets from normal priority candidates
      final normalPrioritySets =
          remainingSets
              .where((s) => s.queuePriority == 0 && !s.isOnHoldForPlayer)
              .toList();
      // Track on-hold sets separately
      final onHoldSets =
          remainingSets
              .where((s) => s.isOnHoldForPlayer && s.queuePriority == 0)
              .toList();

      // If there are high-priority sets, pick the highest priority one
      if (highPrioritySets.isNotEmpty) {
        // Sort by priority (highest first)
        highPrioritySets.sort(
          (a, b) => b.queuePriority.compareTo(a.queuePriority),
        );
        final chosenSet = highPrioritySets.first;

        // Add to sorted order
        sortedOrder.add(chosenSet);

        // Remove from remaining
        remainingSets.remove(chosenSet);

        // Update virtual state
        _updateVirtualState(
          virtualState,
          chosenSet,
          allPlayers,
          currentVirtualIndex,
        );
        currentVirtualIndex++;

        continue; // Skip to next iteration
      }

      // If only on-hold sets remain (no normal candidates), add first on-hold set
      if (normalPrioritySets.isEmpty && onHoldSets.isNotEmpty) {
        final chosenSet = onHoldSets.first;
        sortedOrder.add(chosenSet);
        remainingSets.remove(chosenSet);
        _updateVirtualState(
          virtualState,
          chosenSet,
          allPlayers,
          currentVirtualIndex,
        );
        currentVirtualIndex++;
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
        print(
          '⚠️ No valid sets with strict constraints, relaxing pair constraint...',
        );
        validCandidates = ConstraintValidator.filterWithRelaxedPairs(
          normalPrioritySets,
          virtualState,
        );
      }

      // Last resort: take any remaining set (including on-hold if that's all that's left)
      if (validCandidates.isEmpty) {
        print(
          '⚠️ No valid sets even with relaxed constraints, taking first remaining...',
        );
        validCandidates = [remainingSets.first];
      }

      // Score all valid candidates
      final scoredSets = <MapEntry<PadelMatch, double>>[];

      for (final set in validCandidates) {
        final score = SetScorer.scoreSet(
          set,
          virtualState,
          allPlayers.length,
          currentVirtualIndex,
        );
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
      _updateVirtualState(
        virtualState,
        chosenSet,
        allPlayers,
        currentVirtualIndex,
      );
      currentVirtualIndex++;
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
      final currentSet =
          allSets.where((s) => s.status == 'current').firstOrNull;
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

    // Return both schedule and updated queue
    return SortingResult(
      sortedSchedule: finalSchedule,
      updatedSitOutQueue: virtualState.sitOutQueue,
    );
  }

  /// Update virtual state to simulate a game being played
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
