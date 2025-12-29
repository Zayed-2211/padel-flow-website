import '../models/team_tournament_models.dart';
import 'winner_advancement_service.dart';

/// Service for detecting and handling tie-breakers in group stages
class TieBreakerService {
  /// Check if two teams are tied in all criteria
  static bool areTeamsTied(Standing team1, Standing team2) {
    return team1.points == team2.points &&
        team1.setsWon == team2.setsWon &&
        team1.gamesWon == team2.gamesWon;
  }

  /// Analyze if tie-breakers are needed for group qualification
  ///
  /// Tie-breakers are needed when:
  /// - 3-way tie: 1st = 2nd = 3rd (all three tied)
  /// - 2-way tie: 2nd = 3rd (affects qualification)
  ///
  /// Tie-breakers are NOT needed when:
  /// - 2-way tie: 1st = 2nd (both qualify anyway)
  /// - 2-way tie: 3rd = 4th (neither qualifies anyway)
  static TieBreakerAnalysis analyzeTies(
    List<Standing> standings,
    int teamsAdvance,
  ) {
    if (standings.length < teamsAdvance + 1) {
      return TieBreakerAnalysis(needsTieBreaker: false);
    }

    // Sort standings using consistent order: Points → Sets Won → Games Won → Team Name
    final sorted = List<Standing>.from(standings);
    sorted.sort((a, b) {
      if (a.points != b.points) return b.points.compareTo(a.points);
      if (a.setsWon != b.setsWon) return b.setsWon.compareTo(a.setsWon);
      if (a.gamesWon != b.gamesWon) return b.gamesWon.compareTo(a.gamesWon);
      return a.teamName.compareTo(b.teamName);
    });

    // Check for 3-way tie (1st = 2nd = 3rd)
    if (sorted.length >= 3) {
      if (areTeamsTied(sorted[0], sorted[1]) &&
          areTeamsTied(sorted[1], sorted[2])) {
        return TieBreakerAnalysis(
          needsTieBreaker: true,
          tieType: TieType.threeWay,
          tiedTeams: [sorted[0], sorted[1], sorted[2]],
        );
      }
    }

    // Check for 2-way tie (2nd = 3rd)
    // Only matters if it affects qualification
    if (sorted.length >= 3 && teamsAdvance >= 2) {
      if (areTeamsTied(sorted[1], sorted[2])) {
        return TieBreakerAnalysis(
          needsTieBreaker: true,
          tieType: TieType.twoWay,
          tiedTeams: [sorted[1], sorted[2]],
        );
      }
    }

    // No tie-breakers needed
    return TieBreakerAnalysis(needsTieBreaker: false);
  }

  /// Generate tie-breaker matches
  ///
  /// For 3-way tie: Generate 3 matches (A vs B, B vs C, C vs A)
  /// For 2-way tie: Generate 1 match (A vs B)
  ///
  /// Tie-breaker format:
  /// - Single set only
  /// - Single game only
  /// - Best of 3 points
  /// - Must win by 2 points
  static List<TeamMatch> generateTieBreakerMatches(
    List<Standing> tiedTeams,
    String groupName,
    int startingMatchId,
  ) {
    final matches = <TeamMatch>[];

    if (tiedTeams.length == 3) {
      // 3-way tie: Generate 3 matches (round-robin between tied teams)
      final team1 = tiedTeams[0];
      final team2 = tiedTeams[1];
      final team3 = tiedTeams[2];

      matches.add(
        _createTieBreakerMatch(team1, team2, groupName, startingMatchId, 1),
      );
      matches.add(
        _createTieBreakerMatch(team2, team3, groupName, startingMatchId + 1, 2),
      );
      matches.add(
        _createTieBreakerMatch(team3, team1, groupName, startingMatchId + 2, 3),
      );
    } else if (tiedTeams.length == 2) {
      // 2-way tie: Generate 1 match
      matches.add(
        _createTieBreakerMatch(
          tiedTeams[0],
          tiedTeams[1],
          groupName,
          startingMatchId,
          1,
        ),
      );
    }

    return matches;
  }

  /// Create a single tie-breaker match
  static TeamMatch _createTieBreakerMatch(
    Standing team1,
    Standing team2,
    String groupName,
    int matchId,
    int matchNumber,
  ) {
    // Find the actual team objects
    // Note: We need to pass the actual Team objects, not just standings
    // This will be handled by the caller

    return TeamMatch(
      matchId: matchId,
      matchLabel: 'Tie-Breaker $matchNumber',
      groupName: groupName,
      teamHome: Team(
        teamId: team1.teamId,
        teamName: team1.teamName,
        player1: '', // Will be filled from actual team
        player2: '',
      ),
      teamAway: Team(
        teamId: team2.teamId,
        teamName: team2.teamName,
        player1: '',
        player2: '',
      ),
      status: MatchStatus.tbd,
      isBye: false,
      phase: 'tie-breaker', // Special marker
    );
  }

  /// Check if all tie-breaker matches are completed
  static bool areTieBreakersCompleted(List<TeamMatch> tieBreakerMatches) {
    return tieBreakerMatches.every(
      (m) =>
          m.status == MatchStatus.finished || m.status == MatchStatus.completed,
    );
  }

