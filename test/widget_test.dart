// Pure unit tests for Padel Manager core functionality
// These tests don't require Firebase or complex UI setup

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padel_manager/app_theme.dart';
import 'package:padel_manager/models/team_tournament_models.dart';
import 'package:padel_manager/services/knockout_generator.dart';
import 'package:padel_manager/services/round_robin_generator.dart';


void main() {
  group('AppTheme', () {
    test('provides valid light theme', () {
      final lightTheme = AppTheme.lightTheme();
      expect(lightTheme, isNotNull);
      expect(lightTheme.brightness, Brightness.light);
    });

    test('provides valid dark theme', () {
      final darkTheme = AppTheme.darkTheme();
      expect(darkTheme, isNotNull);
      expect(darkTheme.brightness, Brightness.dark);
    });
  });

  group('KnockoutGenerator', () {
    test('generates correct number of matches for 4 teams', () {
      // 4 teams: 3 matches + 1 third-place match = 4
      expect(KnockoutGenerator.getTotalMatches(4), equals(4));
    });

    test('generates correct number of matches for 8 teams', () {
      // 8 teams: 7 matches + 1 third-place match = 8
      expect(KnockoutGenerator.getTotalMatches(8), equals(8));
    });

    test('generates correct number of stages for 8 teams', () {
      expect(KnockoutGenerator.getTotalStages(8), equals(3));
    });

    test('generates valid bracket for 4 teams', () {
      final teams = List.generate(4, (i) => Team(
        teamId: i + 1,
        teamName: 'Team ${i + 1}',
        player1: 'P1',
        player2: 'P2',
        seedRank: i + 1,
      ));

      final stages = KnockoutGenerator.generateKnockoutBracket(teams);
      expect(stages.length, equals(2)); // Semi-finals + Final
      expect(stages[0].stageName, contains('Semi'));
      expect(stages[1].stageName, contains('Final'));
    });
  });

  group('RoundRobinGenerator', () {
    test('generates correct number of matches for 4 teams (single round)', () {
      // 4 teams: 6 matches (4 choose 2)
      expect(RoundRobinGenerator.getTotalMatches(4, false), equals(6));
    });

    test('generates correct number of matches for 4 teams (double round)', () {
      // 4 teams double: 12 matches
      expect(RoundRobinGenerator.getTotalMatches(4, true), equals(12));
    });

    test('generates correct number of rounds for 4 teams', () {
      // 4 teams (even): 3 rounds
      expect(RoundRobinGenerator.getTotalRounds(4, false), equals(3));
    });

    test('generates correct number of rounds for 5 teams', () {
      // 5 teams (odd): 5 rounds (adjusted to 6 teams with BYE - 1 = 5)
      expect(RoundRobinGenerator.getTotalRounds(5, false), equals(5));
    });
  });


  group('MatchStatus', () {
    test('isDone returns true for finished matches', () {
      expect(MatchStatus.finished.isDone, isTrue);
      expect(MatchStatus.completed.isDone, isTrue);
      expect(MatchStatus.walkover.isDone, isTrue);
    });

    test('isDone returns false for pending matches', () {
      expect(MatchStatus.tbd.isDone, isFalse);
      expect(MatchStatus.scheduled.isDone, isFalse);
      expect(MatchStatus.pending.isDone, isFalse);
    });

    test('isPending returns true for non-started matches', () {
      expect(MatchStatus.tbd.isPending, isTrue);
      expect(MatchStatus.scheduled.isPending, isTrue);
      expect(MatchStatus.pending.isPending, isTrue);
    });
  });

  group('SetResult', () {
    test('winner returns home when home has more games', () {
      final result = SetResult(setNumber: 1, gamesHome: 6, gamesAway: 4);
      expect(result.winner, equals('home'));
    });

    test('winner returns away when away has more games', () {
      final result = SetResult(setNumber: 1, gamesHome: 4, gamesAway: 6);
      expect(result.winner, equals('away'));
    });

    test('winner returns null for draw (edge case)', () {
      final result = SetResult(setNumber: 1, gamesHome: 4, gamesAway: 4);
      expect(result.winner, isNull);
    });
  });

  group('Team', () {
    test('creates team with correct properties', () {
      final team = Team(
        teamId: 1,
        teamName: 'Test Team',
        player1: 'Player 1',
        player2: 'Player 2',
        seedRank: 1,
      );

      expect(team.teamId, equals(1));
      expect(team.teamName, equals('Test Team'));
      expect(team.isDisqualified, isFalse);
    });

    test('copyWith creates new team with updated values', () {
      final team = Team(
        teamId: 1,
        teamName: 'Original',
        player1: 'P1',
        player2: 'P2',
      );

      final updated = team.copyWith(isDisqualified: true);
      expect(updated.isDisqualified, isTrue);
      expect(updated.teamName, equals('Original'));
    });
  });
}
