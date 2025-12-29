import 'package:flutter_test/flutter_test.dart';
import '../lib/models/mixer_tournament_models.dart';
import '../lib/services/mixer/simple_mixer_sorter.dart';

/// COMPREHENSIVE TEST SUITE for SimpleMixerSorter
/// Tests all scenarios: start, random add, play now, next up, out of order, etc.
void main() {
  group('SimpleMixerSorter - All Scenarios', () {
    final players5 = ['P1', 'P2', 'P3', 'P4', 'P5'];

    /// Helper: Create a match with specific sitter
    PadelMatch createMatch({
      required int index,
      required String sitter,
      required String status,
      int priority = 0,
    }) {
      final playing = players5.where((p) => p != sitter).toList();
      return PadelMatch(
        team1: [playing[0], playing[1]],
        team2: [playing[2], playing[3]],
        sittingOut: sitter,
        status: status,
        originalIndex: index,
        queuePriority: priority,
      );
    }

    // ================================================================
    // TEST 1: Tournament Start - Fresh Start
    // ================================================================
    test('1. Tournament Start - Perfect Queue Order', () {
      final matches = [
        createMatch(index: 0, sitter: 'P1', status: 'upcoming'),
        createMatch(index: 1, sitter: 'P2', status: 'upcoming'),
        createMatch(index: 2, sitter: 'P3', status: 'upcoming'),
        createMatch(index: 3, sitter: 'P4', status: 'upcoming'),
        createMatch(index: 4, sitter: 'P5', status: 'upcoming'),
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players5,
      );

      // Should be in queue order: P1, P2, P3, P4, P5
      expect(result.sortedSchedule[0].sittingOut, 'P1');
      expect(result.sortedSchedule[1].sittingOut, 'P2');
      expect(result.sortedSchedule[2].sittingOut, 'P3');
      expect(result.sortedSchedule[3].sittingOut, 'P4');
      expect(result.sortedSchedule[4].sittingOut, 'P5');

      // Queue should be initial order
      expect(result.updatedSitOutQueue, ['P1', 'P2', 'P3', 'P4', 'P5']);
    });

    // ================================================================
    // TEST 2: After Some Matches Done - Queue Rotates
    // ================================================================
    test('2. After Matches Done - Queue Rotates Correctly', () {
      final matches = [
        createMatch(index: 0, sitter: 'P1', status: 'done'),
        createMatch(index: 1, sitter: 'P2', status: 'done'),
        createMatch(index: 2, sitter: 'P3', status: 'upcoming'),
        createMatch(index: 3, sitter: 'P4', status: 'upcoming'),
        createMatch(index: 4, sitter: 'P5', status: 'upcoming'),
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players5,
      );

      // Queue after P1, P2 done: [P3, P4, P5, P1, P2]
      expect(result.updatedSitOutQueue, ['P3', 'P4', 'P5', 'P1', 'P2']);

      // Next should be P3
      expect(result.sortedSchedule[2].sittingOut, 'P3');
    });

    // ================================================================
    // TEST 3: Play Now - Current Match First
    // ================================================================
    test('3. Play Now - Current Match Stays First', () {
      final matches = [
        createMatch(index: 0, sitter: 'P1', status: 'done'),
        createMatch(index: 1, sitter: 'P2', status: 'upcoming'),
        createMatch(index: 2, sitter: 'P3', status: 'current'), // Playing now!
        createMatch(index: 3, sitter: 'P4', status: 'upcoming'),
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players5,
      );

      // Order: done, current, upcoming...
      expect(result.sortedSchedule[0].status, 'done');
      expect(result.sortedSchedule[1].status, 'current');
      expect(result.sortedSchedule[1].sittingOut, 'P3');
    });

    // ================================================================
    // TEST 4: Next Up - Priority Override
    // ================================================================
    test('4. Next Up - Priority Overrides Queue', () {
      final matches = [
        createMatch(index: 0, sitter: 'P1', status: 'upcoming', priority: 0),
        createMatch(index: 1, sitter: 'P2', status: 'upcoming', priority: 0),
        createMatch(
          index: 2,
          sitter: 'P5',
          status: 'upcoming',
          priority: 1000,
        ), // Next Up!
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players5,
      );

      // P5 should be first due to priority
      expect(result.sortedSchedule[0].sittingOut, 'P5');
    });

    // ================================================================
    // TEST 5: Random Set Added - Fits Into Queue
    // ================================================================
    test('5. Random Set Added - Sorts Into Correct Position', () {
      final matches = [
        createMatch(index: 0, sitter: 'P1', status: 'done'),
        createMatch(index: 1, sitter: 'P2', status: 'done'),
        createMatch(index: 2, sitter: 'P3', status: 'upcoming'),
        createMatch(index: 3, sitter: 'P4', status: 'upcoming'),
        // New match added with P5 sitting (should go after P4)
        createMatch(index: 100, sitter: 'P5', status: 'upcoming'),
        // Another P1 match (should go after P5)
        createMatch(index: 101, sitter: 'P1', status: 'upcoming'),
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players5,
      );

      // Queue after P1, P2 done: [P3, P4, P5, P1, P2]
      // So order should be: P3, P4, P5, P1
      final upcoming =
          result.sortedSchedule.where((m) => m.status == 'upcoming').toList();
      expect(upcoming[0].sittingOut, 'P3');
      expect(upcoming[1].sittingOut, 'P4');
      expect(upcoming[2].sittingOut, 'P5');
      expect(upcoming[3].sittingOut, 'P1');
    });

    // ================================================================
    // TEST 6: Out of Order Completion
    // ================================================================
    test('6. Out of Order Completion - Queue Still Correct', () {
      // P1 and P3 done (skipped P2)
      final matches = [
        createMatch(index: 0, sitter: 'P1', status: 'done'),
        createMatch(index: 2, sitter: 'P3', status: 'done'),
        createMatch(index: 1, sitter: 'P2', status: 'upcoming'),
        createMatch(index: 3, sitter: 'P4', status: 'upcoming'),
        createMatch(index: 4, sitter: 'P5', status: 'upcoming'),
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players5,
      );

      // Queue after P1, P3 done (by originalIndex order): [P2, P4, P5, P1, P3]
      expect(result.updatedSitOutQueue, ['P2', 'P4', 'P5', 'P1', 'P3']);

      // Next should be P2
      final upcoming =
          result.sortedSchedule.where((m) => m.status == 'upcoming').toList();
      expect(upcoming[0].sittingOut, 'P2');
    });

    // ================================================================
    // TEST 7: Full Rotation - Back to Start
    // ================================================================
    test('7. Full Rotation - Queue Returns to Start', () {
      final matches = [
        createMatch(index: 0, sitter: 'P1', status: 'done'),
        createMatch(index: 1, sitter: 'P2', status: 'done'),
        createMatch(index: 2, sitter: 'P3', status: 'done'),
        createMatch(index: 3, sitter: 'P4', status: 'done'),
        createMatch(index: 4, sitter: 'P5', status: 'done'),
        // Second rotation
        createMatch(index: 5, sitter: 'P1', status: 'upcoming'),
        createMatch(index: 6, sitter: 'P2', status: 'upcoming'),
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players5,
      );

      // After full rotation, queue is back to [P1, P2, P3, P4, P5]
      expect(result.updatedSitOutQueue, ['P1', 'P2', 'P3', 'P4', 'P5']);

      // Next should be P1 again
      final upcoming =
          result.sortedSchedule.where((m) => m.status == 'upcoming').toList();
      expect(upcoming[0].sittingOut, 'P1');
      expect(upcoming[1].sittingOut, 'P2');
    });

    // ================================================================
    // TEST 8: Mixed Statuses - Correct Order
    // ================================================================
    test('8. Mixed Statuses - Done, Current, Upcoming Order', () {
      final matches = [
        createMatch(index: 0, sitter: 'P1', status: 'done'),
        createMatch(index: 1, sitter: 'P2', status: 'done'),
        createMatch(index: 2, sitter: 'P3', status: 'current'),
        createMatch(index: 3, sitter: 'P4', status: 'upcoming'),
        createMatch(index: 4, sitter: 'P5', status: 'upcoming'),
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players5,
      );

      expect(result.sortedSchedule[0].status, 'done');
      expect(result.sortedSchedule[1].status, 'done');
      expect(result.sortedSchedule[2].status, 'current');
      expect(result.sortedSchedule[3].status, 'upcoming');
      expect(result.sortedSchedule[4].status, 'upcoming');
    });

    // ================================================================
    // TEST 9: Empty Upcoming - All Done
    // ================================================================
    test('9. All Matches Done - No Crash', () {
      final matches = [
        createMatch(index: 0, sitter: 'P1', status: 'done'),
        createMatch(index: 1, sitter: 'P2', status: 'done'),
        createMatch(index: 2, sitter: 'P3', status: 'done'),
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players5,
      );

      expect(result.sortedSchedule.length, 3);
      expect(result.sortedSchedule.every((m) => m.status == 'done'), true);
    });

    // ================================================================
    // TEST 10: Long Tournament - 15 Matches
    // ================================================================
    test('10. Long Tournament - 15 Matches (3 Rotations)', () {
      final matches = <PadelMatch>[];

      // 10 done, 5 upcoming
      for (int i = 0; i < 10; i++) {
        matches.add(
          createMatch(index: i, sitter: players5[i % 5], status: 'done'),
        );
      }
      for (int i = 10; i < 15; i++) {
        matches.add(
          createMatch(index: i, sitter: players5[i % 5], status: 'upcoming'),
        );
      }

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players5,
      );

      // After 10 matches (2 full rotations), queue is [P1, P2, P3, P4, P5]
      expect(result.updatedSitOutQueue, ['P1', 'P2', 'P3', 'P4', 'P5']);

      // Next 5 should be P1, P2, P3, P4, P5
      final upcoming =
          result.sortedSchedule.where((m) => m.status == 'upcoming').toList();
      expect(upcoming[0].sittingOut, 'P1');
      expect(upcoming[1].sittingOut, 'P2');
      expect(upcoming[2].sittingOut, 'P3');
      expect(upcoming[3].sittingOut, 'P4');
      expect(upcoming[4].sittingOut, 'P5');
    });

    // ================================================================
    // TEST 11: Persisted Queue - Custom Initial Order
    // ================================================================
    test('11. Persisted Queue - Respects Custom Order', () {
      final matches = [
        createMatch(index: 0, sitter: 'P1', status: 'upcoming'),
        createMatch(index: 1, sitter: 'P2', status: 'upcoming'),
        createMatch(index: 2, sitter: 'P3', status: 'upcoming'),
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players5,
        persistedSitOutQueue: ['P3', 'P1', 'P2', 'P4', 'P5'], // Custom order
      );

      // Should follow custom queue: P3 first
      expect(result.sortedSchedule[0].sittingOut, 'P3');
      expect(result.sortedSchedule[1].sittingOut, 'P1');
      expect(result.sortedSchedule[2].sittingOut, 'P2');
    });

    // ================================================================
    // TEST 12: Play Now in Middle - Doesn't Break Queue
    // ================================================================
    test('12. Play Now in Middle - Queue Continues After', () {
      final matches = [
        createMatch(index: 0, sitter: 'P1', status: 'done'),
        createMatch(index: 1, sitter: 'P2', status: 'done'),
        // User clicked "Play Now" on P5's match
        createMatch(index: 4, sitter: 'P5', status: 'current'),
        createMatch(index: 2, sitter: 'P3', status: 'upcoming'),
        createMatch(index: 3, sitter: 'P4', status: 'upcoming'),
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players5,
      );

      // Queue after P1, P2 done + P5 current: [P3, P4, P1, P2, P5]
      expect(result.updatedSitOutQueue, ['P3', 'P4', 'P1', 'P2', 'P5']);

      // Current is P5
      expect(result.sortedSchedule[2].status, 'current');
      expect(result.sortedSchedule[2].sittingOut, 'P5');

      // Next upcoming should be P3 (front of queue)
      final upcoming =
          result.sortedSchedule.where((m) => m.status == 'upcoming').toList();
      expect(upcoming[0].sittingOut, 'P3');
      expect(upcoming[1].sittingOut, 'P4');
    });

    // ================================================================
    // TEST 13: Multiple Next Up - Higher Priority Wins
    // ================================================================
    test('13. Multiple Priorities - Higher Priority First', () {
      final matches = [
        createMatch(index: 0, sitter: 'P1', status: 'upcoming', priority: 100),
        createMatch(index: 1, sitter: 'P2', status: 'upcoming', priority: 500),
        createMatch(index: 2, sitter: 'P3', status: 'upcoming', priority: 200),
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players5,
      );

      // Order by priority: P2 (500), P3 (200), P1 (100)
      expect(result.sortedSchedule[0].sittingOut, 'P2');
      expect(result.sortedSchedule[1].sittingOut, 'P3');
      expect(result.sortedSchedule[2].sittingOut, 'P1');
    });

    // ================================================================
    // TEST 14: Same Priority - Queue Order Wins
    // ================================================================
    test('14. Same Priority - Falls Back to Queue Order', () {
      final matches = [
        createMatch(index: 0, sitter: 'P3', status: 'upcoming', priority: 100),
        createMatch(index: 1, sitter: 'P1', status: 'upcoming', priority: 100),
        createMatch(index: 2, sitter: 'P2', status: 'upcoming', priority: 100),
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players5,
      );

      // Same priority, so queue order: P1, P2, P3
      expect(result.sortedSchedule[0].sittingOut, 'P1');
      expect(result.sortedSchedule[1].sittingOut, 'P2');
      expect(result.sortedSchedule[2].sittingOut, 'P3');
    });

    // ================================================================
    // TEST 15: Duplicate Sitters - Rotation Still Works
    // ================================================================
    test('15. Duplicate Sitters - Rotation Still Works', () {
      final matches = [
        createMatch(index: 0, sitter: 'P1', status: 'upcoming'),
        createMatch(index: 1, sitter: 'P1', status: 'upcoming'), // Same sitter
        createMatch(index: 2, sitter: 'P2', status: 'upcoming'),
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players5,
      );

      // First: P1 (queue position 0)
      // After P1 sits, queue rotates: P1 goes to back
      // Second: P2 (now at front of queue)
      // Third: P1 again (back at front after P2 sits)
      expect(result.sortedSchedule[0].sittingOut, 'P1');
      expect(result.sortedSchedule[1].sittingOut, 'P2');
      expect(result.sortedSchedule[2].sittingOut, 'P1'); // Second P1 match
    });

    // ================================================================
    // TEST 16: No Matches - Empty Schedule
    // ================================================================
    test('16. No Matches - Returns Empty', () {
      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(allSets: [], allPlayers: players5);

      expect(result.sortedSchedule.isEmpty, true);
      expect(result.updatedSitOutQueue, players5);
    });

    // ================================================================
    // TEST 17: Single Match - Works
    // ================================================================
    test('17. Single Match - Works Correctly', () {
      final matches = [createMatch(index: 0, sitter: 'P3', status: 'upcoming')];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players5,
      );

      expect(result.sortedSchedule.length, 1);
      expect(result.sortedSchedule[0].sittingOut, 'P3');
    });

    // ================================================================
    // TEST 18: Corrupted Queue - Resets to Default
    // ================================================================
    test('18. Corrupted Queue - Resets to Default', () {
      final matches = [
        createMatch(index: 0, sitter: 'P1', status: 'upcoming'),
        createMatch(index: 1, sitter: 'P2', status: 'upcoming'),
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players5,
        persistedSitOutQueue: ['P1', 'P2'], // Missing players!
      );

      // Should reset to default order
      expect(result.updatedSitOutQueue, players5);
    });

    // ================================================================
    // TEST 19: Very Long Tournament - 30 Matches
    // ================================================================
    test('19. Very Long Tournament - 30 Matches', () {
      final matches = <PadelMatch>[];

      // 25 done, 5 upcoming
      for (int i = 0; i < 25; i++) {
        matches.add(
          createMatch(index: i, sitter: players5[i % 5], status: 'done'),
        );
      }
      for (int i = 25; i < 30; i++) {
        matches.add(
          createMatch(index: i, sitter: players5[i % 5], status: 'upcoming'),
        );
      }

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players5,
      );

      // After 25 matches (5 full rotations), queue is [P1, P2, P3, P4, P5]
      expect(result.updatedSitOutQueue, ['P1', 'P2', 'P3', 'P4', 'P5']);
    });

    // ================================================================
    // TEST 20: Stress Test - Random Order Input
    // ================================================================
    test('20. Stress Test - Random Order Input Still Sorts Correctly', () {
      // Matches in random order
      final matches = [
        createMatch(index: 4, sitter: 'P5', status: 'upcoming'),
        createMatch(index: 1, sitter: 'P2', status: 'done'),
        createMatch(index: 3, sitter: 'P4', status: 'upcoming'),
        createMatch(index: 0, sitter: 'P1', status: 'done'),
        createMatch(index: 2, sitter: 'P3', status: 'upcoming'),
      ];

      final sorter = SimpleMixerSorter();
      final result = sorter.sortSchedule(
        allSets: matches,
        allPlayers: players5,
      );

      // Done matches first (sorted by originalIndex)
      expect(result.sortedSchedule[0].originalIndex, 0);
      expect(result.sortedSchedule[1].originalIndex, 1);

      // Queue after P1, P2 done: [P3, P4, P5, P1, P2]
      expect(result.updatedSitOutQueue, ['P3', 'P4', 'P5', 'P1', 'P2']);

      // Upcoming sorted by queue: P3, P4, P5
      final upcoming =
          result.sortedSchedule.where((m) => m.status == 'upcoming').toList();
      expect(upcoming[0].sittingOut, 'P3');
      expect(upcoming[1].sittingOut, 'P4');
      expect(upcoming[2].sittingOut, 'P5');
    });
  });
}
