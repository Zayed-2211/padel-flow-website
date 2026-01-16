import 'dart:math' as math;
import '../models/team_tournament_models.dart';

/// Service for generating knockout (single elimination) tournament brackets
class KnockoutGenerator {
  /// Generate knockout bracket using standard seeding
  ///
  /// Args:
  ///   teams: List of teams to schedule
  ///   seeded: If true, use proper seeding (1v16, 8v9, etc.)
  ///
  /// Returns: List of stages with matches
  static List<Stage> generateKnockoutBracket(
    List<Team> teams, {
    bool seeded = true,
  }) {
    if (teams.length < 2) {
      throw ArgumentError('Knockout requires minimum 2 teams');
    }

    final numTeams = teams.length;

    // Calculate bracket size (next power of 2)
    final bracketSize =
        math.pow(2, (math.log(numTeams) / math.log(2)).ceil()).toInt();
    final numByes = bracketSize - numTeams;

    // Seed teams
    List<Team?> seededTeams;
    if (seeded) {
      seededTeams = _seedTeams(teams, bracketSize);
    } else {
      seededTeams = List<Team?>.from(teams);
      // Add nulls for byes
      seededTeams.addAll(List<Team?>.filled(numByes, null));
    }

    // Calculate number of stages
    final numStages = (math.log(bracketSize) / math.log(2)).toInt();
    final stageNames = _getStageNames(numStages);

    // Generate bracket from first stage to final
    final List<Stage> stages = [];
    int matchIdCounter = 1;

    // Stage 1: Initial matches (with potential byes)
    final List<TeamMatch> stage1Matches = [];

    for (int i = 0; i < seededTeams.length; i += 2) {
      final team1 = seededTeams[i];
      final team2 = seededTeams[i + 1];

      // Skip if both are null
      if (team1 == null && team2 == null) continue;

      // Handle bye (one team is null)
      if (team1 == null || team2 == null) {
        final advancingTeam = team1 ?? team2;
        final byeMatch = TeamMatch(
          matchId: matchIdCounter++,
          stage: stageNames[0],
          teamHome: advancingTeam!,
          teamAway: null,
          isBye: true,
          status: MatchStatus.completed,
          matchLabel: '${stageNames[0]} - Match ${stage1Matches.length + 1}',
          result: MatchResult(
            sets: [],
            setsWonHome: 0,
            setsWonAway: 0,
            totalGamesHome: 0,
            totalGamesAway: 0,
            winner: 'home',
            completedAt: DateTime.now(),
          ),
        );
        stage1Matches.add(byeMatch);
      } else {
        // Normal match
        final match = TeamMatch(
          matchId: matchIdCounter++,
          stage: stageNames[0],
          teamHome: team1,
          teamAway: team2,
          isBye: false,
          status: MatchStatus.tbd,
          matchLabel: '${stageNames[0]} - Match ${stage1Matches.length + 1}',
        );
        stage1Matches.add(match);
      }
    }

    stages.add(
      Stage(
        stageNumber: 1,
        stageName: stageNames[0],
        matches: stage1Matches,
        status: RoundStatus.tbd,
      ),
    );

    // Generate subsequent stages
    List<TeamMatch> previousStageMatches = stage1Matches;

    for (int stageNum = 2; stageNum <= numStages; stageNum++) {
      final List<TeamMatch> currentStageMatches = [];

      // Pair up winners from previous stage
      for (int i = 0; i < previousStageMatches.length; i += 2) {
        var match1 = previousStageMatches[i];
        var match2 = previousStageMatches[i + 1];

        // Create placeholder team for TBD
        final tbdTeam = Team(
          teamId: -1000 - matchIdCounter,
          teamName: 'Waiting...',
          player1: '',
          player2: '',
        );

        // If match is a bye, use the winner, otherwise use placeholder
        final homeTeam = match1.isBye ? match1.teamHome : tbdTeam;
        final awayTeam = match2.isBye ? match2.teamHome : tbdTeam;

        final newMatch = TeamMatch(
          matchId: matchIdCounter,
          stage: stageNames[stageNum - 1],
          teamHome: homeTeam,
          teamAway: awayTeam,
          isBye: false,
          status:
              (match1.isBye && match2.isBye)
                  ? MatchStatus.tbd
                  : MatchStatus.pending,
          matchLabel:
              '${stageNames[stageNum - 1]} - Match ${currentStageMatches.length + 1}',
          dependsOn: [match1.matchId, match2.matchId],
        );

        // Set feeds_into for previous matches
        match1 = match1.copyWith(feedsIntoMatch: matchIdCounter);
        match2 = match2.copyWith(feedsIntoMatch: matchIdCounter);
        previousStageMatches[i] = match1;
        previousStageMatches[i + 1] = match2;

        currentStageMatches.add(newMatch);
        matchIdCounter++;
      }

      stages.add(
        Stage(
          stageNumber: stageNum,
          stageName: stageNames[stageNum - 1],
          matches: currentStageMatches,
          status: RoundStatus.tbd,
        ),
      );

      previousStageMatches = currentStageMatches;
    }

    // Add third place match to the Final stage
    if (stages.isNotEmpty && stages.length >= 2) {
      final finalStage = stages.last; // Final is LAST in list
      final semiFinalStage =
          stages[stages.length - 2]; // Semi-finals is second to last

      // Create third place match
      final thirdPlaceMatch = TeamMatch(
        matchId: matchIdCounter,
        matchLabel: 'Third Place Match',
        stage: finalStage.stageName,
        teamHome: Team(
          teamId: -1000 - matchIdCounter,
          teamName: 'Semi-Final Loser 1',
          player1: '',
          player2: '',
        ),
        teamAway: Team(
          teamId: -1001 - matchIdCounter,
          teamName: 'Semi-Final Loser 2',
          player1: '',
          player2: '',
        ),
        status: MatchStatus.tbd,
        isBye: false,
        isThirdPlaceMatch: true,
        // Depends on semi-final matches (losers)
        dependsOn: semiFinalStage.matches.map((m) => m.matchId).toList(),
      );

      // Add third place match to final stage
      final updatedFinalMatches = [...finalStage.matches, thirdPlaceMatch];
      final updatedFinalStage = Stage(
        stageNumber: finalStage.stageNumber,
        stageName: finalStage.stageName,
        matches: updatedFinalMatches,
        status: finalStage.status,
        scheduledDate: finalStage.scheduledDate,
        scheduledTime: finalStage.scheduledTime,
      );

      // Replace final stage with updated one
      stages[stages.length - 1] = updatedFinalStage;
    }

    return stages;
  }

