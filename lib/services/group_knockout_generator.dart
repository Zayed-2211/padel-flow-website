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
        teamName: 'Waiting...',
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

  /// Generate group stage with variable group sizes
  /// 
  /// Args:
  ///   teams: List of teams
  ///   groupSizes: List of sizes for each group (e.g., [4, 4, 3, 3])
  ///   teamsAdvancePerGroup: Top N teams advance from each group
  /// 
  /// Returns: Groups and knockout stages
  static Map<String, dynamic> generateGroupKnockoutWithSizes(
    List<Team> teams, {
    required List<int> groupSizes,
    int teamsAdvancePerGroup = 2,
  }) {
    final numTeams = teams.length;
    final totalFromSizes = groupSizes.fold(0, (sum, size) => sum + size);

    // Validation
    if (numTeams < 6) {
      throw ArgumentError('Group + Knockout requires minimum 6 teams');
    }

    if (totalFromSizes != numTeams) {
      throw ArgumentError(
          'Group sizes ($totalFromSizes) must equal team count ($numTeams)');
    }

    final numGroups = groupSizes.length;

    // Phase 1: Divide teams into groups with variable sizes
    final dividedGroups = _divideIntoGroupsWithSizes(teams, groupSizes);

    // Phase 2: Generate round robin for each group
    final List<Group> groupStages = [];

    for (int groupIndex = 0; groupIndex < dividedGroups.length; groupIndex++) {
      final groupLetter = String.fromCharCode(65 + groupIndex); // A, B, C, D...
      final groupTeams = dividedGroups[groupIndex];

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
        teamName: 'Waiting...',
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
      'group_sizes': groupSizes,
      'teams_advance_per_group': teamsAdvancePerGroup,
    };
  }

  /// Divide teams into groups with variable sizes using sequential assignment
  /// (T1-T4 in Group A, T5-T8 in Group B, etc.)
  static List<List<Team>> _divideIntoGroupsWithSizes(
    List<Team> teams, 
    List<int> groupSizes,
  ) {
    // Sort teams by seed rank
    final sortedTeams = List<Team>.from(teams);
    sortedTeams.sort((a, b) {
      final aSeed = a.seedRank ?? a.teamId;
      final bSeed = b.seedRank ?? b.teamId;
      return aSeed.compareTo(bSeed);
    });

    final numGroups = groupSizes.length;
    final groups = List.generate(numGroups, (_) => <Team>[]);

    // Sequential distribution: fill each group completely before moving to next
    int teamIndex = 0;
    for (int groupIdx = 0; groupIdx < numGroups; groupIdx++) {
      final groupSize = groupSizes[groupIdx];
      for (int i = 0; i < groupSize && teamIndex < sortedTeams.length; i++) {
        groups[groupIdx].add(sortedTeams[teamIndex]);
        teamIndex++;
      }
    }

    return groups;
  }

  /// Divide teams into balanced groups using sequential assignment
  /// (T1-T4 in Group A, T5-T8 in Group B, etc.)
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

    // Sequential distribution: fill each group completely before moving to next
    for (int i = 0; i < sortedTeams.length; i++) {
      final groupIndex = i ~/ teamsPerGroup;
      if (groupIndex < numGroups) {
        groups[groupIndex].add(sortedTeams[i]);
      }
    }

    return groups;
  }

  /// Update knockout bracket match labels to reference group positions
  /// 
  /// Uses dynamic cross-group pairing to ensure:
  /// 1. Group winners never face their own group's runner-up in round 1
  /// 2. Odd group counts are handled correctly (no self-matches)
  static List<Stage> _labelKnockoutWithGroups(
    List<Stage> knockoutStages,
    int numGroups,
    int teamsAdvancePerGroup,
  ) {
    if (knockoutStages.isEmpty) return knockoutStages;

    final positionLabels = ['Winner', 'Runner-up', '3rd Place', '4th Place'];
    final firstStage = knockoutStages[0];

    // Generate dynamic matchups based on number of groups and advancing teams
    final matchups = generateMatchupPattern(numGroups);

    // Update first stage matches with short group references (A1, B2 format)
    final updatedMatches = <TeamMatch>[];
    for (int i = 0; i < firstStage.matches.length; i++) {
      final match = firstStage.matches[i];
      
      String matchLabel;
      if (i < matchups.length) {
        final matchup = matchups[i];
        // Short format: A1 vs C2
        final team1Ref = '${matchup[0]}${matchup[1]}';
        final team2Ref = '${matchup[2]}${matchup[3]}';
        matchLabel = '$team1Ref vs $team2Ref';
      } else {
        // BYE match or extra match
        matchLabel = 'Match ${i + 1}';
      }

      final updatedMatch = TeamMatch(
        matchId: match.matchId,
        stage: match.stage,
        teamHome: match.teamHome,
        teamAway: match.teamAway,
        isBye: match.isBye,
        status: match.status,
        matchLabel: matchLabel,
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

  /// Generate dynamic matchups for any number of groups
  /// 
  /// Strategy: Pair Group i Winner with Group (n-1-i) Runner-up
  /// For odd numbers, handle the middle group specially
  /// Generate dynamic matchups for any number of groups
  /// 
  /// Strategy: Pair Group i Winner with Group (n-1-i) Runner-up
  /// For odd numbers, handle the middle group specially
  /// Returns list of [Group1 Letter, Position1, Group2 Letter, Position2]
  static List<List<String>> generateMatchupPattern(int numGroups) {
    final List<List<String>> matchups = [];
    
    // Pre-defined optimal patterns for common configurations
    if (numGroups == 2) {
      return [
        ['A', '1', 'B', '2'],
        ['B', '1', 'A', '2'],
      ];
    } else if (numGroups == 3) {
      // 3 groups, 2 advance each = 6 teams
      // Pair: A1 vs B2, B1 vs C2, C1 vs A2 (Circular neighbor pairing)
      return [
        ['A', '1', 'B', '2'],
        ['B', '1', 'C', '2'],
        ['C', '1', 'A', '2'],
      ];
    } else if (numGroups == 4) {
      return [
        ['A', '1', 'D', '2'],
        ['B', '1', 'C', '2'],
        ['C', '1', 'B', '2'],
        ['D', '1', 'A', '2'],
      ];
    } else if (numGroups == 5) {
      // 5 groups: Circular offset 2
      // A1 vs C2, B1 vs D2, C1 vs E2, D1 vs A2, E1 vs B2
      return [
        ['A', '1', 'C', '2'],
        ['B', '1', 'D', '2'],
        ['C', '1', 'E', '2'],
        ['D', '1', 'A', '2'],
        ['E', '1', 'B', '2'],
      ];
    } else if (numGroups == 6) {
      return [
        ['A', '1', 'F', '2'],
        ['B', '1', 'E', '2'],
        ['C', '1', 'D', '2'],
        ['D', '1', 'C', '2'],
        ['E', '1', 'B', '2'],
        ['F', '1', 'A', '2'],
      ];
    } else if (numGroups == 8) {
      return [
        ['A', '1', 'H', '2'],
        ['B', '1', 'G', '2'],
        ['C', '1', 'F', '2'],
        ['D', '1', 'E', '2'],
        ['E', '1', 'D', '2'],
        ['F', '1', 'C', '2'],
        ['G', '1', 'B', '2'],
        ['H', '1', 'A', '2'],
      ];
    }
    
    // Generic fallback: circular cross-pairing with max offset
    // This ensures winners play runners-up from furthest possible group
    for (int i = 0; i < numGroups; i++) {
      final g1 = String.fromCharCode(65 + i); // Group letter (A, B, C...)
      
      // Calculate opponent group
      // For even N: i paired with N-1-i (Mirror)
      // For odd N: i paired with (i + floor(N/2)) % N
      
      int opponentIdx;
      if (numGroups % 2 == 0) {
        opponentIdx = (numGroups - 1 - i);
        // Avoid self-match just in case (though mirror doesn't hit self unless N=1)
        if (opponentIdx == i && numGroups > 1) {
          opponentIdx = (opponentIdx + 1) % numGroups;
        }
      } else {
        // Odd: use circular offset
        final offset = numGroups ~/ 2;
        opponentIdx = (i + offset) % numGroups;
         
        // Explicit check
        if (opponentIdx == i) {
          opponentIdx = (opponentIdx + 1) % numGroups;
        }
      }
      
      final g2 = String.fromCharCode(65 + opponentIdx);
      matchups.add([g1, '1', g2, '2']);
    }
    
    return matchups;
  }
}
