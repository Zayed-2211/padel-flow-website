import 'package:flutter_test/flutter_test.dart';
import '../lib/models/mixer_tournament_models.dart';
import '../lib/services/mixer/simple_mixer_sorter.dart';

/// Test suite specifically for 6-player format
/// Ensures most-played players sit out, least-played players play
void main() {
  group('6-Player Format Tests', () {
    final players6 = ['P1', 'P2', 'P3', 'P4', 'P5', 'P6'];

    /// Helper: Create a 6-player match
    PadelMatch createMatch6({
      required int index,
      required List<String> sitters,
      required String status,
      int priority = 0,
    }) {
      final playing = players6.where((p) => !sitters.contains(p)).toList();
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
    // TEST 1: User's Bug Scenario - After 2 Sets
    // ================================================================
    test('1. User Bug: After 2 Sets - Most Played Should Sit', () {
      // Recreate user's scenario from images
      // Set 1: P1, P2 sit
      // Set 2: P3, P4 sit (current)
      // After Set 2: P1,P2,P5,P6 have 1 play, P3,P4 have 0 plays
      // Set 3 should have: P5, P6 sitting (most played)

      final matches = [
        createMatch6(index: 0, sitters: ['P1', 'P2'], status: 'done'),
        createMatch6(index: 1, sitters: ['P3', 'P4'], status: 'done'),
        createMatch6(
          index: 2,
          sitters: ['P3', 'P4'],
          status: 'upcoming',
        ), // Wrong!
        createMatch6(index: 3, sitters: ['P4', 'P5'], status: 'upcoming'),
        createMatch6(index: 4, sitters: ['P5', 'P6'], status: 'upcoming'),
        createMatch6(index: 5, sitters: ['P1', 'P2'], status: 'upcoming'),
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players6,
      );

      // After 2 done matches:
      // Play counts: P1=1, P2=1, P3=0, P4=0, P5=1, P6=1
      // Next 2 to sit should be from {P1, P2, P5, P6} (most played)
      // NOT P3 or P4 (least played)

      final upcoming =
          result.sortedSchedule.where((m) => m.status == 'upcoming').toList();
      final firstUpcoming = upcoming[0];
      final sitters =
          firstUpcoming.sittingOut?.split(',').map((s) => s.trim()).toList() ??
          [];

      print('First upcoming sitters: $sitters');
      print('Expected: 2 from {P1, P2, P5, P6}');

      // Should NOT include P3 or P4 (they have played least)
      expect(
        sitters.contains('P3'),
        false,
        reason: 'P3 has played 0 times, should not sit',
      );
      expect(
        sitters.contains('P4'),
        false,
        reason: 'P4 has played 0 times, should not sit',
      );
    });

    // ================================================================
    // TEST 2: Basic 6-Player Fairness
    // ================================================================
    test('2. Basic Fairness - Most Played Sit', () {
      // P1, P2 have played 2 times
      // P3, P4, P5, P6 have played 1 time
      // Next to sit should be P1, P2

      final matches = [
        createMatch6(index: 0, sitters: ['P3', 'P4'], status: 'done'),
        createMatch6(index: 1, sitters: ['P5', 'P6'], status: 'done'),
        createMatch6(index: 2, sitters: ['P1', 'P2'], status: 'upcoming'),
        createMatch6(index: 3, sitters: ['P3', 'P4'], status: 'upcoming'),
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players6,
      );

      // After 2 done: P1=2, P2=2, P3=1, P4=1, P5=1, P6=1
      // Next should be P1, P2 sitting
      final upcoming =
          result.sortedSchedule.where((m) => m.status == 'upcoming').toList();
      final firstSitters =
          upcoming[0].sittingOut?.split(',').map((s) => s.trim()).toSet() ?? {};

      expect(firstSitters, {'P1', 'P2'});
    });

    // ================================================================
    // TEST 3: All Equal - Queue Order
    // ================================================================
    test('3. All Equal Play Counts - Use Queue Order', () {
      // All players have 0 plays
      // Should follow queue order

      final matches = [
        createMatch6(index: 0, sitters: ['P1', 'P2'], status: 'upcoming'),
        createMatch6(index: 1, sitters: ['P3', 'P4'], status: 'upcoming'),
        createMatch6(index: 2, sitters: ['P5', 'P6'], status: 'upcoming'),
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players6,
      );

      // Queue: [P1, P2, P3, P4, P5, P6]
      // First 2 to sit: P1, P2
      final firstSitters =
          result.sortedSchedule[0].sittingOut
              ?.split(',')
              .map((s) => s.trim())
              .toSet() ??
          {};
      expect(firstSitters, {'P1', 'P2'});
    });

    // ================================================================
    // TEST 4: Progressive Fairness
    // ================================================================
    test('4. Progressive Fairness - Rotation with Play Counts', () {
      // Simulate 3 matches done
      // Verify next match has most-played sitting

      final matches = [
        createMatch6(index: 0, sitters: ['P1', 'P2'], status: 'done'),
        createMatch6(index: 1, sitters: ['P3', 'P4'], status: 'done'),
        createMatch6(index: 2, sitters: ['P5', 'P6'], status: 'done'),
        createMatch6(index: 3, sitters: ['P1', 'P2'], status: 'upcoming'),
        createMatch6(index: 4, sitters: ['P3', 'P4'], status: 'upcoming'),
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players6,
      );

      // After 3 done: All have 2 plays
      // Should follow queue order (rotated 3 times)
      final upcoming =
          result.sortedSchedule.where((m) => m.status == 'upcoming').toList();

      // Queue after 3 rotations: [P1, P2, P3, P4, P5, P6]
      // First to sit: P1, P2
      final firstSitters =
          upcoming[0].sittingOut?.split(',').map((s) => s.trim()).toSet() ?? {};
      expect(firstSitters, {'P1', 'P2'});
    });

    // ================================================================
    // TEST 5: Uneven Play Distribution
    // ================================================================
    test('5. Uneven Distribution - Prioritize Most Played', () {
      // P1: 3 plays, P2: 3 plays, P3: 1 play, P4: 1 play, P5: 2 plays, P6: 2 plays
      // Next to sit: P1, P2 (most played)

      final matches = [
        createMatch6(index: 0, sitters: ['P3', 'P4'], status: 'done'),
        createMatch6(index: 1, sitters: ['P3', 'P4'], status: 'done'),
        createMatch6(index: 2, sitters: ['P5', 'P6'], status: 'done'),
        createMatch6(index: 3, sitters: ['P1', 'P2'], status: 'upcoming'),
        createMatch6(index: 4, sitters: ['P3', 'P4'], status: 'upcoming'),
        createMatch6(index: 5, sitters: ['P5', 'P6'], status: 'upcoming'),
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players6,
      );

      // After 3 done: P1=3, P2=3, P3=1, P4=1, P5=2, P6=2
      // Next to sit: P1, P2
      final upcoming =
          result.sortedSchedule.where((m) => m.status == 'upcoming').toList();
      final firstSitters =
          upcoming[0].sittingOut?.split(',').map((s) => s.trim()).toSet() ?? {};

      expect(firstSitters, {'P1', 'P2'});
    });

    // ================================================================
    // TEST 6: Current Match Affects Counts
    // ================================================================
    test('6. Current Match Included in Play Counts', () {
      // 1 done, 1 current
      // Current match players should be counted

      final matches = [
        createMatch6(index: 0, sitters: ['P1', 'P2'], status: 'done'),
        createMatch6(index: 1, sitters: ['P3', 'P4'], status: 'current'),
        createMatch6(index: 2, sitters: ['P5', 'P6'], status: 'upcoming'),
        createMatch6(index: 3, sitters: ['P1', 'P2'], status: 'upcoming'),
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players6,
      );

      // After 1 done + 1 current: P1=1, P2=1, P3=0, P4=0, P5=1, P6=1
      // Wait, current match has P5, P6 playing, so: P5=1, P6=1
      // Actually: P1=1, P2=1, P3=0, P4=0, P5=1, P6=1
      // Next to sit: from {P1, P2, P5, P6}

      final upcoming =
          result.sortedSchedule.where((m) => m.status == 'upcoming').toList();
      final firstSitters =
          upcoming[0].sittingOut?.split(',').map((s) => s.trim()).toList() ??
          [];

      // Should not be P3 or P4
      expect(firstSitters.contains('P3'), false);
      expect(firstSitters.contains('P4'), false);
    });
  });
}
