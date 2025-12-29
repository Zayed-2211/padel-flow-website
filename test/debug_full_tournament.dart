import 'package:flutter_test/flutter_test.dart';
import '../lib/models/mixer_tournament_models.dart';
import '../lib/services/mixer/simple_mixer_sorter.dart';

/// Debug test for full tournament progression
void main() {
  test('Debug: Full Tournament - Check Rotation After Each Set', () {
    final players7 = [
      'Player 1',
      'Player 2',
      'Player 3',
      'Player 4',
      'Player 5',
      'Player 6',
      'Player 7',
    ];

    // Start with all upcoming matches
    final allMatches = [
      PadelMatch(
        team1: ['Player 1', 'Player 2'],
        team2: ['Player 5', 'Player 6'],
        sittingOut: 'Player 3, Player 4, Player 7',
        status: 'upcoming',
        originalIndex: 0,
      ),
      PadelMatch(
        team1: ['Player 2', 'Player 3'],
        team2: ['Player 4', 'Player 7'],
        sittingOut: 'Player 1, Player 5, Player 6',
        status: 'upcoming',
        originalIndex: 1,
      ),
      PadelMatch(
        team1: ['Player 1', 'Player 3'],
        team2: ['Player 5', 'Player 6'],
        sittingOut: 'Player 2, Player 4, Player 7',
        status: 'upcoming',
        originalIndex: 2,
      ),
      PadelMatch(
        team1: ['Player 1', 'Player 2'],
        team2: ['Player 4', 'Player 7'],
        sittingOut: 'Player 3, Player 5, Player 6',
        status: 'upcoming',
        originalIndex: 3,
      ),
      PadelMatch(
        team1: ['Player 2', 'Player 3'],
        team2: ['Player 5', 'Player 6'],
        sittingOut: 'Player 1, Player 4, Player 7',
        status: 'upcoming',
        originalIndex: 4,
      ),
      PadelMatch(
        team1: ['Player 1', 'Player 3'],
        team2: ['Player 4', 'Player 7'],
        sittingOut: 'Player 2, Player 5, Player 6',
        status: 'upcoming',
        originalIndex: 5,
      ),
      PadelMatch(
        team1: ['Player 1', 'Player 2'],
        team2: ['Player 5', 'Player 6'],
        sittingOut: 'Player 3, Player 4, Player 7',
        status: 'upcoming',
        originalIndex: 6,
      ),
      PadelMatch(
        team1: ['Player 3', 'Player 4'],
        team2: ['Player 5', 'Player 7'],
        sittingOut: 'Player 1, Player 2, Player 6',
        status: 'upcoming',
        originalIndex: 7,
      ),
      PadelMatch(
        team1: ['Player 1', 'Player 2'],
        team2: ['Player 4', 'Player 7'],
        sittingOut: 'Player 3, Player 5, Player 6',
        status: 'upcoming',
        originalIndex: 8,
      ),
      PadelMatch(
        team1: ['Player 1', 'Player 3'],
        team2: ['Player 4', 'Player 5'],
        sittingOut: 'Player 2, Player 6, Player 7',
        status: 'upcoming',
        originalIndex: 9,
      ),
      PadelMatch(
        team1: ['Player 2', 'Player 3'],
        team2: ['Player 6', 'Player 7'],
        sittingOut: 'Player 1, Player 4, Player 5',
        status: 'upcoming',
        originalIndex: 10,
      ),
      PadelMatch(
        team1: ['Player 1', 'Player 4'],
        team2: ['Player 5', 'Player 6'],
        sittingOut: 'Player 2, Player 3, Player 7',
        status: 'upcoming',
        originalIndex: 11,
      ),
      PadelMatch(
        team1: ['Player 2', 'Player 4'],
        team2: ['Player 3, Player 7'],
        sittingOut: 'Player 1, Player 5, Player 6',
        status: 'upcoming',
        originalIndex: 12,
      ),
      PadelMatch(
        team1: ['Player 1', 'Player 5'],
        team2: ['Player 3, Player 6'],
        sittingOut: 'Player 2, Player 4, Player 7',
        status: 'upcoming',
        originalIndex: 13,
      ),
    ];

    final sorter = SimpleMixerSorter();

    print('\n=== SIMULATING TOURNAMENT PROGRESSION ===\n');

    // Simulate completing sets one by one
    var currentMatches = List<PadelMatch>.from(allMatches);
    List<String>? persistedQueue;

    for (int setNum = 1; setNum <= 11; setNum++) {
      // Sort with current state
      final result = sorter.sortSchedule(
        allSets: currentMatches,
        allPlayers: players7,
        persistedSitOutQueue: persistedQueue,
      );

      // Get the first upcoming match
      final upcoming =
          result.sortedSchedule.where((m) => m.status == 'upcoming').toList();
      if (upcoming.isEmpty) break;

      final nextMatch = upcoming.first;

      // Count plays
      final playCounts = <String, int>{};
      for (final player in players7) {
        playCounts[player] = 0;
      }
      for (final match in result.sortedSchedule.where(
        (m) => m.status == 'done',
      )) {
        for (final player in [...match.team1, ...match.team2]) {
          playCounts[player] = (playCounts[player] ?? 0) + 1;
        }
      }

      print('SET $setNum:');
      print('  Sitting: ${nextMatch.sittingOut}');
      print('  Playing: ${nextMatch.team1} vs ${nextMatch.team2}');

      // Show play counts for sitters
      final sitters =
          nextMatch.sittingOut?.split(',').map((s) => s.trim()).toList() ?? [];
      final sitterCounts = sitters
          .map((s) => '${s.split(' ').last}: ${playCounts[s]}')
          .join(', ');
      print('  Sitter play counts: $sitterCounts');

      // Mark this match as done
      final matchIndex = currentMatches.indexWhere(
        (m) =>
            m.originalIndex == nextMatch.originalIndex &&
            m.status == 'upcoming',
      );
      if (matchIndex >= 0) {
        currentMatches[matchIndex] = PadelMatch(
          team1: nextMatch.team1,
          team2: nextMatch.team2,
          sittingOut: nextMatch.sittingOut,
          status: 'done',
          originalIndex: nextMatch.originalIndex,
          queuePriority: nextMatch.queuePriority,
        );
      }

      // Update persisted queue
      persistedQueue = result.updatedSitOutQueue;
      print('  Updated queue: ${persistedQueue?.take(3).join(', ')}...\n');
    }
  });
}
