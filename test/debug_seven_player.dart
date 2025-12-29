import 'package:flutter_test/flutter_test.dart';
import '../lib/models/mixer_tournament_models.dart';
import '../lib/services/mixer/simple_mixer_sorter.dart';

/// Debug test for user's specific 7-player issue
void main() {
  test('Debug: User Issue - P4 and P7 Sit Twice in First 2 Sets', () {
    final players7 = [
      'Player 1',
      'Player 2',
      'Player 3',
      'Player 4',
      'Player 5',
      'Player 6',
      'Player 7',
    ];

    // Recreate the EXACT scenario from the user's image
    // Set 1: P3, P4, P7 sitting → P1-P2 vs P5-P6
    // Set 2: P2, P4, P7 sitting → P1-P5 vs P3-P6
    // This shows P4 and P7 sitting in BOTH sets

    final matches = [
      // This is what the user is seeing as Set 1
      PadelMatch(
        team1: ['Player 1', 'Player 2'],
        team2: ['Player 5', 'Player 6'],
        sittingOut: 'Player 3, Player 4, Player 7',
        status: 'upcoming',
        originalIndex: 0,
        queuePriority: 0,
      ),
      // This is what the user is seeing as Set 2
      PadelMatch(
        team1: ['Player 1', 'Player 5'],
        team2: ['Player 3', 'Player 6'],
        sittingOut: 'Player 2, Player 4, Player 7',
        status: 'upcoming',
        originalIndex: 1,
        queuePriority: 0,
      ),
      // Additional matches
      PadelMatch(
        team1: ['Player 2', 'Player 3'],
        team2: ['Player 5', 'Player 6'],
        sittingOut: 'Player 1, Player 4, Player 7',
        status: 'upcoming',
        originalIndex: 2,
        queuePriority: 0,
      ),
      PadelMatch(
        team1: ['Player 4', 'Player 5'],
        team2: ['Player 6', 'Player 7'],
        sittingOut: 'Player 1, Player 2, Player 3',
        status: 'upcoming',
        originalIndex: 3,
        queuePriority: 0,
      ),
      PadelMatch(
        team1: ['Player 1', 'Player 2'],
        team2: ['Player 3', 'Player 7'],
        sittingOut: 'Player 4, Player 5, Player 6',
        status: 'upcoming',
        originalIndex: 4,
        queuePriority: 0,
      ),
      PadelMatch(
        team1: ['Player 1', 'Player 4'],
        team2: ['Player 2', 'Player 7'],
        sittingOut: 'Player 3, Player 5, Player 6',
        status: 'upcoming',
        originalIndex: 5,
        queuePriority: 0,
      ),
    ];

    final sorter = SimpleMixerSorter();
    final result = sorter.sortSchedule(allSets: matches, allPlayers: players7);

    print('\n=== FIRST 2 SETS ===');
    for (int i = 0; i < 2; i++) {
      final match = result.sortedSchedule[i];
      print('Set ${i + 1}: Sitting out: ${match.sittingOut}');
      print('  Playing: ${match.team1} vs ${match.team2}');
    }

    print('\n=== SIT-OUT COUNTS (First 2 Sets) ===');
    final sitCounts = <String, int>{};
    for (final player in players7) {
      sitCounts[player] = 0;
    }

    for (int i = 0; i < 2; i++) {
      final match = result.sortedSchedule[i];
      final sitters =
          match.sittingOut?.split(',').map((s) => s.trim()).toList() ?? [];
      for (final sitter in sitters) {
        sitCounts[sitter] = (sitCounts[sitter] ?? 0) + 1;
      }
    }

    for (final player in players7) {
      print('$player: sat out ${sitCounts[player]} times');
    }

    print('\n=== EXPECTED ===');
    print('No player should sit out more than once in first 2 sets');
    print(
      '(2 sets × 3 sitters = 6 sit-outs, 7 players = max 1 sit-out per player)',
    );

    // Verify no player sits more than once
    for (final player in players7) {
      expect(
        sitCounts[player]! <= 1,
        true,
        reason:
            '$player should sit at most once in first 2 sets, but sat ${sitCounts[player]} times',
      );
    }
  });
}
