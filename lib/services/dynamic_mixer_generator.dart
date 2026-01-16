import '../models/mixer_tournament_models.dart';
import 'mixer_sorting_engine.dart';
import 'balanced_batch_generator.dart';
import 'dart:math';

/// Dynamic Mixer Match Generator
/// Generates balanced batches of matches for mixer tournaments
class DynamicMixerGenerator {
  /// Generates a full schedule for the requested block size
  static List<PadelMatch> generateMixerSchedule({
    required List<String> players,
    required List<PadelMatch> existingMatches,
    required int blockSize,
  }) {
    if (players.length < 4) return [];

    final newMatches = generateNextBlock(existingMatches, players, blockSize);
    final allMatches = [...existingMatches, ...newMatches];

    final sortingResult = MixerSortingEngine.sortSchedule(
      allSets: allMatches,
      allPlayers: players,
    );

    return sortingResult.sortedSchedule;
  }

  /// Generates the next block of matches using balanced batch generation
  static List<PadelMatch> generateNextBlock(
    List<PadelMatch> existingMatches,
    List<String> players,
    int blockSize,
  ) {
    final allPossibleMatches = generateAllUniqueMatches(players);
    final usedSignatures = <String>{};
    final matchLastPlayedIndex = <String, int>{};

    int maxIndex = -1;

    for (var match in existingMatches) {
      final sig = _makeMatchSignature(match.team1, match.team2);
      usedSignatures.add(sig);

      if (match.originalIndex > maxIndex) {
        maxIndex = match.originalIndex;
      }

      if (!matchLastPlayedIndex.containsKey(sig) ||
          match.originalIndex > matchLastPlayedIndex[sig]!) {
        matchLastPlayedIndex[sig] = match.originalIndex;
      }
    }

    final unusedMatches =
        allPossibleMatches
            .where(
              (m) =>
                  !usedSignatures.contains(
                    _makeMatchSignature(m.team1, m.team2),
                  ),
            )
            .toList();

    List<PadelMatch> selectedMatches;

    if (unusedMatches.length >= blockSize) {
      selectedMatches = BalancedBatchGenerator.generateBalancedBatch(
        availableMatches: unusedMatches,
        players: players,
        batchSize: blockSize,
      );
    } else if (unusedMatches.isNotEmpty) {
      final usedMatches =
          allPossibleMatches
              .where(
                (m) => usedSignatures.contains(
                  _makeMatchSignature(m.team1, m.team2),
                ),
              )
              .toList();

      usedMatches.sort((a, b) {
        final sigA = _makeMatchSignature(a.team1, a.team2);
        final sigB = _makeMatchSignature(b.team1, b.team2);
        final lastIdxA = matchLastPlayedIndex[sigA] ?? -1;
        final lastIdxB = matchLastPlayedIndex[sigB] ?? -1;
        return lastIdxA.compareTo(lastIdxB);
      });

      final remaining = blockSize - unusedMatches.length;
      final stalestMatches = usedMatches.take(remaining).toList();

      selectedMatches = BalancedBatchGenerator.generateBalancedBatch(
        availableMatches: [...unusedMatches, ...stalestMatches],
        players: players,
        batchSize: blockSize,
      );
    } else {
      final usedMatches = List<PadelMatch>.from(allPossibleMatches);

      usedMatches.sort((a, b) {
        final sigA = _makeMatchSignature(a.team1, a.team2);
        final sigB = _makeMatchSignature(b.team1, b.team2);
        final lastIdxA = matchLastPlayedIndex[sigA] ?? -1;
        final lastIdxB = matchLastPlayedIndex[sigB] ?? -1;
        return lastIdxA.compareTo(lastIdxB);
      });

      final candidateCount = min(blockSize * 3, usedMatches.length);
      final candidates = usedMatches.sublist(0, candidateCount);

      selectedMatches = BalancedBatchGenerator.generateBalancedBatch(
        availableMatches: candidates,
        players: players,
        batchSize: blockSize,
      );
    }

    final newMatches = <PadelMatch>[];
    var nextIndex = maxIndex + 1;

    for (final match in selectedMatches) {
      final newMatch = PadelMatch(
        team1: List.from(match.team1),
        team2: List.from(match.team2),
        sittingOut: match.sittingOut,
        originalIndex: nextIndex,
        status: 'upcoming',
      );
      newMatches.add(newMatch);
      nextIndex++;
    }

    return newMatches;
  }

  /// Generates all possible unique matches for N players
  static List<PadelMatch> generateAllUniqueMatches(List<String> players) {
    final allMatches = <PadelMatch>[];
    if (players.length < 4) return [];

    final combinationsOf4 = _combinations(players, 4);

    for (final fourPlayers in combinationsOf4) {
      final sitters = players.where((p) => !fourPlayers.contains(p)).toList();
      final sittingString = sitters.join(', ');
      final pairings = _getPairings(fourPlayers);

      for (final pairing in pairings) {
        allMatches.add(
          PadelMatch(
            team1: pairing[0],
            team2: pairing[1],
            sittingOut: sittingString,
            originalIndex: 0,
            status: 'upcoming',
          ),
        );
      }
    }

    return allMatches;
  }

  /// Generates all k-size combinations from list
  static List<List<T>> _combinations<T>(List<T> items, int k) {
    if (k == 0) return [[]];
    if (items.isEmpty) return [];

    final first = items.first;
    final rest = items.sublist(1);

    final withFirst =
        _combinations(rest, k - 1).map((c) => [first, ...c]).toList();
    final withoutFirst = _combinations(rest, k);

    return [...withFirst, ...withoutFirst];
  }

  /// Generates 3 unique pairings for exactly 4 players
  static List<List<List<String>>> _getPairings(List<String> fourPlayers) {
    if (fourPlayers.length != 4) return [];

    final p0 = fourPlayers[0];
    final otherThree = fourPlayers.sublist(1);

    final pairings = <List<List<String>>>[];

    for (int i = 0; i < 3; i++) {
      final partner = otherThree[i];
      final remaining = List<String>.from(otherThree)..removeAt(i);

      final team1 = [p0, partner];
      final team2 = remaining;

      pairings.add([team1, team2]);
    }

    return pairings;
  }

  /// Creates a unique signature for a match
  static String _makeMatchSignature(List<String> team1, List<String> team2) {
    final t1 = List<String>.from(team1)..sort();
    final t2 = List<String>.from(team2)..sort();
    final p1 = t1.join('-');
    final p2 = t2.join('-');
    final match = [p1, p2]..sort();
    return match.join('_vs_');
  }
}
