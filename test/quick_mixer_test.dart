// Quick verification test for mixer sorting algorithm
// Run with: flutter test test/quick_mixer_test.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:padel_manager/models/mixer_tournament_models.dart';
import 'package:padel_manager/services/mixer/simple_mixer_sorter.dart';

void main() {
  print('=== MIXER SORTING VERIFICATION TEST ===\n');

  test('TEST 1: 5-Player Cyclic Sit-Out Order', () {
    print('TEST 1: 5-Player Cyclic Sit-Out Order');
    print('Expected: 1,2,3,4,5,1,2,3,4,5,1,2,3,4,5');

    final players = ['P1', 'P2', 'P3', 'P4', 'P5'];

    // Create 15 matches - each player should sit 3 times in perfect rotation
    final matches = <PadelMatch>[];
    int idx = 0;

    // Generate all possible matches for 5 players
    for (int i = 0; i < players.length; i++) {
      final sitter = players[i];
      final playing = players.where((p) => p != sitter).toList();

      // Create 3 different pairings for this sitter
      matches.add(PadelMatch(
        team1: [playing[0], playing[1]],
        team2: [playing[2], playing[3]],
        sittingOut: sitter,
        status: 'upcoming',
        originalIndex: idx++,
      ));
      matches.add(PadelMatch(
        team1: [playing[0], playing[2]],
        team2: [playing[1], playing[3]],
        sittingOut: sitter,
        status: 'upcoming',
        originalIndex: idx++,
      ));
      matches.add(PadelMatch(
        team1: [playing[0], playing[3]],
        team2: [playing[1], playing[2]],
        sittingOut: sitter,
        status: 'upcoming',
        originalIndex: idx++,
      ));
    }

    // Sort using our algorithm
    final sorter = SimpleMixerSorter();
    final result = sorter.sortSchedule(allSets: matches, allPlayers: players);

    // Extract sit-out order
    final sitOutOrder = <String>[];
    for (final match in result.sortedSchedule) {
      if (match.sittingOut != null && match.sittingOut!.isNotEmpty) {
        sitOutOrder.add(match.sittingOut!.split(',').first.trim());
      }
    }

    print('Actual:   ${sitOutOrder.join(',')}');

    // Verify first 15 matches follow pattern
    for (int i = 0; i < 15 && i < sitOutOrder.length; i++) {
      final expected = 'P${(i % 5) + 1}';
      if (sitOutOrder[i] != expected) {
         fail('MISMATCH at position $i: expected $expected, got ${sitOutOrder[i]}');
      }
    }
  });

  test('TEST 2: No Consecutive Sit-Out', () {
    print('TEST 2: No Consecutive Sit-Out');

    final players = ['A', 'B', 'C', 'D', 'E'];

    // Create matches with various sitters
    final matches = <PadelMatch>[];
    for (int i = 0; i < 10; i++) {
      final sitter = players[i % 5];
      final playing = players.where((p) => p != sitter).toList();
      matches.add(PadelMatch(
        team1: [playing[0], playing[1]],
        team2: [playing[2], playing[3]],
        sittingOut: sitter,
        status: 'upcoming',
        originalIndex: i,
      ));
    }

    final sorter = SimpleMixerSorter();
    final result = sorter.sortSchedule(allSets: matches, allPlayers: players);

    String? lastSitter;
    int violations = 0;

    for (final match in result.sortedSchedule) {
      if (match.sittingOut != null && match.sittingOut!.isNotEmpty) {
        final sitter = match.sittingOut!.split(',').first.trim();
        if (sitter == lastSitter) {
          print('  VIOLATION: $sitter sat consecutively');
          violations++;
        }
        lastSitter = sitter;
      }
    }

    expect(violations, 0);
  });

  test('TEST 3: No Consecutive Same Pair', () {
    print('TEST 3: No Consecutive Same Pair');

    final players = ['A', 'B', 'C', 'D', 'E'];

    // Create matches
    final matches = <PadelMatch>[
      PadelMatch(team1: ['A', 'B'], team2: ['C', 'D'], sittingOut: 'E', status: 'upcoming', originalIndex: 0),
      PadelMatch(team1: ['A', 'B'], team2: ['C', 'E'], sittingOut: 'D', status: 'upcoming', originalIndex: 1), // A-B again!
      PadelMatch(team1: ['A', 'C'], team2: ['B', 'D'], sittingOut: 'E', status: 'upcoming', originalIndex: 2),
      PadelMatch(team1: ['A', 'D'], team2: ['B', 'E'], sittingOut: 'C', status: 'upcoming', originalIndex: 3),
      PadelMatch(team1: ['A', 'E'], team2: ['B', 'C'], sittingOut: 'D', status: 'upcoming', originalIndex: 4),
    ];

    final sorter = SimpleMixerSorter();
    final result = sorter.sortSchedule(allSets: matches, allPlayers: players);

    List<String>? lastPairs;
    int violations = 0;

    for (final match in result.sortedSchedule) {
      final t1 = List<String>.from(match.team1)..sort();
      final t2 = List<String>.from(match.team2)..sort();
      final pairs = [t1.join('-'), t2.join('-')];

      if (lastPairs != null) {
        for (final pair in pairs) {
          if (lastPairs.contains(pair)) {
            print('  VIOLATION: Pair $pair played consecutively');
            violations++;
          }
        }
      }
      lastPairs = pairs;
    }

    expect(violations, 0);
  });
}
