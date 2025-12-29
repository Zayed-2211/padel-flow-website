import 'package:flutter_test/flutter_test.dart';
import '../lib/models/mixer_tournament_models.dart';
import '../lib/services/mixer/simple_mixer_sorter.dart';

/// Debug test for mid-tournament sorting issue
void main() {
  test('Debug: Mid-Tournament - Most Played Should Sit', () {
    final players7 = [
      'Player 1',
      'Player 2',
      'Player 3',
      'Player 4',
      'Player 5',
      'Player 6',
      'Player 7',
    ];

    // Simulate 7 done sets with the play counts from the image:
    // P1: 5 plays, P2: 4 plays, P3: 3 plays, P4: 4 plays, P5: 4 plays, P6: 5 plays, P7: 3 plays

    final matches = [
      // Set 1: P3, P4, P7 sit → P1, P2, P5, P6 play
      PadelMatch(
        team1: ['Player 1', 'Player 2'],
        team2: ['Player 5', 'Player 6'],
        sittingOut: 'Player 3, Player 4, Player 7',
        status: 'done',
        originalIndex: 0,
      ),
      // Set 2: P1, P5, P6 sit → P2, P3, P4, P7 play
      PadelMatch(
        team1: ['Player 2', 'Player 3'],
        team2: ['Player 4', 'Player 7'],
        sittingOut: 'Player 1, Player 5, Player 6',
        status: 'done',
        originalIndex: 1,
      ),
      // Set 3: P2, P4, P7 sit → P1, P3, P5, P6 play
      PadelMatch(
        team1: ['Player 1', 'Player 3'],
        team2: ['Player 5', 'Player 6'],
        sittingOut: 'Player 2, Player 4, Player 7',
        status: 'done',
        originalIndex: 2,
      ),
      // Set 4: P3, P5, P6 sit → P1, P2, P4, P7 play
      PadelMatch(
        team1: ['Player 1', 'Player 2'],
        team2: ['Player 4', 'Player 7'],
        sittingOut: 'Player 3, Player 5, Player 6',
        status: 'done',
        originalIndex: 3,
      ),
      // Set 5: P1, P4, P7 sit → P2, P3, P5, P6 play
      PadelMatch(
        team1: ['Player 2', 'Player 3'],
        team2: ['Player 5', 'Player 6'],
        sittingOut: 'Player 1, Player 4, Player 7',
        status: 'done',
        originalIndex: 4,
      ),
      // Set 6: P2, P5, P6 sit → P1, P3, P4, P7 play
      PadelMatch(
        team1: ['Player 1', 'Player 3'],
        team2: ['Player 4', 'Player 7'],
        sittingOut: 'Player 2, Player 5, Player 6',
        status: 'done',
        originalIndex: 5,
      ),
      // Set 7: P3, P4, P7 sit → P1, P2, P5, P6 play
      PadelMatch(
        team1: ['Player 1', 'Player 2'],
        team2: ['Player 5', 'Player 6'],
        sittingOut: 'Player 3, Player 4, Player 7',
        status: 'done',
        originalIndex: 6,
      ),
      // Upcoming matches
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
    final sortedByPlays =
        players7.toList()
          ..sort((a, b) => playCounts[b]!.compareTo(playCounts[a]!));
    for (final player in sortedByPlays) {
      print('$player: ${playCounts[player]} plays');
    }

    print('\n=== NEXT MATCH (Set 8) ===');
    final upcoming =
        result.sortedSchedule.where((m) => m.status == 'upcoming').toList();
    final nextMatch = upcoming.first;
    print('Sitting out: ${nextMatch.sittingOut}');
    print('Playing: ${nextMatch.team1} vs ${nextMatch.team2}');

    final nextSitters =
        nextMatch.sittingOut?.split(',').map((s) => s.trim()).toList() ?? [];
    print('\n=== SITTER PLAY COUNTS ===');
    for (final sitter in nextSitters) {
      print('$sitter: ${playCounts[sitter]} plays');
    }

    print('\n=== EXPECTED ===');
    print('Most-played players should sit: Player 1 (5), Player 6 (5)');
    print('Then from the 4-play tier: Player 2, Player 4, or Player 5');

    // Verify that the 3 sitters include the 2 most-played players
    final mostPlayed = sortedByPlays.take(2).toList();
    print('\nMost played: $mostPlayed');

    for (final player in mostPlayed) {
      expect(
        nextSitters.contains(player),
        true,
        reason:
            '$player has played ${playCounts[player]} times (most), should be sitting',
      );
    }
  });
}
