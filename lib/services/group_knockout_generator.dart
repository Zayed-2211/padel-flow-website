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
    final matchups = generateMatchupPattern(numGroups, teamsAdvancePerGroup);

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
  /// Generate dynamic matchups for any number of groups and advancing teams
  /// 
  /// Strategy: 
  /// 1. Determines group pairings (e.g., A vs B, C vs D)
  /// 2. Creates cross-group matches (A1 vs B2, B1 vs A2) or single matches (A1 vs B1)
  /// 3. Handles odd number of groups via circular pairing
  /// 
  /// Returns list of [Group1 Letter, Position1, Group2 Letter, Position2]
  static List<List<String>> generateMatchupPattern(
    int numGroups,
    int teamsAdvancePerGroup,
  ) {
    if (numGroups < 1) return [];
    
    final List<List<String>> matchups = [];
    final groupLetters = List.generate(numGroups, (i) => String.fromCharCode(65 + i));
    
    // Determine how groups are paired
    // For even groups: 0-1, 2-3, 4-5...
    // For odd groups: generic circular offset to ensure everyone plays someone else
    
    // We will generate assignments for every "slot" (A1, A2... B1, B2...)
    // Each pairing generates matches for the whole set of advancing teams
    
    // Strategy: treating Groups as a circle.
    // If Even: Pair i with i+1 (0-1, 2-3).
    // If Odd: This is tricky for "Fixed Bracket" because someone is left out.
    // Standard solution for Odd Groups in fixed brackets (like Rugby World Cup 5 pools):
    // It usually requires Byes or Best Runners-up.
    // Given our constraint of "Fixed Bracket" logic without "Global Reseeding",
    // we must define a deterministic partner for everyone.
    
    // Fallback specific logic for Odd Groups to maximize fairness:
    // Pair i with (i + N/2).
    
    // Helper to add matches between Group X and Group Y
    void addMatchesBetweenGroups(String g1, String g2) {
      if (teamsAdvancePerGroup == 1) {
        // Direct clash: A1 vs B1
        matchups.add([g1, '1', g2, '1']);
      } else {
        // Cross pairing: High vs Low
        // A1 vs B(N), A2 vs B(N-1)...
        // And B1 vs A(N)...
        
        // This generates "half" the matches (A vs B). 
        // We need to ensure we don't duplicate if we iterate all groups.
        // BUT, for standard bracket generation, we usually list "Match 1, Match 2...".
        // The list returned here defines the matches in order.
        
        // Let's generate A's home matches
        for (int i = 0; i < teamsAdvancePerGroup; i++) {
          final pos1 = (i + 1).toString();
          // Opponent is inverse position
          final pos2 = (teamsAdvancePerGroup - i).toString();
          
          matchups.add([g1, pos1, g2, pos2]);
        }
      }
    }

    // GENERATION ALGORITHM
    // We use a simplified pairing: Adjacent Groups (A-B, C-D).
    // If odd, the last one wraps or we use a circular shift.
    
    // To support "A1 vs B2" AND "B1 vs A2", we iterate through groups.
    // But we must check if we've already covered the pair to avoid duplicates?
    // Actually, "A1 vs B2" is distinct from "B1 vs A2".
    // 1st Place teams should always be HOME if possible, or distributed.
    
    // Simplified Pairing Logic: 0-1, 2-3, 4-5...
    // If Odd, the last group gets explicit BYEs/Placeholders
    
    // We iterate through groups in steps of 2
    for (int i = 0; i < numGroups; i += 2) {
      if (i + 1 >= numGroups) {
        // Odd Man Out (Last group)
        String g1 = groupLetters[i];
        
        // This group has no paired group. Its qualifiers get BYEs or play purely against placeholders.
        // We add entries with "BYE" as opponent g2
        for (int p = 1; p <= teamsAdvancePerGroup; p++) {
          matchups.add([g1, p.toString(), 'BYE', '']);
        }
      } else {
        // Paired Group (A vs B)
        String g1 = groupLetters[i];
        String g2 = groupLetters[i + 1];
        
        // Add matches for this pair
        addMatchesBetweenGroups(g1, g2);
      }
    }
    
    return matchups;
  }

}
