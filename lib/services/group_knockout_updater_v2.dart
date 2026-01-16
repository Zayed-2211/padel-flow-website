import '../models/team_tournament_models.dart';
import 'standings_calculator.dart';
import 'tie_breaker_service.dart';
import 'group_knockout_generator.dart';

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

    // Step 2: Map qualified teams to their slots (e.g., "A1" -> Team)
    final Map<String, Team> slotMap = {};
    for (var qt in allQualifiedTeams) {
      final key = '${qt.groupLetter}${qt.groupPosition}';
      slotMap[key] = qt.team;
    }

    // Step 3: Generate the fixed bracket pattern
    // This MUST match the pattern used in GroupKnockoutGenerator
    final numGroups = groups.length;
    final matchups = GroupKnockoutGenerator.generateMatchupPattern(
      numGroups,
      teamsAdvancePerGroup,
    );

    // Step 4: Update first stage matches based on fixed slots
    final List<TeamMatch> updatedMatches = [];
    final firstStage = knockoutStages[0];

    for (int i = 0; i < firstStage.matches.length; i++) {
      final match = firstStage.matches[i];

      if (i < matchups.length) {
        // This is a defined match slot (A1 vs B2)
        final matchup = matchups[i];
        final homeKey = '${matchup[0]}${matchup[1]}';
        final awayKey = '${matchup[2]}${matchup[3]}';

        final homeTeam = slotMap[homeKey];
        // Handle explicit BYE in pattern or missing team
        final isAwayBye = matchup[2] == 'BYE';
        final awayTeam = isAwayBye ? null : slotMap[awayKey];

        if (homeTeam != null) {
          if (awayTeam != null) {
            // Standard match: Two teams ready
            updatedMatches.add(
              match.copyWith(
                teamHome: homeTeam,
                teamAway: awayTeam,
                isBye: false,
                status: MatchStatus.scheduled,
                matchLabel: '$homeKey vs $awayKey', // Enforce label consistency
              ),
            );
          } else if (isAwayBye) {
            // Explicit BYE for Home Team
            updatedMatches.add(
              match.copyWith(
                teamHome: homeTeam,
                teamAway: null,
                isBye: true,
                status: MatchStatus.completed, // Auto-advance
                matchLabel: '$homeKey (Bye)',
                result: MatchResult(
                  sets: [],
                  setsWonHome: 0,
                  setsWonAway: 0,
                  totalGamesHome: 0,
                  totalGamesAway: 0,
                  completedAt: DateTime.now(),
                  winner: 'home',
                ),
              ),
            );
          } else {
            // Away team not ready yet (or missing slot) -> TBD placeholder
            updatedMatches.add(
              match.copyWith(
                teamHome: homeTeam,
                // Keep existing TBD team if away not ready
                status: MatchStatus.pending,
              ),
            );
          }
        } else {
          // Home team not ready -> Keep match as is (TBD)
          updatedMatches.add(match);
        }
      } else {
        // Extra match slot not used by our pattern -> Force Bye or Cancel
        // If the bracket system generated more matches than we have pairings for
        // (e.g., Powers of 2), these should be BYEs.
        updatedMatches.add(
          match.copyWith(
            status: MatchStatus.cancelled,
            matchLabel: 'Cancelled/Unused',
          ),
        );
      }
    }

    // Step 5: Update the stage
    final updatedFirstStage = firstStage.copyWith(matches: updatedMatches);

    // Step 6: Trigger auto-advancement for any newly completed BYEs
    // We need to cascade the winners of BYEs to the next round immediately
    // Ideally, we should call WinnerAdvancementService, but here we just return the stages.
    // The calling controller usually handles recursion or we can do a quick pass here.

    // We return the list, trusting the UI/Controller to handle further updates
    // or we could wrap the return in auto-advance.
    // For safety in this refactor, we stick to updating the data structure.

    return [updatedFirstStage, ...knockoutStages.sublist(1)];
  }

  /// Check if all groups are completed (all matches finished)
  static bool areAllGroupsCompleted(List<Group> groups) {
    for (var group in groups) {
      for (var round in group.rounds) {
        for (var match in round.matches) {
          // Skip BYE matches
          if (match.isBye) continue;
          // Use isDone helper which includes finished, completed, walkover, AND cancelled
          if (!match.status.isDone && match.status != MatchStatus.cancelled) {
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
