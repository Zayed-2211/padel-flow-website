// Verbose debug test for mixer sorting
// Run with: flutter test test/debug_mixer_sort.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:padel_manager/models/mixer_tournament_models.dart';
import 'package:padel_manager/services/mixer/simple_mixer_sorter.dart';

void main() {
  test('DEBUG: Trace 5-Player Sorting', () {
    print('\n=== DEBUG TRACE START ===');
    
    final players = ['A', 'B', 'C', 'D', 'E'];
    final matches = <PadelMatch>[];
    int idx = 0;

    // Generate balanced blocks of matches
    // 3 matches for A sit, 3 for B sit, etc.
    // Order them sequentially to simulate worst-case generator output: A,A,A,B,B,B,C,C,C...
    for (var p in players) {
      final sitter = p;
      final playing = players.where((x) => x != sitter).toList();
      matches.add(PadelMatch(
        team1: [playing[0], playing[1]], 
        team2: [playing[2], playing[3]], 
        sittingOut: sitter, 
        originalIndex: idx++,
        status: 'upcoming'
      ));
      matches.add(PadelMatch(
        team1: [playing[0], playing[2]], 
        team2: [playing[1], playing[3]], 
        sittingOut: sitter, 
        originalIndex: idx++,
        status: 'upcoming'
      ));
      matches.add(PadelMatch(
        team1: [playing[0], playing[3]], 
        team2: [playing[1], playing[2]], 
        sittingOut: sitter, 
        originalIndex: idx++,
        status: 'upcoming'
      ));
    }

    final sorter = SimpleMixerSorter();
    final result = sorter.sortSchedule(allSets: matches, allPlayers: players);

    print('\n=== FINAL ORDER ===');
    for (int i = 0; i < 15 && i < result.sortedSchedule.length; i++) {
        print('$i: Match ${result.sortedSchedule[i].originalIndex} (${result.sortedSchedule[i].sittingOut} sits)');
    }

    // Assertions
    expect(result.sortedSchedule[0].sittingOut, 'A');
    expect(result.sortedSchedule[1].sittingOut, 'B'); // Should be B
    expect(result.sortedSchedule[2].sittingOut, 'C'); // Should be C
  });
}
