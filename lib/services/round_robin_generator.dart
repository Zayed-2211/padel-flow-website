import '../models/team_tournament_models.dart';

/// Service for generating round robin tournament schedules
class RoundRobinGenerator {
  /// Generate round robin schedule using the circle method algorithm
  ///
  /// Args:
  ///   teams: List of teams to schedule
  ///   doubleRound: If true, generates home & away matches
  ///
  /// Returns: List of rounds with matches
  static List<Round> generateRoundRobin(
    List<Team> teams, {
    bool doubleRound = false,
  }) {
    if (teams.length < 3) {
      throw ArgumentError('Round robin requires minimum 3 teams');
    }

    List<Team> workingTeams = List.from(teams);
    int numTeams = workingTeams.length;

    // Handle odd number of teams - add BYE
    Team? byeTeam;
    if (numTeams % 2 != 0) {
      byeTeam = Team(teamId: -1, teamName: 'BYE', player1: '', player2: '');
      workingTeams.add(byeTeam);
      numTeams++;
    }

    final numRounds = numTeams - 1;
    final matchesPerRound = numTeams ~/ 2;

    // Create initial team arrangement
    // Team at index 0 stays fixed, others rotate
    final fixedTeam = workingTeams[0];
    List<Team> rotatingTeams = workingTeams.sublist(1);

    final List<Round> rounds = [];
    int matchIdCounter = 1;

    // Generate first half (home matches)
    for (int roundNum = 1; roundNum <= numRounds; roundNum++) {
      final List<TeamMatch> roundMatches = [];

      // Fixed team plays with last rotating team
      final teamHome = fixedTeam;
      final teamAway = rotatingTeams.last;

      if (teamHome.teamId != -1 && teamAway.teamId != -1) {
        final match = TeamMatch(
          matchId: matchIdCounter++,
          roundNumber: roundNum,
          teamHome: teamHome,
          teamAway: teamAway,
          isBye: false,
          status: MatchStatus.tbd,
          matchLabel: 'Round $roundNum - Match 1',
          phase: 'first_half',
        );
        roundMatches.add(match);
      }

      // Pair up remaining teams
      for (int i = 0; i < rotatingTeams.length ~/ 2; i++) {
        final teamHome = rotatingTeams[i];
        final teamAway = rotatingTeams[rotatingTeams.length - 2 - i];

        if (teamHome.teamId != -1 && teamAway.teamId != -1) {
          final match = TeamMatch(
            matchId: matchIdCounter++,
            roundNumber: roundNum,
            teamHome: teamHome,
            teamAway: teamAway,
            isBye: false,
            status: MatchStatus.tbd,
            matchLabel: 'Round $roundNum - Match ${roundMatches.length + 1}',
            phase: 'first_half',
          );
          roundMatches.add(match);
        }
      }

      rounds.add(
        Round(
          roundNumber: roundNum,
          roundName: 'Round $roundNum',
          phase: 'first_half',
          matches: roundMatches,
        ),
      );

      // Rotate teams clockwise
      rotatingTeams =
          [rotatingTeams.last] +
          rotatingTeams.sublist(0, rotatingTeams.length - 1);
    }

    // If double round robin, generate second half (away matches)
    if (doubleRound) {
      final firstHalfRounds = rounds.length;

      for (
        int originalRoundNum = 1;
        originalRoundNum <= numRounds;
        originalRoundNum++
      ) {
        final List<TeamMatch> roundMatches = [];
        final originalRound = rounds[originalRoundNum - 1];

        // Reverse home/away for all matches
        for (final originalMatch in originalRound.matches) {
          final reversedMatch = TeamMatch(
            matchId: matchIdCounter++,
            roundNumber: firstHalfRounds + originalRoundNum,
            teamHome: originalMatch.teamAway!, // Reversed
            teamAway: originalMatch.teamHome, // Reversed
            isBye: false,
            status: MatchStatus.tbd,
            matchLabel:
                'Round ${firstHalfRounds + originalRoundNum} - Match ${roundMatches.length + 1}',
            phase: 'second_half',
            reverseOf: originalMatch.matchId,
          );
          roundMatches.add(reversedMatch);
        }

        rounds.add(
          Round(
            roundNumber: firstHalfRounds + originalRoundNum,
            roundName: 'Round ${firstHalfRounds + originalRoundNum}',
            phase: 'second_half',
            matches: roundMatches,
          ),
        );
      }
    }

    return rounds;
  }

  /// Get total number of matches for a round robin tournament
  static int getTotalMatches(int numTeams, bool doubleRound) {
    if (numTeams < 2) return 0;

    // Formula: n(n-1)/2 for single round robin
    int singleRoundMatches = (numTeams * (numTeams - 1)) ~/ 2;
    return doubleRound ? singleRoundMatches * 2 : singleRoundMatches;
  }

  /// Get total number of rounds for a round robin tournament
  static int getTotalRounds(int numTeams, bool doubleRound) {
    if (numTeams < 2) return 0;

    // If odd number of teams, add 1 for BYE
    int adjustedTeams = numTeams % 2 == 0 ? numTeams : numTeams + 1;
    int rounds = adjustedTeams - 1;
    return doubleRound ? rounds * 2 : rounds;
  }
}