  /// Seed teams properly for fair bracket
  /// Standard seeding pattern: 1v16, 8v9, 4v13, 5v12, 2v15, 7v10, 3v14, 6v11
  static List<Team?> _seedTeams(List<Team> teams, int bracketSize) {
    // Sort teams by seed rank (or team ID if no seed rank)
    final sortedTeams = List<Team>.from(teams);
    sortedTeams.sort((a, b) {
      final aSeed = a.seedRank ?? a.teamId;
      final bSeed = b.seedRank ?? b.teamId;
      return aSeed.compareTo(bSeed);
    });

    // Add nulls for byes
    final numByes = bracketSize - teams.length;
    final seededList = List<Team?>.from(sortedTeams);
    seededList.addAll(List<Team?>.filled(numByes, null));

    // Apply standard bracket seeding
    final bracket = List<Team?>.filled(bracketSize, null);
    final order = _generateSeedingOrder(bracketSize);

    for (int i = 0; i < order.length; i++) {
      bracket[i] = seededList[order[i]];
    }

    return bracket;
  }

  /// Generate proper seeding order for any power of 2 bracket size
  static List<int> _generateSeedingOrder(int bracketSize) {
    if (bracketSize == 2) {
      return [0, 1];
    }

    final smaller = _generateSeedingOrder(bracketSize ~/ 2);
    final result = <int>[];
    for (final seed in smaller) {
      result.add(seed);
      result.add(bracketSize - 1 - seed);
    }
    return result;
  }