  /// Recalculate standings including tie-breaker results
  ///
  /// Tie-breaker matches add:
  /// - 3 points for win
  /// - Sets won/lost
  /// - Games won/lost
  static List<Standing> recalculateWithTieBreakers(
    List<Standing> originalStandings,
    List<TeamMatch> tieBreakerMatches,
  ) {
    // Create maps for tie-breaker stats
    final tieBreakerPoints = <int, int>{};
    final tieBreakerSets = <int, int>{};
    final tieBreakerGames = <int, int>{};
    final tieBreakerSetsLost = <int, int>{};
    final tieBreakerGamesLost = <int, int>{};

    for (var match in tieBreakerMatches) {
      if (match.result == null) continue;

      final winner = WinnerAdvancementService.getWinner(match);
      if (winner != null) {
        tieBreakerPoints[winner.teamId] =
            (tieBreakerPoints[winner.teamId] ?? 0) + 3;
      }

      // Add sets and games for both teams
      for (var set in match.result!.sets) {
        // Home team
        tieBreakerSets[match.teamHome.teamId] =
            (tieBreakerSets[match.teamHome.teamId] ?? 0) +
            (set.gamesHome > set.gamesAway ? 1 : 0);
        tieBreakerSetsLost[match.teamHome.teamId] =
            (tieBreakerSetsLost[match.teamHome.teamId] ?? 0) +
            (set.gamesAway > set.gamesHome ? 1 : 0);
        tieBreakerGames[match.teamHome.teamId] =
            (tieBreakerGames[match.teamHome.teamId] ?? 0) + set.gamesHome;
        tieBreakerGamesLost[match.teamHome.teamId] =
            (tieBreakerGamesLost[match.teamHome.teamId] ?? 0) + set.gamesAway;

        // Away team
        if (match.teamAway != null) {
          tieBreakerSets[match.teamAway!.teamId] =
              (tieBreakerSets[match.teamAway!.teamId] ?? 0) +
              (set.gamesAway > set.gamesHome ? 1 : 0);
          tieBreakerSetsLost[match.teamAway!.teamId] =
              (tieBreakerSetsLost[match.teamAway!.teamId] ?? 0) +
              (set.gamesHome > set.gamesAway ? 1 : 0);
          tieBreakerGames[match.teamAway!.teamId] =
              (tieBreakerGames[match.teamAway!.teamId] ?? 0) + set.gamesAway;
          tieBreakerGamesLost[match.teamAway!.teamId] =
              (tieBreakerGamesLost[match.teamAway!.teamId] ?? 0) +
              set.gamesHome;
        }
      }
    }

    // Update standings with tie-breaker results
    final updatedStandings =
        originalStandings.map((standing) {
          final additionalPoints = tieBreakerPoints[standing.teamId] ?? 0;
          final additionalSets = tieBreakerSets[standing.teamId] ?? 0;
          final additionalSetsLost = tieBreakerSetsLost[standing.teamId] ?? 0;
          final additionalGames = tieBreakerGames[standing.teamId] ?? 0;
          final additionalGamesLost = tieBreakerGamesLost[standing.teamId] ?? 0;

          return Standing(
            teamId: standing.teamId,
            teamName: standing.teamName,
            rank: standing.rank,
            matchesPlayed: standing.matchesPlayed,
            matchesWon: standing.matchesWon,
            matchesDrawn: standing.matchesDrawn,
            matchesLost: standing.matchesLost,
            matchesCancelled: standing.matchesCancelled,
            setsWon: standing.setsWon + additionalSets,
            setsLost: standing.setsLost + additionalSetsLost,
            gamesWon: standing.gamesWon + additionalGames,
            gamesLost: standing.gamesLost + additionalGamesLost,
            goalDifference:
                (standing.setsWon + additionalSets) -
                (standing.setsLost + additionalSetsLost),
            points: standing.points + additionalPoints,
          );
        }).toList();

    // Sort updated standings using consistent order: Points → Sets Won → Games Won → Team Name
    updatedStandings.sort((a, b) {
      if (a.points != b.points) return b.points.compareTo(a.points);
      if (a.setsWon != b.setsWon) return b.setsWon.compareTo(a.setsWon);
      if (a.gamesWon != b.gamesWon) return b.gamesWon.compareTo(a.gamesWon);
      return a.teamName.compareTo(b.teamName);
    });

    return updatedStandings;
  }

  /// Get qualified teams summary for display
  static Map<String, dynamic> getQualifiedTeamsSummary(
    List<Standing> standings,
    int teamsAdvance,
  ) {
    final sorted = List<Standing>.from(standings);
    sorted.sort((a, b) {
      if (a.points != b.points) return b.points.compareTo(a.points);
      if (a.setsWon != b.setsWon) return b.setsWon.compareTo(a.setsWon);
      if (a.gamesWon != b.gamesWon) return b.gamesWon.compareTo(a.gamesWon);
      return a.teamName.compareTo(b.teamName);
    });

    return {
      'qualified': sorted.take(teamsAdvance).toList(),
      'eliminated': sorted.skip(teamsAdvance).toList(),
    };
  }
}

/// Type of tie detected
enum TieType { twoWay, threeWay }

/// Result of tie analysis
class TieBreakerAnalysis {
  final bool needsTieBreaker;
  final TieType? tieType;
  final List<Standing>? tiedTeams;

  TieBreakerAnalysis({
    required this.needsTieBreaker,
    this.tieType,
    this.tiedTeams,
  });
}
