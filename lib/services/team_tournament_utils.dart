import 'dart:math';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import '../models/team_tournament_models.dart';

/// Utility functions for team tournaments
class TeamTournamentUtils {
  /// Generate unique 8-character tournament ID (uppercase)
  /// Format: uppercase alphanumeric (e.g., "A3B4C5D6")
  static String generateTournamentId() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random.secure();
    return List.generate(8, (index) => chars[random.nextInt(chars.length)]).join();
  }

  /// Hash password for editor access
  static String hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Verify password against hash
  static bool verifyPassword(String password, String hash) {
    return hashPassword(password) == hash;
  }

  /// Generate round-robin schedule using Circle Method
  /// Returns list of matches
  static List<TeamTournamentMatch> generateRoundRobinSchedule({
    required List<TeamTournamentTeam> teams,
    required List<TournamentLocation> locations,
    required bool isDoubleMode,
    DateTime? startDate,
  }) {
    final matches = <TeamTournamentMatch>[];
    int numTeams = teams.length;

    if (numTeams < 2) return matches;

    // STEP 1: Handle odd number of teams
    final addDummyTeam = numTeams % 2 == 1;
    if (addDummyTeam) {
      numTeams = numTeams + 1;
    }

    // STEP 2: Initialize schedule structure
    final numRounds = numTeams - 1;
    
    // STEP 3: Create rotation list (T1 is fixed, others rotate)
    final fixedTeam = teams[0];
    final rotatingTeams = <TeamTournamentTeam>[
      ...teams.sublist(1),
      if (addDummyTeam) _createByeTeam(),
    ];

    int matchNumber = 1;
    final baseDate = startDate ?? DateTime.now();

    // PHASE 1: Generate first half (rounds 1 to numRounds)
    // T1 plays at HOME in all these rounds
    for (int round = 0; round < numRounds; round++) {
      final roundNumber = round + 1;
      
      // Match 1: T1 vs first rotating team (T1 at home)
      final opponent = rotatingTeams[0];
      
      if (!_isByeTeam(opponent)) {
        final locationIndex = (matchNumber - 1) % locations.length;
        matches.add(TeamTournamentMatch(
          matchId: 'm$matchNumber',
          matchNumber: matchNumber,
          roundNumber: roundNumber,
          homeTeamId: fixedTeam.teamId,
          awayTeamId: opponent.teamId,
          matchType: 'first',
          locationId: locations[locationIndex].locationId,
          matchDate: baseDate.add(Duration(days: round * 7)),
          matchTime: '18:00',
          status: 'scheduled',
        ));
        matchNumber++;
      }

      // Match remaining teams from opposite ends of rotation list
      int leftPointer = 1;
      int rightPointer = rotatingTeams.length - 1;

      while (leftPointer < rightPointer) {
        final team1 = rotatingTeams[leftPointer];
        final team2 = rotatingTeams[rightPointer];

        // Check for dummy team (bye)
        if (!_isByeTeam(team1) && !_isByeTeam(team2)) {
          final locationIndex = (matchNumber - 1) % locations.length;
          matches.add(TeamTournamentMatch(
            matchId: 'm$matchNumber',
            matchNumber: matchNumber,
            roundNumber: roundNumber,
            homeTeamId: team1.teamId,
            awayTeamId: team2.teamId,
            matchType: 'first',
            locationId: locations[locationIndex].locationId,
            matchDate: baseDate.add(Duration(days: round * 7)),
            matchTime: '18:00',
            status: 'scheduled',
          ));
          matchNumber++;
        }

        leftPointer++;
        rightPointer--;
      }

      // ROTATION: Move last team to position 1 (clockwise rotation)
      final lastTeam = rotatingTeams.removeLast();
      rotatingTeams.insert(0, lastTeam);
    }

    // PHASE 2: Generate second half (rounds numRounds+1 to 2*numRounds)
    // Mirror first half with HOME/AWAY reversed
    if (isDoubleMode) {
      final firstHalfMatches = List<TeamTournamentMatch>.from(matches);
      
      for (int i = 0; i < firstHalfMatches.length; i++) {
        final originalMatch = firstHalfMatches[i];
        final newRoundNumber = numRounds + originalMatch.roundNumber;
        
        final locationIndex = (matchNumber - 1) % locations.length;
        matches.add(TeamTournamentMatch(
          matchId: 'm$matchNumber',
          matchNumber: matchNumber,
          roundNumber: newRoundNumber,
          homeTeamId: originalMatch.awayTeamId, // Swap home/away
          awayTeamId: originalMatch.homeTeamId,
          matchType: 'second',
          locationId: locations[locationIndex].locationId,
          matchDate: baseDate.add(Duration(days: (numRounds + originalMatch.roundNumber - 1) * 7)),
          matchTime: '18:00',
          status: 'scheduled',
        ));
        matchNumber++;
      }
    }

    return matches;
  }

  /// Create a bye team for odd number of teams
  static TeamTournamentTeam _createByeTeam() {
    return TeamTournamentTeam(
      teamId: 'bye',
      teamNumber: 0,
      teamName: 'BYE',
      player1Name: '',
      player2Name: '',
    );
  }

  /// Check if team is bye team
  static bool _isByeTeam(TeamTournamentTeam team) {
    return team.teamId == 'bye';
  }

  /// Calculate initial standings (all teams with zero stats)
  static List<TeamStanding> initializeStandings(
      List<TeamTournamentTeam> teams) {
    return teams
        .asMap()
        .entries
        .map((entry) => TeamStanding(
              teamId: entry.value.teamId,
              position: entry.key + 1,
            ))
        .toList();
  }

  /// Validate set score
  static bool isValidSetScore(int homeScore, int awayScore) {
    // Standard win: 6-0 to 6-4
    if ((homeScore == 6 && awayScore <= 4) ||
        (awayScore == 6 && homeScore <= 4)) {
      return true;
    }

    // Deuce win: 7-5
    if ((homeScore == 7 && awayScore == 5) ||
        (awayScore == 7 && homeScore == 5)) {
      return true;
    }

    // Tiebreak: 7-6
    if ((homeScore == 7 && awayScore == 6) ||
        (awayScore == 7 && homeScore == 6)) {
      return true;
    }

    return false;
  }

  /// Get match winner from set scores
  /// Returns 'home', 'away', or null if not complete
  static String? getMatchWinner(SetScore? set1, SetScore? set2, SetScore? set3) {
    if (set1 == null || set2 == null) return null;

    int homeSets = 0;
    int awaySets = 0;

    if (set1.home > set1.away) {
      homeSets++;
    } else {
      awaySets++;
    }

    if (set2.home > set2.away) {
      homeSets++;
    } else {
      awaySets++;
    }

    if (set3 != null && !set3.isEmpty) {
      if (set3.home > set3.away) {
        homeSets++;
      } else {
        awaySets++;
      }
    }

    if (homeSets >= 2) return 'home';
    if (awaySets >= 2) return 'away';
    return null; // Not complete
  }

  /// Calculate total games from set score
  static int getTotalGames(SetScore? set) {
    if (set == null) return 0;
    return set.home + set.away;
  }

  /// Recalculate standings from matches
  static List<TeamStanding> recalculateStandings(
    List<TeamTournamentMatch> matches,
    List<TeamTournamentTeam> teams,
    int pointsForWin,
    int pointsForDraw,
    int pointsForLoss,
  ) {
    // Initialize standings map
    final standingsMap = <String, _StandingData>{};
    for (var team in teams) {
      standingsMap[team.teamId] = _StandingData(teamId: team.teamId);
    }

    // Process completed matches
    for (var match in matches) {
      if (match.status != 'completed' || match.winnerTeamId == null) continue;

      final homeData = standingsMap[match.homeTeamId]!;
      final awayData = standingsMap[match.awayTeamId]!;

      // Update matches played
      homeData.matchesPlayed++;
      awayData.matchesPlayed++;

      // Calculate sets and games
      final homeSets = match.setsWon?['home'] ?? 0;
      final awaySets = match.setsWon?['away'] ?? 0;

      homeData.setsWon += homeSets;
      homeData.setsLost += awaySets;
      awayData.setsWon += awaySets;
      awayData.setsLost += homeSets;

      // Calculate games from all sets
      if (match.set1 != null) {
        homeData.gamesWon += match.set1!.home;
        homeData.gamesLost += match.set1!.away;
        awayData.gamesWon += match.set1!.away;
        awayData.gamesLost += match.set1!.home;
      }
      if (match.set2 != null) {
        homeData.gamesWon += match.set2!.home;
        homeData.gamesLost += match.set2!.away;
        awayData.gamesWon += match.set2!.away;
        awayData.gamesLost += match.set2!.home;
      }
      if (match.set3 != null && !match.set3!.isEmpty) {
        homeData.gamesWon += match.set3!.home;
        homeData.gamesLost += match.set3!.away;
        awayData.gamesWon += match.set3!.away;
        awayData.gamesLost += match.set3!.home;
      }

      // Determine winner and update stats
      if (match.winnerTeamId == match.homeTeamId) {
        homeData.matchesWon++;
        homeData.points += pointsForWin;
        homeData.form.add('W');
        awayData.matchesLost++;
        awayData.points += pointsForLoss;
        awayData.form.add('L');
      } else {
        awayData.matchesWon++;
        awayData.points += pointsForWin;
        awayData.form.add('W');
        homeData.matchesLost++;
        homeData.points += pointsForLoss;
        homeData.form.add('L');
      }
    }

    // Convert to list and sort
    final standings = standingsMap.values.map((data) {
      // Keep only last 5 form results
      final form = data.form.length > 5
          ? data.form.sublist(data.form.length - 5)
          : data.form;

      return TeamStanding(
        teamId: data.teamId,
        position: 0, // Will be set after sorting
        matchesPlayed: data.matchesPlayed,
        matchesWon: data.matchesWon,
        matchesDrawn: data.matchesDrawn,
        matchesLost: data.matchesLost,
        setsWon: data.setsWon,
        setsLost: data.setsLost,
        setDifference: data.setsWon - data.setsLost,
        gamesWon: data.gamesWon,
        gamesLost: data.gamesLost,
        gameDifference: data.gamesWon - data.gamesLost,
        points: data.points,
        form: form,
      );
    }).toList();

    // Sort by: Points DESC → Set Diff DESC → Game Diff DESC → Games Won DESC
    standings.sort((a, b) {
      if (a.points != b.points) return b.points.compareTo(a.points);
      if (a.setDifference != b.setDifference) {
        return b.setDifference.compareTo(a.setDifference);
      }
      if (a.gameDifference != b.gameDifference) {
        return b.gameDifference.compareTo(a.gameDifference);
      }
      return b.gamesWon.compareTo(a.gamesWon);
    });

    // Assign positions
    for (int i = 0; i < standings.length; i++) {
      standings[i] = TeamStanding(
        teamId: standings[i].teamId,
        position: i + 1,
        matchesPlayed: standings[i].matchesPlayed,
        matchesWon: standings[i].matchesWon,
        matchesDrawn: standings[i].matchesDrawn,
        matchesLost: standings[i].matchesLost,
        setsWon: standings[i].setsWon,
        setsLost: standings[i].setsLost,
        setDifference: standings[i].setDifference,
        gamesWon: standings[i].gamesWon,
        gamesLost: standings[i].gamesLost,
        gameDifference: standings[i].gameDifference,
        points: standings[i].points,
        form: standings[i].form,
      );
    }

    return standings;
  }
}

/// Helper class for standings calculation
class _StandingData {
  final String teamId;
  int matchesPlayed = 0;
  int matchesWon = 0;
  int matchesDrawn = 0;
  int matchesLost = 0;
  int setsWon = 0;
  int setsLost = 0;
  int gamesWon = 0;
  int gamesLost = 0;
  int points = 0;
  List<String> form = [];

  _StandingData({required this.teamId});
}
