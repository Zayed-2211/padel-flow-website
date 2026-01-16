import 'package:flutter_test/flutter_test.dart';
import 'package:padel_manager/models/mixer_tournament_models.dart';
import 'package:padel_manager/services/dynamic_mixer_generator.dart';

void main() {
  group('DynamicMixerGenerator Tests', () {
    test('4 Players - Generates 3 unique matches per block of 3', () {
      final players = ['A', 'B', 'C', 'D'];
      final matches = DynamicMixerGenerator.generateMixerSchedule(
          players: players, existingMatches: [], blockSize: 3);

      expect(matches.length, 3);
      final uniqueSigs = matches
          .map((m) => _makeMatchSignature(m.team1, m.team2))
          .toSet();
      expect(uniqueSigs.length, 3);
    });

    test('5 Players - Generates 15 unique matches (full unique set)', () {
      // 5 players = 5 combinations of 4. Each combo * 3 pairings = 15 unique matches.
      final players = ['A', 'B', 'C', 'D', 'E'];
      final matches = DynamicMixerGenerator.generateMixerSchedule(
          players: players, existingMatches: [], blockSize: 15);

      expect(matches.length, 15);
      
      final uniqueSigs = matches
          .map((m) => _makeMatchSignature(m.team1, m.team2))
          .toSet();
      
      expect(uniqueSigs.length, 15, reason: 'All 15 matches should be unique');
    });

    test('6 Players - Generates block of 15 unique matches', () {
      // 6 players = 15 combos of 4 * 3 = 45 total unique matches.
      // Asking for block of 15 should give 15 unique ones.
      final players = ['A', 'B', 'C', 'D', 'E', 'F'];
      final matches = DynamicMixerGenerator.generateMixerSchedule(
          players: players, existingMatches: [], blockSize: 15);

      expect(matches.length, 15);
      final uniqueSigs = matches
          .map((m) => _makeMatchSignature(m.team1, m.team2))
          .toSet();
      expect(uniqueSigs.length, 15);
    });

    test('7 Players - Generates block of 14 unique matches', () {
        // 7 players = 105 total unique matches.
        final players = ['A', 'B', 'C', 'D', 'E', 'F', 'G'];
        final matches = DynamicMixerGenerator.generateMixerSchedule(
            players: players, existingMatches: [], blockSize: 14);

        expect(matches.length, 14);
        final uniqueSigs = matches
            .map((m) => _makeMatchSignature(m.team1, m.team2))
            .toSet();
        expect(uniqueSigs.length, 14);
    });

    test('Deduplication - Avoids repeats in next block', () {
      final players = ['A', 'B', 'C', 'D', 'E'];
      
      // Block 1: 5 matches
      final block1 = DynamicMixerGenerator.generateNextBlock([], players, 5);
      expect(block1.length, 5);
      final sigs1 = block1.map((m) => _makeMatchSignature(m.team1, m.team2)).toSet();

      // Block 2: 5 matches (should be different from Block 1)
      final block2 = DynamicMixerGenerator.generateNextBlock(block1, players, 5);
      expect(block2.length, 5);
      final sigs2 = block2.map((m) => _makeMatchSignature(m.team1, m.team2)).toSet();
      
      // Intersection should be empty (enough uniques exist: 15 total, we used 10)
      final intersection = sigs1.intersection(sigs2);
      expect(intersection, isEmpty, reason: 'Block 2 should utilize unused uniques');
    });

    test('Exhaustion - Reuses stalest matches when uniques run out', () {
      final players = ['A', 'B', 'C', 'D']; // Only 3 unique matches possible!
      
      // Block 1: Get all 3
      final block1 = DynamicMixerGenerator.generateNextBlock([], players, 3);
      expect(block1.length, 3);
      
      // Block 2: Request 3 more (must reuse)
      final block2 = DynamicMixerGenerator.generateNextBlock(block1, players, 3);
      expect(block2.length, 3);
      
      // Verification: Matches in block2 should be exact copies of block1 (signatures)
      // but indices should be higher
      final sigs1 = block1.map((m) => _makeMatchSignature(m.team1, m.team2)).toSet();
      final sigs2 = block2.map((m) => _makeMatchSignature(m.team1, m.team2)).toSet();
      
      expect(sigs1.length, 3);
      expect(sigs2.length, 3);
      expect(sigs1.containsAll(sigs2), isTrue); // They are the same matches repeated
    });
  });
}

String _makeMatchSignature(List<String> team1, List<String> team2) {
    final t1 = List<String>.from(team1)..sort();
    final t2 = List<String>.from(team2)..sort();
    final p1 = t1.join('-');
    final p2 = t2.join('-');
    final match = [p1, p2]..sort();
    return match.join('_vs_');
}
