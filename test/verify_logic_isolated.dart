import 'package:flutter_test/flutter_test.dart';
import 'dart:math';

// --- MOCKED MODELS ---
class PadelMatch {
  List<String> team1;
  List<String> team2;
  String? sittingOut;
  String status;
  int originalIndex;

  PadelMatch({
    required this.team1,
    required this.team2,
    this.sittingOut,
    this.status = 'upcoming',
    this.originalIndex = 0,
  });
}

// --- GENERATOR LOGIC (COPIED) ---
class DynamicMixerGenerator {
  static List<PadelMatch> generateNextBlock(
    List<PadelMatch> existingMatches, 
    List<String> players, 
    int blockSize
  ) {
    final allPossibleMatches = generateAllUniqueMatches(players);
    final usedSignatures = <String>{};
    final matchLastPlayedIndex = <String, int>{};
    int maxIndex = -1;

    for (var match in existingMatches) {
      final sig = _makeMatchSignature(match.team1, match.team2);
      usedSignatures.add(sig);
      if (match.originalIndex > maxIndex) maxIndex = match.originalIndex;
      if (!matchLastPlayedIndex.containsKey(sig) || match.originalIndex > matchLastPlayedIndex[sig]!) {
        matchLastPlayedIndex[sig] = match.originalIndex;
      }
    }

    final newMatches = <PadelMatch>[];
    var nextIndex = maxIndex + 1;

    for (var i = 0; i < blockSize; i++) {
        PadelMatch? selectedMatch;
        final unusedMatches = allPossibleMatches.where(
            (m) => !usedSignatures.contains(_makeMatchSignature(m.team1, m.team2))
        ).toList();

        if (unusedMatches.isNotEmpty) {
            selectedMatch = unusedMatches[Random().nextInt(unusedMatches.length)];
        } else {
            allPossibleMatches.sort((a, b) {
                final sigA = _makeMatchSignature(a.team1, a.team2);
                final sigB = _makeMatchSignature(b.team1, b.team2);
                final lastIdxA = matchLastPlayedIndex[sigA] ?? -1;
                final lastIdxB = matchLastPlayedIndex[sigB] ?? -1;
                return lastIdxA.compareTo(lastIdxB);
            });
            int candidateCount = min(3, allPossibleMatches.length);
            final candidates = allPossibleMatches.sublist(0, candidateCount);
            selectedMatch = candidates[Random().nextInt(candidates.length)];
        }

        if (selectedMatch != null) {
            final matchSig = _makeMatchSignature(selectedMatch.team1, selectedMatch.team2);
            final newMatch = PadelMatch(
                team1: List.from(selectedMatch.team1),
                team2: List.from(selectedMatch.team2),
                sittingOut: selectedMatch.sittingOut,
                originalIndex: nextIndex,
            );
            newMatches.add(newMatch);
            usedSignatures.add(matchSig);
            matchLastPlayedIndex[matchSig] = nextIndex;
            nextIndex++;
        }
    }
    return newMatches;
  }

  static List<PadelMatch> generateAllUniqueMatches(List<String> players) {
    final allMatches = <PadelMatch>[];
    if (players.length < 4) return [];
    final combinationsOf4 = _combinations(players, 4);

    for (final fourPlayers in combinationsOf4) {
      final sitters = players.where((p) => !fourPlayers.contains(p)).toList();
      final sittingString = sitters.join(', ');
      final pairings = _getPairings(fourPlayers);

      for (final pairing in pairings) {
        allMatches.add(PadelMatch(
          team1: pairing[0],
          team2: pairing[1],
          sittingOut: sittingString,
        ));
      }
    }
    return allMatches;
  }

  static List<List<T>> _combinations<T>(List<T> items, int k) {
    if (k == 0) return [[]];
    if (items.isEmpty) return [];
    final first = items.first;
    final rest = items.sublist(1);
    final withFirst = _combinations(rest, k - 1).map((c) => [first, ...c]).toList();
    final withoutFirst = _combinations(rest, k);
    return [...withFirst, ...withoutFirst];
  }

  static List<List<List<String>>> _getPairings(List<String> fourPlayers) {
    if (fourPlayers.length != 4) return [];
    final p0 = fourPlayers[0];
    final otherThree = fourPlayers.sublist(1);
    final pairings = <List<List<String>>>[];
    for (int i = 0; i < 3; i++) {
        final partner = otherThree[i];
        final remaining = List<String>.from(otherThree)..removeAt(i);
        pairings.add([[p0, partner], remaining]);
    }
    return pairings;
  }

  static String _makeMatchSignature(List<String> team1, List<String> team2) {
    final t1 = List<String>.from(team1)..sort();
    final t2 = List<String>.from(team2)..sort();
    final p1 = t1.join('-');
    final p2 = t2.join('-');
    final match = [p1, p2]..sort();
    return match.join('_vs_');
  }
}

// --- TESTS ---
void main() {
  group('Logic Verification', () {
    test('4 Players - 3 matches', () {
      final matches = DynamicMixerGenerator.generateAllUniqueMatches(['A', 'B', 'C', 'D']);
      expect(matches.length, 3);
    });

    test('5 Players - 15 matches', () {
      final matches = DynamicMixerGenerator.generateAllUniqueMatches(['A', 'B', 'C', 'D', 'E']);
      expect(matches.length, 15);
    });

    test('6 Players - 45 matches', () {
      final matches = DynamicMixerGenerator.generateAllUniqueMatches(['A', 'B', 'C', 'D', 'E', 'F']);
      expect(matches.length, 45); // 15 combos * 3
    });

    test('7 Players - 105 matches', () {
      final matches = DynamicMixerGenerator.generateAllUniqueMatches(['A', 'B', 'C', 'D', 'E', 'F', 'G']);
      expect(matches.length, 105); // 35 * 3
    });

    test('Block Generation - Deduplication', () {
      final players = ['A', 'B', 'C', 'D', 'E'];
      final block1 = DynamicMixerGenerator.generateNextBlock([], players, 5);
      expect(block1.length, 5);
      
      final block2 = DynamicMixerGenerator.generateNextBlock(block1, players, 5);
      expect(block2.length, 5);
      
      final sigs1 = block1.map((m) => DynamicMixerGenerator._makeMatchSignature(m.team1, m.team2)).toSet();
      final sigs2 = block2.map((m) => DynamicMixerGenerator._makeMatchSignature(m.team1, m.team2)).toSet();
      
      expect(sigs1.intersection(sigs2), isEmpty);
    });
  });
}
