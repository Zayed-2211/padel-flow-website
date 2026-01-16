import 'package:flutter_test/flutter_test.dart';
import '../lib/models/mixer_tournament_models.dart';
import '../lib/services/mixer/simple_mixer_sorter.dart';

/// Debug test to see what's happening in first 3 sets
void main() {
  test('Debug: First 3 Sets - Who Sits Out?', () {
    final players6 = ['P1', 'P2', 'P3', 'P4', 'P5', 'P6'];

    // Create 6 matches (typical 6-player tournament)
    final matches = [
      PadelMatch(
        team1: ['P3', 'P4'],
        team2: ['P5', 'P6'],
        sittingOut: 'P1, P2',
        status: 'upcoming',
        originalIndex: 0,
        queuePriority: 0,
      ),
      PadelMatch(
        team1: ['P1', 'P2'],
        team2: ['P5', 'P6'],
        sittingOut: 'P3, P4',
        status: 'upcoming',
        originalIndex: 1,
        queuePriority: 0,
      ),
      PadelMatch(
        team1: ['P1', 'P2'],
        team2: ['P3', 'P4'],
        sittingOut: 'P5, P6',
        status: 'upcoming',
        originalIndex: 2,
        queuePriority: 0,
      ),
      PadelMatch(
        team1: ['P2', 'P3'],
        team2: ['P4', 'P5'],
        sittingOut: 'P1, P6',
        status: 'upcoming',
        originalIndex: 3,
        queuePriority: 0,
      ),
      PadelMatch(
        team1: ['P1', 'P3'],
        team2: ['P4', 'P6'],
        sittingOut: 'P2, P5',
        status: 'upcoming',
        originalIndex: 4,
        queuePriority: 0,
      ),
      PadelMatch(
        team1: ['P1', 'P4'],
        team2: ['P2', 'P6'],
        sittingOut: 'P3, P5',
        status: 'upcoming',
        originalIndex: 5,
        queuePriority: 0,
      ),
    ];

    final sorter = SimpleMixerSorter();
    final result = sorter.sortSchedule(allSets: matches, allPlayers: players6);

    print('\n=== FIRST 3 SETS ===');
    for (int i = 0; i < 3; i++) {
      final match = result.sortedSchedule[i];
      print('Set ${i + 1}: Sitting out: ${match.sittingOut}');
      print('  Playing: ${match.team1} vs ${match.team2}');
    }

    print('\n=== SIT-OUT COUNTS (First 3 Sets) ===');
    final sitCounts = <String, int>{};
    for (final player in players6) {
      sitCounts[player] = 0;
    }

    for (int i = 0; i < 3; i++) {
      final match = result.sortedSchedule[i];
      final sitters =
          match.sittingOut?.split(',').map((s) => s.trim()).toList() ?? [];
      for (final sitter in sitters) {
        sitCounts[sitter] = (sitCounts[sitter] ?? 0) + 1;
      }
    }

    for (final player in players6) {
      print('$player: sat out ${sitCounts[player]} times');
    }

    print('\n=== EXPECTED ===');
    print('Each player should sit out exactly 1 time in first 3 sets');
    print('(3 sets × 2 sitters = 6 sit-outs total = 1 per player)');

    // Verify each player sits exactly once
    for (final player in players6) {
      expect(
        sitCounts[player],
        1,
        reason: '$player should sit out exactly once in first 3 sets',
      );
    }
  });
}
