import '../models/team_tournament_models.dart';
import 'standings_calculator.dart';

/// Service for updating knockout stages with qualified teams from groups
class GroupKnockoutUpdater {
  /// Update knockout stages with teams that qualified from groups
  ///
  /// This should be called when:
  /// - All matches in all groups are completed
  /// - Admin manually triggers qualification
  ///
  /// Args:
  ///   groups: List of groups with completed matches
  ///   knockoutStages: Current knockout stages with placeholder teams
  ///   teamsAdvancePerGroup: Number of teams advancing from each group
  ///
  /// Returns: Updated knockout stages with qualified teams
  static List<Stage> updateKnockoutWithQualifiers(
    List<Group> groups,
    List<Stage> knockoutStages,
    int teamsAdvancePerGroup,
  ) {
    if (knockoutStages.isEmpty) return knockoutStages;

    // Calculate standings for each group
    final Map<String, List<Standing>> groupStandings = {};

    for (var group in groups) {
      // Get all matches from all rounds in the group
      List<TeamMatch> allMatches = [];
      for (var round in group.rounds) {
        allMatches.addAll(round.matches);
      }

      // Calculate standings
      final standings = StandingsCalculator.calculateStandings(
        group.teams,
        allMatches,
      );

      // Sort by points, then goal difference, then games won
      standings.sort((a, b) {
        if (a.points != b.points) return b.points.compareTo(a.points);
        if (a.goalDifference != b.goalDifference) {
          return b.goalDifference.compareTo(a.goalDifference);
        }
        return b.gamesWon.compareTo(a.gamesWon);
      });

      groupStandings[group.groupLetter] = standings;
    }

    // Create mapping of group position to team
    // e.g., "A-1" -> Team A Winner, "B-2" -> Team B Runner-up
    final Map<String, Team> qualifiedTeams = {};

    for (var entry in groupStandings.entries) {
      final groupLetter = entry.key;
      final standings = entry.value;

      for (int i = 0; i < teamsAdvancePerGroup && i < standings.length; i++) {
        final standing = standings[i];
        final position = i + 1; // 1-indexed position
        final key = '$groupLetter-$position';

        // Find the actual team object
        final team = groups
            .firstWhere((g) => g.groupLetter == groupLetter)
            .teams
            .firstWhere((t) => t.teamId == standing.teamId);

        qualifiedTeams[key] = team;
      }
    }

    // Update first stage (Round of 16/8/4) with qualified teams
    final firstStage = knockoutStages[0];
    final updatedMatches = <TeamMatch>[];

    // Standard seeding patterns
    final numGroups = groups.length;
    List<List<String>> matchups = _getMatchupPattern(numGroups);

    for (int i = 0; i < firstStage.matches.length && i < matchups.length; i++) {
      final match = firstStage.matches[i];
      final matchup = matchups[i];

      // Get qualified teams based on matchup pattern
      final team1Key = '${matchup[0]}-${matchup[1]}';
      final team2Key = '${matchup[2]}-${matchup[3]}';

      final team1 = qualifiedTeams[team1Key] ?? match.teamHome;
      final team2 = qualifiedTeams[team2Key] ?? match.teamAway;

      final updatedMatch = match.copyWith(teamHome: team1, teamAway: team2);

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

  /// Get matchup pattern based on number of groups
  static List<List<String>> _getMatchupPattern(int numGroups) {
    if (numGroups == 2) {
      // Simple: A1 vs B2, A2 vs B1
      return [
        ['A', '1', 'B', '2'],
        ['B', '1', 'A', '2'],
      ];
    } else if (numGroups == 4) {
      // 8 teams: A1 vs D2, D1 vs A2, B1 vs C2, C1 vs B2
      return [
        ['A', '1', 'D', '2'],
        ['D', '1', 'A', '2'],
        ['B', '1', 'C', '2'],
        ['C', '1', 'B', '2'],
      ];
    } else if (numGroups == 6) {
      // 12 teams advancing (2 from each group)
      return [
        ['A', '1', 'F', '2'],
        ['F', '1', 'A', '2'],
        ['B', '1', 'E', '2'],
        ['E', '1', 'B', '2'],
        ['C', '1', 'D', '2'],
        ['D', '1', 'C', '2'],
      ];
    } else if (numGroups == 8) {
      // 16 teams advancing
      return [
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
      final matchups = <List<String>>[];
      for (int i = 0; i < numGroups; i++) {
        final g1 = String.fromCharCode(65 + i);
        final g2 = String.fromCharCode(65 + (numGroups - 1 - i));
        matchups.add([g1, '1', g2, '2']);
      }
      return matchups;
    }
  }

  /// Check if all groups are completed (all matches finished)
  static bool areAllGroupsCompleted(List<Group> groups) {
    for (var group in groups) {
      for (var round in group.rounds) {
        for (var match in round.matches) {
          if (match.status != MatchStatus.finished &&
              match.status != MatchStatus.completed &&
              match.status != MatchStatus.cancelled) {
            return false; // Found an incomplete match
          }
        }
      }
    }
    return true; // All matches are completed
  }

  /// Get qualified teams summary for display
  static Map<String, List<Map<String, dynamic>>> getQualifiedTeamsSummary(
    List<Group> groups,
    int teamsAdvancePerGroup,
  ) {
    final Map<String, List<Map<String, dynamic>>> summary = {};

    for (var group in groups) {
      // Get all matches from all rounds in the group
      List<TeamMatch> allMatches = [];
      for (var round in group.rounds) {
        allMatches.addAll(round.matches);
      }

      // Calculate standings
      final standings = StandingsCalculator.calculateStandings(
        group.teams,
        allMatches,
      );

      // Sort standings
      standings.sort((a, b) {
        if (a.points != b.points) return b.points.compareTo(a.points);
        if (a.goalDifference != b.goalDifference) {
          return b.goalDifference.compareTo(a.goalDifference);
        }
        return b.gamesWon.compareTo(a.gamesWon);
      });

      // Get top N teams
      final qualifiedList = <Map<String, dynamic>>[];
      for (int i = 0; i < teamsAdvancePerGroup && i < standings.length; i++) {
        final standing = standings[i];
        final team = group.teams.firstWhere((t) => t.teamId == standing.teamId);

        qualifiedList.add({
          'position': i + 1,
          'team': team,
          'standing': standing,
        });
      }

      summary[group.groupName] = qualifiedList;
    }

    return summary;
  }
}