  /// Get proper stage names based on number of stages
  static List<String> _getStageNames(int numStages) {
    if (numStages == 1) {
      return ['Final'];
    } else if (numStages == 2) {
      return ['Semi-Finals', 'Final'];
    } else if (numStages == 3) {
      return ['Quarter-Finals', 'Semi-Finals', 'Final'];
    } else if (numStages == 4) {
      return ['Round of 16', 'Quarter-Finals', 'Semi-Finals', 'Final'];
    } else if (numStages == 5) {
      return [
        'Round of 32',
        'Round of 16',
        'Quarter-Finals',
        'Semi-Finals',
        'Final',
      ];
    } else {
      // For larger brackets
      final names = <String>[];
      for (int i = 0; i < numStages - 3; i++) {
        final roundSize = math.pow(2, numStages - i).toInt();
        names.add('Round of $roundSize');
      }
      names.addAll(['Quarter-Finals', 'Semi-Finals', 'Final']);
      return names;
    }
  }

  /// Advance winner to next match after a match is completed
  ///
  /// Returns: Updated next match, or null if this was the final
  static TeamMatch? advanceWinnerToNextMatch(
    TeamMatch completedMatch,
    List<Stage> allStages,
  ) {
    if (completedMatch.status != MatchStatus.completed ||
        completedMatch.result == null) {
      throw ArgumentError('Match must be completed with result');
    }

    final nextMatchId = completedMatch.feedsIntoMatch;
    if (nextMatchId == null) {
      // This is the final - no next match
      return null;
    }

    // Find next match
    TeamMatch? nextMatch;
    for (final stage in allStages) {
      for (int i = 0; i < stage.matches.length; i++) {
        if (stage.matches[i].matchId == nextMatchId) {
          nextMatch = stage.matches[i];
          break;
        }
      }
      if (nextMatch != null) break;
    }

    if (nextMatch == null) {
      throw ArgumentError('Next match $nextMatchId not found');
    }

    // Determine winner team
    final winnerTeam =
        completedMatch.result!.winner == 'home'
            ? completedMatch.teamHome
            : completedMatch.teamAway;

    // Determine which slot this winner fills
    final dependsOn = nextMatch.dependsOn ?? [];
    final slotIndex = dependsOn.indexOf(completedMatch.matchId);

    TeamMatch updatedMatch;
    if (slotIndex == 0) {
      updatedMatch = nextMatch.copyWith(teamHome: winnerTeam);
    } else {
      updatedMatch = nextMatch.copyWith(teamAway: winnerTeam);
    }

    // Check if away team is now set (teamHome is always non-null)
    if (updatedMatch.teamAway != null) {
      updatedMatch = updatedMatch.copyWith(status: MatchStatus.scheduled);
    }


    return updatedMatch;
  }

  /// Get total number of matches for a knockout tournament
  /// Includes the third-place match for tournaments with 4+ teams
  static int getTotalMatches(int numTeams) {
    if (numTeams < 2) return 0;
    // Standard single elimination: n-1 matches
    // Plus 1 for third-place match (generated for 4+ teams)
    final standardMatches = numTeams - 1;
    final hasThirdPlaceMatch = numTeams >= 4;
    return hasThirdPlaceMatch ? standardMatches + 1 : standardMatches;
  }


  /// Get total number of stages for a knockout tournament
  static int getTotalStages(int numTeams) {
    if (numTeams < 2) return 0;
    final bracketSize =
        math.pow(2, (math.log(numTeams) / math.log(2)).ceil()).toInt();
    return (math.log(bracketSize) / math.log(2)).toInt();
  }
}
