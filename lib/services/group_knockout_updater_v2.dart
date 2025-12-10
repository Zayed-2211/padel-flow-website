import '../models/team_tournament_models.dart';
import 'standings_calculator.dart';
import 'tie_breaker_service.dart';

/// Enhanced service for updating knockout stages with qualified teams from groups
/// Handles BYE assignments for teams with best overall standings
class GroupKnockoutUpdaterV2 {
  /// Check if any group has unresolved ties that would affect qualification
  ///
  /// Returns a map of group names to tie-breaker analysis
  /// If any group needs tie-breakers, qualification should be blocked
  static Map<String, TieBreakerAnalysis> checkForTies(
    List<Group> groups,
    int teamsAdvancePerGroup,
  ) {
    final Map<String, TieBreakerAnalysis> tieAnalysis = {};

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
        if (a.setsWon != b.setsWon) return b.setsWon.compareTo(a.setsWon);
        return b.gamesWon.compareTo(a.gamesWon);
      });

      // Check for ties
      final analysis = TieBreakerService.analyzeTies(
        standings,
        teamsAdvancePerGroup,
      );

      if (analysis.needsTieBreaker) {
        tieAnalysis[group.groupName] = analysis;
      }
    }

    return tieAnalysis;
  }

  /// Update knockout stages with teams that qualified from groups
  ///
  /// This automatically:
  /// - Calculates overall standings across all groups
  /// - Assigns top teams to BYE positions
  /// - Fills remaining matches with qualified teams
  ///
  /// Args:
  ///   groups: List of groups with completed matches
  ///   knockoutStages: Current knockout stages with placeholder teams
  ///   teamsAdvancePerGroup: Number of teams advancing from each group
  ///
  /// Returns: Updated knockout stages with qualified teams and BYEs
  static List<Stage> updateKnockoutWithQualifiers(
    List<Group> groups,
    List<Stage> knockoutStages,
    int teamsAdvancePerGroup,
  ) {
    if (knockoutStages.isEmpty) return knockoutStages;

    // Step 1: Calculate standings for each group and collect all qualified teams
    final List<QualifiedTeam> allQualifiedTeams = [];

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

      // Sort by points, then sets won, then games won
      standings.sort((a, b) {
        if (a.points != b.points) return b.points.compareTo(a.points);
        if (a.setsWon != b.setsWon) return b.setsWon.compareTo(a.setsWon);
        return b.gamesWon.compareTo(a.gamesWon);
      });

      // Get top N teams from this group
      for (int i = 0; i < teamsAdvancePerGroup && i < standings.length; i++) {
        final standing = standings[i];
        final team = group.teams.firstWhere((t) => t.teamId == standing.teamId);

        allQualifiedTeams.add(
          QualifiedTeam(
            team: team,
            groupLetter: group.groupLetter,
            groupPosition: i + 1,
            standing: standing,
          ),
        );
      }
    }

    // Step 2: Sort all qualified teams by overall performance
    // This determines who gets BYEs
    allQualifiedTeams.sort((a, b) {
      // First by group position (winners before runners-up)
      if (a.groupPosition != b.groupPosition) {
        return a.groupPosition.compareTo(b.groupPosition);
      }
      // Then by points
      if (a.standing.points != b.standing.points) {
        return b.standing.points.compareTo(a.standing.points);
      }
      // Then by sets won
      if (a.standing.setsWon != b.standing.setsWon) {
        return b.standing.setsWon.compareTo(a.standing.setsWon);
      }
      // Finally by games won
      return b.standing.gamesWon.compareTo(a.standing.gamesWon);
    });

    // Step 3: Determine how many BYEs are needed
    final totalQualified = allQualifiedTeams.length;
    final firstStage = knockoutStages[0];
    final totalSlotsInFirstStage =
        firstStage.matches.length * 2; // Each match has 2 slots

    // BYEs = total slots - total qualified
    // For example: 16 slots, 12 qualified → 4 BYEs
    final numByes = totalSlotsInFirstStage - totalQualified;

    // Step 4: Assign top teams to BYE positions
    final List<QualifiedTeam> byeTeams = [];
    final List<QualifiedTeam> playingTeams = [];

    for (int i = 0; i < allQualifiedTeams.length; i++) {
      if (i < numByes) {
        byeTeams.add(allQualifiedTeams[i]);
      } else {
        playingTeams.add(allQualifiedTeams[i]);
      }
    }

    // Step 5: Create High vs Low pairings for playing teams
    // Top seed (index 0) plays bottom seed (last index)
    // 2nd seed plays 2nd-to-last, etc.
    final List<List<QualifiedTeam>> pairings = [];
    final halfCount = playingTeams.length ~/ 2;
    for (int i = 0; i < halfCount; i++) {
      final highSeed = playingTeams[i];
      final lowSeed = playingTeams[playingTeams.length - 1 - i];
      pairings.add([highSeed, lowSeed]);
    }

    // Step 6: Update first stage matches
    final updatedMatches = <TeamMatch>[];

    // Calculate how many actual matches (non-BYE) we need
    final numActualMatches = pairings.length;

    for (int i = 0; i < firstStage.matches.length; i++) {
      final match = firstStage.matches[i];

      if (i < numActualMatches) {
        // This is an actual match with High vs Low pairing
        final pairing = pairings[i];
        final team1 = pairing[0].team; // Higher seed
        final team2 = pairing[1].team; // Lower seed

        updatedMatches.add(
          match.copyWith(
            teamHome: team1, 
            teamAway: team2, 
            isBye: false,
            status: MatchStatus.scheduled,
          ),
        );
      } else {
        // This is a BYE match
        final byeIndex = i - numActualMatches;
        if (byeIndex < byeTeams.length) {
          updatedMatches.add(
            match.copyWith(
              teamHome: byeTeams[byeIndex].team,
              teamAway: null,
              isBye: true,
              status: MatchStatus.completed,
              result: MatchResult(
                sets: [],
                setsWonHome: 0,
                setsWonAway: 0,
                totalGamesHome: 0,
                totalGamesAway: 0,
                winner: 'home',
                completedAt: DateTime.now(),
              ),
            ),
          );
        } else {
          updatedMatches.add(match);
        }
      }
    }

    // Step 7: Create updated first stage
    final updatedFirstStage = firstStage.copyWith(matches: updatedMatches);

    // Return all stages with updated first stage
    return [updatedFirstStage, ...knockoutStages.sublist(1)];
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
        if (a.setsWon != b.setsWon) return b.setsWon.compareTo(a.setsWon);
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

/// Helper class to track qualified teams with their group info
class QualifiedTeam {
  final Team team;
  final String groupLetter;
  final int groupPosition; // 1 = winner, 2 = runner-up, etc.
  final Standing standing;

  QualifiedTeam({
    required this.team,
    required this.groupLetter,
    required this.groupPosition,
    required this.standing,
  });
}
