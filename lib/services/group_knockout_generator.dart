import '../models/team_tournament_models.dart';
import 'round_robin_generator.dart';
import 'knockout_generator.dart';

/// Service for generating group stage + knockout tournament
class GroupKnockoutGenerator {
  /// Generate group stage followed by knockout tournament
  /// 
  /// Args:
  ///   teams: List of teams
  ///   teamsPerGroup: Number of teams in each group (default 4)
  ///   teamsAdvancePerGroup: Top N teams advance from each group (default 2)
  /// 
  /// Returns: List of groups and knockout stages
  static Map<String, dynamic> generateGroupKnockout(
    List<Team> teams, {
    int teamsPerGroup = 4,
    int teamsAdvancePerGroup = 2,
  }) {
    final numTeams = teams.length;

    // Validation
    if (numTeams < 8) {
      throw ArgumentError('Group + Knockout requires minimum 8 teams');
    }

    if (numTeams % teamsPerGroup != 0) {
      throw ArgumentError(
          'Number of teams must be divisible by $teamsPerGroup');
    }

    final numGroups = numTeams ~/ teamsPerGroup;

    // Phase 1: Divide teams into groups
    final groups = _divideIntoGroups(teams, teamsPerGroup);

    // Phase 2: Generate round robin for each group
    final List<Group> groupStages = [];

    for (int groupIndex = 0; groupIndex < groups.length; groupIndex++) {
      final groupLetter = String.fromCharCode(65 + groupIndex); // A, B, C, D...
      final groupTeams = groups[groupIndex];

      // Generate round robin for this group
      final rounds = RoundRobinGenerator.generateRoundRobin(
        groupTeams,
        doubleRound: false, // Single round robin for groups
      );

      // Add group identifier to all matches
      final updatedRounds = rounds.map((round) {
        final updatedMatches = round.matches.map((match) {
          return match.copyWith(groupName: 'Group $groupLetter');
        }).toList();

        return Round(
          roundNumber: round.roundNumber,
          roundName: round.roundName,
          phase: round.phase,
          groupName: 'Group $groupLetter',
          matches: updatedMatches,
        );
      }).toList();

      groupStages.add(Group(
        groupName: 'Group $groupLetter',
        groupLetter: groupLetter,
        teams: groupTeams,
        rounds: updatedRounds,
        standings: null, // Will be filled after matches
      ));
    }

    // Phase 3: Generate knockout bracket structure with placeholders
    final numQualified = numGroups * teamsAdvancePerGroup;

    // Create placeholder teams for knockout
    final placeholderTeams = List.generate(
      numQualified,
      (index) => Team(
        teamId: -100 - index,
        teamName: 'TBD',
        player1: '',
        player2: '',
      ),
    );

    final knockoutStages = KnockoutGenerator.generateKnockoutBracket(
      placeholderTeams,
      seeded: true,
    );

    // Phase 4: Label knockout matches with group references
    final labeledKnockoutStages = _labelKnockoutWithGroups(
      knockoutStages,
      numGroups,
      teamsAdvancePerGroup,
    );

    return {
      'groups': groupStages,
      'knockout_stages': labeledKnockoutStages,
      'num_groups': numGroups,
      'teams_per_group': teamsPerGroup,
      'teams_advance_per_group': teamsAdvancePerGroup,
    };
  }

  /// Divide teams into balanced groups using snake draft
  static List<List<Team>> _divideIntoGroups(List<Team> teams, int teamsPerGroup) {
    // Sort teams by seed rank
    final sortedTeams = List<Team>.from(teams);
    sortedTeams.sort((a, b) {
      final aSeed = a.seedRank ?? a.teamId;
      final bSeed = b.seedRank ?? b.teamId;
      return aSeed.compareTo(bSeed);
    });

    final numGroups = teams.length ~/ teamsPerGroup;
    final groups = List.generate(numGroups, (_) => <Team>[]);

    // Distribute using snake pattern for balance
    for (int i = 0; i < sortedTeams.length; i++) {
      int groupIndex = i % numGroups;
      if ((i ~/ numGroups) % 2 == 1) {
        // Reverse direction for snake
        groupIndex = numGroups - 1 - groupIndex;
      }
      groups[groupIndex].add(sortedTeams[i]);
    }

    return groups;
  }

  /// Update knockout bracket match labels to reference group positions
  static List<Stage> _labelKnockoutWithGroups(
    List<Stage> knockoutStages,
    int numGroups,
    int teamsPerGroup,
  ) {
    if (knockoutStages.isEmpty) return knockoutStages;

    final positionLabels = ['Winner', 'Runner-up', '3rd Place', '4th Place'];
    final firstStage = knockoutStages[0];

    // Standard seeding patterns based on number of groups
    List<List<String>> matchups;

    if (numGroups == 2) {
      // Simple: A1 vs B2, A2 vs B1
      matchups = [
        ['A', '1', 'B', '2'],
        ['B', '1', 'A', '2'],
      ];
    } else if (numGroups == 4) {
      // 8 teams: A1 vs D2, D1 vs A2, B1 vs C2, C1 vs B2
      matchups = [
        ['A', '1', 'D', '2'],
        ['D', '1', 'A', '2'],
        ['B', '1', 'C', '2'],
        ['C', '1', 'B', '2'],
      ];
    } else if (numGroups == 6) {
      // 12 teams advancing (2 from each group)
      matchups = [
        ['A', '1', 'F', '2'],
        ['F', '1', 'A', '2'],
        ['B', '1', 'E', '2'],
        ['E', '1', 'B', '2'],
        ['C', '1', 'D', '2'],
        ['D', '1', 'C', '2'],
      ];
    } else if (numGroups == 8) {
      // 16 teams advancing
      matchups = [
        ['A', '1', 'H', '2'],
        ['H', '1', 'A', '2'],
        ['B', '1', 'G', '2'],
        ['G', '1', 'B', '2'],
        ['C', '1', 'F', '2'],
        ['F', '1', 'C', '2'],
        ['D', '1', 'E', '2'],
        ['E', '1', 'D', '2'],
      ];
    } else {
      // Generic pattern
      matchups = [];
      for (int i = 0; i < numGroups; i++) {
        final g1 = String.fromCharCode(65 + i);
        final g2 = String.fromCharCode(65 + (numGroups - 1 - i));
        matchups.add([g1, '1', g2, '2']);
      }
    }

    // Update first stage matches with group references
    final updatedMatches = <TeamMatch>[];
    for (int i = 0; i < firstStage.matches.length && i < matchups.length; i++) {
      final match = firstStage.matches[i];
      final matchup = matchups[i];

      final team1Ref = 'Group ${matchup[0]} - ${positionLabels[int.parse(matchup[1]) - 1]}';
      final team2Ref = 'Group ${matchup[2]} - ${positionLabels[int.parse(matchup[3]) - 1]}';

      final updatedMatch = TeamMatch(
        matchId: match.matchId,
        stage: match.stage,
        teamHome: match.teamHome,
        teamAway: match.teamAway,
        isBye: match.isBye,
        status: match.status,
        matchLabel: '${match.stage} - Match ${i + 1}: $team1Ref vs $team2Ref',
        dependsOn: match.dependsOn,
        feedsIntoMatch: match.feedsIntoMatch,
      );

      updatedMatches.add(updatedMatch);
    }

    // Create updated first stage
    final updatedFirstStage = Stage(
      stageNumber: firstStage.stageNumber,
      stageName: firstStage.stageName,
      matches: updatedMatches,
    );

    // Return all stages with updated first stage
    return [updatedFirstStage, ...knockoutStages.sublist(1)];
  }
}
