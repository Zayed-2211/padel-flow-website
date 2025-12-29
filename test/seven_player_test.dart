import 'package:flutter_test/flutter_test.dart';
import '../lib/models/mixer_tournament_models.dart';
import '../lib/services/mixer/simple_mixer_sorter.dart';

/// Test suite specifically for 7-player format
/// Ensures most-played players sit out, proper rotation
void main() {
  group('7-Player Format Tests', () {
    final players7 = ['P1', 'P2', 'P3', 'P4', 'P5', 'P6', 'P7'];

    /// Helper: Create a 7-player match
    PadelMatch createMatch7({
      required int index,
      required List<String> sitters,
      required String status,
      int priority = 0,
    }) {
      final playing = players7.where((p) => !sitters.contains(p)).toList();
      return PadelMatch(
        team1: [playing[0], playing[1]],
        team2: [playing[2], playing[3]],
        sittingOut: sitters.join(', '),
        status: status,
        originalIndex: index,
        queuePriority: priority,
      );
    }

    // ================================================================
    // TEST 1: Tournament Start - Perfect Rotation
    // ================================================================
    test('1. Tournament Start - Each Player Sits Once in First 3 Sets', () {
      // 7-player: 3 sit, 4 play per match
      // First 3 matches should have each player sit exactly once
      // (3 matches × 3 sitters = 9 sit-outs, but only 7 players, so 2 players sit twice)
      // Actually: 3 matches × 3 sitters = 9 sit-outs / 7 players = ~1.3 per player

      final matches = [
        createMatch7(index: 0, sitters: ['P1', 'P2', 'P3'], status: 'upcoming'),
        createMatch7(index: 1, sitters: ['P4', 'P5', 'P6'], status: 'upcoming'),
        createMatch7(index: 2, sitters: ['P7', 'P1', 'P2'], status: 'upcoming'),
        createMatch7(index: 3, sitters: ['P3', 'P4', 'P5'], status: 'upcoming'),
        createMatch7(index: 4, sitters: ['P6', 'P7', 'P1'], status: 'upcoming'),
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players7,
      );

      print('\n=== FIRST 3 SETS (7-PLAYER) ===');
      final sitCounts = <String, int>{};
      for (final player in players7) {
        sitCounts[player] = 0;
      }

      for (int i = 0; i < 3; i++) {
        final match = result.sortedSchedule[i];
        print('Set ${i + 1}: Sitting out: ${match.sittingOut}');

        final sitters =
            match.sittingOut?.split(',').map((s) => s.trim()).toList() ?? [];
        for (final sitter in sitters) {
          sitCounts[sitter] = (sitCounts[sitter] ?? 0) + 1;
        }
      }

      print('\n=== SIT-OUT COUNTS ===');
      for (final player in players7) {
        print('$player: sat out ${sitCounts[player]} times');
      }

      // Each player should sit at least once, max twice
      for (final player in players7) {
        expect(
          sitCounts[player]! >= 1,
          true,
          reason: '$player should sit at least once',
        );
        expect(
          sitCounts[player]! <= 2,
          true,
          reason: '$player should sit at most twice',
        );
      }
    });

    // ================================================================
    // TEST 2: After 2 Sets - Most Played Should Sit
    // ================================================================
    test('2. After 2 Sets - Most Played Should Sit', () {
      final matches = [
        createMatch7(index: 0, sitters: ['P1', 'P2', 'P3'], status: 'done'),
        createMatch7(index: 1, sitters: ['P4', 'P5', 'P6'], status: 'done'),
        createMatch7(index: 2, sitters: ['P1', 'P2', 'P3'], status: 'upcoming'),
        createMatch7(index: 3, sitters: ['P7', 'P1', 'P2'], status: 'upcoming'),
        createMatch7(index: 4, sitters: ['P4', 'P5', 'P6'], status: 'upcoming'),
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players7,
      );

      // After 2 done:
      // Set 1: P1,P2,P3 sit → P4,P5,P6,P7 play (P4=1, P5=1, P6=1, P7=1)
      // Set 2: P4,P5,P6 sit → P1,P2,P3,P7 play (P1=1, P2=1, P3=1, P7=2)
      // Result: P7 has played 2 times, everyone else 1 time
      // Next 3 to sit: should include P7 (most played) + 2 from queue order among those with 1 play

      final upcoming =
          result.sortedSchedule.where((m) => m.status == 'upcoming').toList();
      final firstSitters =
          upcoming[0].sittingOut?.split(',').map((s) => s.trim()).toList() ??
          [];

      print('First upcoming sitters: $firstSitters');
      print('Expected: P7 (most played) + 2 others from queue');

      // P7 MUST be sitting (has played most)
      expect(
        firstSitters.contains('P7'),
        true,
        reason: 'P7 has played 2 times, must sit',
      );
    });

    // ================================================================
    // TEST 3: All Equal - Queue Order
    // ================================================================
    test('3. All Equal Play Counts - Use Queue Order', () {
      final matches = [
        createMatch7(index: 0, sitters: ['P1', 'P2', 'P3'], status: 'upcoming'),
        createMatch7(index: 1, sitters: ['P4', 'P5', 'P6'], status: 'upcoming'),
        createMatch7(index: 2, sitters: ['P7', 'P1', 'P2'], status: 'upcoming'),
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players7,
      );

      // Queue: [P1, P2, P3, P4, P5, P6, P7]
      // First 3 to sit: P1, P2, P3
      final firstSitters =
          result.sortedSchedule[0].sittingOut
              ?.split(',')
              .map((s) => s.trim())
              .toSet() ??
          {};
      expect(firstSitters, {'P1', 'P2', 'P3'});
    });

    // ================================================================
    // TEST 4: Queue Rotation Works
    // ================================================================
    test('4. Queue Rotation - All 3 Sitters Rotate', () {
      final matches = [
        createMatch7(index: 0, sitters: ['P1', 'P2', 'P3'], status: 'done'),
        createMatch7(index: 1, sitters: ['P4', 'P5', 'P6'], status: 'upcoming'),
        createMatch7(index: 2, sitters: ['P7', 'P1', 'P2'], status: 'upcoming'),
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players7,
      );

      // After P1,P2,P3 sat, queue should be: [P4,P5,P6,P7,P1,P2,P3]
      // Next 3 to sit: P4, P5, P6
      final upcoming =
          result.sortedSchedule.where((m) => m.status == 'upcoming').toList();
      final firstSitters =
          upcoming[0].sittingOut?.split(',').map((s) => s.trim()).toSet() ?? {};
      expect(firstSitters, {'P4', 'P5', 'P6'});
    });
  });
}
