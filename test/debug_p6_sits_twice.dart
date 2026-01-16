import 'package:flutter_test/flutter_test.dart';
import '../lib/models/mixer_tournament_models.dart';
import '../lib/services/mixer/simple_mixer_sorter.dart';

/// Debug: Check if P6 sits in both Set 8 and Set 11
void main() {
  test('Debug: P6 Sitting Twice in Upcoming Matches', () {
    final players7 = [
      'Player 1',
      'Player 2',
      'Player 3',
      'Player 4',
      'Player 5',
      'Player 6',
      'Player 7',
    ];

    // Simulate 7 done sets matching user's play counts:
    // P1: 5, P2: 4, P3: 3, P4: 4, P5: 4, P6: 5, P7: 3
    final matches = [
      // Set 1: P3,P4,P7 sit → P1,P2,P5,P6 play (P1=1, P2=1, P5=1, P6=1)
      PadelMatch(
        team1: ['Player 1', 'Player 2'],
        team2: ['Player 5', 'Player 6'],
        sittingOut: 'Player 3, Player 4, Player 7',
        status: 'done',
        originalIndex: 0,
      ),
      // Set 2: P1,P5,P6 sit → P2,P3,P4,P7 play (P2=2, P3=1, P4=1, P7=1)
      PadelMatch(
        team1: ['Player 2', 'Player 3'],
        team2: ['Player 4', 'Player 7'],
        sittingOut: 'Player 1, Player 5, Player 6',
        status: 'done',
        originalIndex: 1,
      ),
      // Set 3: P2,P4,P7 sit → P1,P3,P5,P6 play (P1=2, P3=2, P5=2, P6=2)
      PadelMatch(
        team1: ['Player 1', 'Player 3'],
        team2: ['Player 5', 'Player 6'],
        sittingOut: 'Player 2, Player 4, Player 7',
        status: 'done',
        originalIndex: 2,
      ),
      // Set 4: P3,P5,P6 sit → P1,P2,P4,P7 play (P1=3, P2=3, P4=2, P7=2)
      PadelMatch(
        team1: ['Player 1', 'Player 2'],
        team2: ['Player 4', 'Player 7'],
        sittingOut: 'Player 3, Player 5, Player 6',
        status: 'done',
        originalIndex: 3,
      ),
      // Set 5: P1,P4,P7 sit → P2,P3,P5,P6 play (P2=4, P3=3, P5=3, P6=3)
      PadelMatch(
        team1: ['Player 2', 'Player 3'],
        team2: ['Player 5', 'Player 6'],
        sittingOut: 'Player 1, Player 4, Player 7',
        status: 'done',
        originalIndex: 4,
      ),
      // Set 6: P2,P5,P6 sit → P1,P3,P4,P7 play (P1=4, P3=4, P4=3, P7=3)
      // Wait, this gives P3=4 but user has P3=3. Let me recalculate...
      // Actually, let me just use matches that give the exact counts

      // Let me try a different approach - create 7 done matches that result in:
      // P1=5, P2=4, P3=3, P4=4, P5=4, P6=5, P7=3

      // Set 1: P3,P4,P7 sit → P1,P2,P5,P6 play
      PadelMatch(
        team1: ['Player 1', 'Player 2'],
        team2: ['Player 5', 'Player 6'],
        sittingOut: 'Player 3, Player 4, Player 7',
        status: 'done',
        originalIndex: 0,
      ),
      // Set 2: P3,P5,P7 sit → P1,P2,P4,P6 play
      PadelMatch(
        team1: ['Player 1', 'Player 2'],
        team2: ['Player 4', 'Player 6'],
        sittingOut: 'Player 3, Player 5, Player 7',
        status: 'done',
        originalIndex: 1,
      ),
      // Set 3: P2,P4,P7 sit → P1,P3,P5,P6 play
      PadelMatch(
        team1: ['Player 1', 'Player 3'],
        team2: ['Player 5', 'Player 6'],
        sittingOut: 'Player 2, Player 4, Player 7',
        status: 'done',
        originalIndex: 2,
      ),
      // Set 4: P1,P3,P5 sit → P2,P4,P6,P7 play
      PadelMatch(
        team1: ['Player 2', 'Player 4'],
        team2: ['Player 6', 'Player 7'],
        sittingOut: 'Player 1, Player 3, Player 5',
        status: 'done',
        originalIndex: 3,
      ),
      // Set 5: P1,P6,P7 sit → P2,P3,P4,P5 play
      PadelMatch(
        team1: ['Player 2', 'Player 3'],
        team2: ['Player 4', 'Player 5'],
        sittingOut: 'Player 1, Player 6, Player 7',
        status: 'done',
        originalIndex: 4,
      ),
      // Set 6: P2,P3,P4 sit → P1,P5,P6,P7 play
      PadelMatch(
        team1: ['Player 1', 'Player 5'],
        team2: ['Player 6', 'Player 7'],
        sittingOut: 'Player 2, Player 3, Player 4',
        status: 'done',
        originalIndex: 5,
      ),
      // Set 7: P3,P5,P7 sit → P1,P2,P4,P6 play
      PadelMatch(
        team1: ['Player 1', 'Player 2'],
        team2: ['Player 4', 'Player 6'],
        sittingOut: 'Player 3, Player 5, Player 7',
        status: 'done',
        originalIndex: 6,
      ),

      // Upcoming matches (user's app has these pre-generated)
      PadelMatch(
        team1: ['Player 3', 'Player 4'],
        team2: ['Player 5', 'Player 7'],
        sittingOut: 'Player 1, Player 2, Player 6',
        status: 'upcoming',
        originalIndex: 7,
      ),
      PadelMatch(
        team1: ['Player 1', 'Player 2'],
        team2: ['Player 4, Player 7'],
        sittingOut: 'Player 3, Player 5, Player 6',
        status: 'upcoming',
        originalIndex: 8,
      ),
      PadelMatch(
        team1: ['Player 1', 'Player 3'],
        team2: ['Player 5, Player 6'],
        sittingOut: 'Player 2, Player 4, Player 7',
        status: 'upcoming',
        originalIndex: 9,
      ),
      PadelMatch(
        team1: ['Player 2', 'Player 4'],
        team2: ['Player 3, Player 7'],
        sittingOut: 'Player 1, Player 5, Player 6',
        status: 'upcoming',
        originalIndex: 10,
      ),
    ];

    final sorter = SimpleMixerSorter();
    final result = sorter.sortSchedule(allSets: matches, allPlayers: players7);

    // Count plays from done matches
    final playCounts = <String, int>{};
    for (final player in players7) {
      playCounts[player] = 0;
    }
    for (final match in matches.where((m) => m.status == 'done')) {
      for (final player in [...match.team1, ...match.team2]) {
        playCounts[player] = (playCounts[player] ?? 0) + 1;
      }
    }

    print('\n=== PLAY COUNTS AFTER 7 SETS ===');
    for (final player in players7) {
      print('$player: ${playCounts[player]} plays');
    }

    print('\n=== UPCOMING MATCHES ===');
    final upcoming =
        result.sortedSchedule.where((m) => m.status == 'upcoming').toList();

    // Track sit-outs in upcoming matches
    final upcomingSitCounts = <String, int>{};
    for (final player in players7) {
      upcomingSitCounts[player] = 0;
    }

    for (int i = 0; i < upcoming.length && i < 5; i++) {
      final match = upcoming[i];
      print('\nSet ${i + 8}: ${match.sittingOut}');

      final sitters =
          match.sittingOut?.split(',').map((s) => s.trim()).toList() ?? [];
      for (final sitter in sitters) {
        upcomingSitCounts[sitter] = (upcomingSitCounts[sitter] ?? 0) + 1;
      }
    }

    print('\n=== SIT-OUT COUNTS IN NEXT 5 MATCHES ===');
    for (final player in players7) {
      print('$player: ${upcomingSitCounts[player]} times');
    }

    print('\n=== CHECKING FOR ISSUES ===');
    // Check if any player sits more than twice in next 5 matches
    for (final player in players7) {
      if (upcomingSitCounts[player]! > 2) {
        print(
          '⚠️  $player sits ${upcomingSitCounts[player]} times (too many!)',
        );
      }
    }
  });
}
