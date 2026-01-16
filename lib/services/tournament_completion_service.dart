import '../models/team_tournament_models.dart';

/// Service for handling tournament completion logic
class TournamentCompletionService {
  /// Check if all matches in the tournament are completed
  static bool areAllMatchesCompleted(TeamTournamentState tournament) {
    switch (tournament.tournamentType) {
      case TeamTournamentType.roundRobin:
        return _areRoundRobinMatchesCompleted(tournament);
      case TeamTournamentType.knockout:
        return _areKnockoutMatchesCompleted(tournament);
      case TeamTournamentType.groupKnockout:
        return _areGroupKnockoutMatchesCompleted(tournament);
    }
  }

  static bool _areRoundRobinMatchesCompleted(TeamTournamentState tournament) {
    if (tournament.rounds == null || tournament.rounds!.isEmpty) {
      return false;
    }

    for (final round in tournament.rounds!) {
      for (final match in round.matches) {
        if (match.isBye) continue;
        if (!match.status.isDone) return false;
      }
    }
    return true;
  }

  static bool _areKnockoutMatchesCompleted(TeamTournamentState tournament) {
    if (tournament.stages == null || tournament.stages!.isEmpty) {
      return false;
    }

    for (final stage in tournament.stages!) {
      for (final match in stage.matches) {
        if (match.isBye) continue;
        if (!match.status.isDone) return false;
      }
    }
    return true;
  }

  static bool _areGroupKnockoutMatchesCompleted(
    TeamTournamentState tournament,
  ) {
    // Check groups
    if (tournament.groups != null) {
      for (final group in tournament.groups!) {
        for (final round in group.rounds) {
          for (final match in round.matches) {
            if (match.isBye) continue;
            if (!match.status.isDone) return false;
          }
        }
      }
    }

    // Check knockout stages
    if (tournament.stages != null) {
      for (final stage in tournament.stages!) {
        for (final match in stage.matches) {
          if (match.isBye) continue;
          // Skip matches with TBD teams (not yet qualified)
          if (match.teamAway == null) continue;
          if (!match.status.isDone) return false;
        }
      }
    }

    return true;
  }

  /// Calculate final standings for the tournament
  static List<FinalStanding> calculateFinalStandings(
    TeamTournamentState tournament,
  ) {
    switch (tournament.tournamentType) {
      case TeamTournamentType.roundRobin:
        return _calculateRoundRobinStandings(tournament);
      case TeamTournamentType.knockout:
        return _calculateKnockoutStandings(tournament);
      case TeamTournamentType.groupKnockout:
        return _calculateGroupKnockoutStandings(tournament);
    }
  }

  /// Round Robin: Calculate standings from all matches
  static List<FinalStanding> _calculateRoundRobinStandings(
    TeamTournamentState tournament,
  ) {
    final standings = <FinalStanding>[];

    if (tournament.rounds == null || tournament.rounds!.isEmpty) {
      return standings;
    }

    // Collect all matches from all rounds
    final allMatches = <TeamMatch>[];
    for (final round in tournament.rounds!) {
      allMatches.addAll(round.matches);
    }

    // Calculate standings using StandingsCalculator for consistency
    final calculatedStandings = _calculateStandingsFromMatches(
      tournament.teams,
      allMatches,
    );

    // Convert to FinalStanding
    for (int i = 0; i < calculatedStandings.length; i++) {
      final standing = calculatedStandings[i];
      // Find the team object from tournament teams
      final team = tournament.teams.firstWhere(
        (t) => t.teamId == standing.teamId,
        orElse:
            () => Team(
              teamId: standing.teamId,
              teamName: standing.teamName,
              player1: '',
              player2: '',
            ),
      );

      standings.add(
        FinalStanding(
          position: i + 1,
          team: team,
          source: 'round_robin',
          totalWins: standing.matchesWon,
          totalLosses: standing.matchesLost,
          totalPoints: standing.points,
          goalDifference: standing.setsWon - standing.setsLost, // Use sets diff
        ),
      );
    }

    return standings;
  }

  /// Calculate standings from matches (internal helper matching StandingsCalculator)
  static List<Standing> _calculateStandingsFromMatches(
    List<Team> teams,
    List<TeamMatch> matches,
  ) {
    final standingsMap = <int, Standing>{};

    // Initialize standings for all teams
    for (final team in teams) {
      standingsMap[team.teamId] = Standing(
        teamId: team.teamId,
        teamName: team.teamName,
      );
    }

    // Process completed matches
    for (final match in matches) {
      if (match.isBye || !match.status.isDone || match.result == null) {
        continue;
      }

      final homeId = match.teamHome.teamId;
      final awayId = match.teamAway?.teamId;
      if (awayId == null) continue;

      if (!standingsMap.containsKey(homeId) ||
          !standingsMap.containsKey(awayId)) {
        continue;
      }

      final homeStanding = standingsMap[homeId]!;
      final awayStanding = standingsMap[awayId]!;
      final result = match.result!;

      // Update matches played
      homeStanding.matchesPlayed++;
      awayStanding.matchesPlayed++;

      // Update sets
      homeStanding.setsWon += result.setsWonHome;
      homeStanding.setsLost += result.setsWonAway;
      awayStanding.setsWon += result.setsWonAway;
      awayStanding.setsLost += result.setsWonHome;

      // Update games
      homeStanding.gamesWon += result.totalGamesHome;
      homeStanding.gamesLost += result.totalGamesAway;
      awayStanding.gamesWon += result.totalGamesAway;
      awayStanding.gamesLost += result.totalGamesHome;

      // Determine match winner and update points
      if (result.winner == 'home') {
        homeStanding.matchesWon++;
        awayStanding.matchesLost++;
        homeStanding.points += 3;
      } else if (result.winner == 'away') {
        awayStanding.matchesWon++;
        homeStanding.matchesLost++;
        awayStanding.points += 3;
      } else {
        // Draw (rare)
        homeStanding.matchesDrawn++;
        awayStanding.matchesDrawn++;
        homeStanding.points++;
        awayStanding.points++;
      }
    }

    // Build DQ status map
    final teamDqStatus = <int, bool>{};
    for (final team in teams) {
      teamDqStatus[team.teamId] = team.isDisqualified;
    }

    // Sort using consistent order: Points → Sets Won → Games Won → Team Name
    final sortedStandings = standingsMap.values.toList();
    sortedStandings.sort((a, b) {
      // DQ teams rank last
      final aDq = teamDqStatus[a.teamId] ?? false;
      final bDq = teamDqStatus[b.teamId] ?? false;
      if (aDq && !bDq) return 1;
      if (!aDq && bDq) return -1;

      if (a.points != b.points) return b.points.compareTo(a.points);
      if (a.setsWon != b.setsWon) return b.setsWon.compareTo(a.setsWon);
      if (a.gamesWon != b.gamesWon) return b.gamesWon.compareTo(a.gamesWon);
      return a.teamName.compareTo(b.teamName);
    });

    // Assign ranks
    for (int i = 0; i < sortedStandings.length; i++) {
      sortedStandings[i].rank = i + 1;
    }

    return sortedStandings;
  }

  /// Knockout: Position determined by stage reached
  static List<FinalStanding> _calculateKnockoutStandings(
    TeamTournamentState tournament,
  ) {
    final standings = <FinalStanding>[];

    if (tournament.stages == null || tournament.stages!.isEmpty) {
      return standings;
    }

    // Find the final stage
    final finalStage = tournament.stages!.firstWhere(
      (s) =>
          s.stageName.toLowerCase().contains('final') &&
          !s.stageName.toLowerCase().contains('semi') &&
          !s.stageName.toLowerCase().contains('quarter'),
      orElse: () => tournament.stages!.last,
    );

    // Find the championship match (not third place)
    final championshipMatch = finalStage.matches.firstWhere(
      (m) => !m.isThirdPlaceMatch,
      orElse: () => finalStage.matches.first,
    );

    // 1st place: Winner of final
    if (championshipMatch.result?.winner == 'home') {
      standings.add(
        FinalStanding(
          position: 1,
          team: championshipMatch.teamHome,
          source: 'knockout_winner',
        ),
      );
      if (championshipMatch.teamAway != null) {
        standings.add(
          FinalStanding(
            position: 2,
            team: championshipMatch.teamAway!,
            source: 'knockout_runnerup',
          ),
        );
      }
    } else if (championshipMatch.result?.winner == 'away' &&
        championshipMatch.teamAway != null) {
      standings.add(
        FinalStanding(
          position: 1,
          team: championshipMatch.teamAway!,
          source: 'knockout_winner',
        ),
      );
      standings.add(
        FinalStanding(
          position: 2,
          team: championshipMatch.teamHome,
          source: 'knockout_runnerup',
        ),
      );
    }

    // 3rd place match
    final thirdPlaceMatch =
        finalStage.matches.where((m) => m.isThirdPlaceMatch).firstOrNull;
    if (thirdPlaceMatch != null && thirdPlaceMatch.status.isDone) {
      if (thirdPlaceMatch.result?.winner == 'home') {
        standings.add(
          FinalStanding(
            position: 3,
            team: thirdPlaceMatch.teamHome,
            source: 'third_place_winner',
          ),
        );
        if (thirdPlaceMatch.teamAway != null) {
          standings.add(
            FinalStanding(
              position: 4,
              team: thirdPlaceMatch.teamAway!,
              source: 'third_place_loser',
            ),
          );
        }
      } else if (thirdPlaceMatch.result?.winner == 'away' &&
          thirdPlaceMatch.teamAway != null) {
        standings.add(
          FinalStanding(
            position: 3,
            team: thirdPlaceMatch.teamAway!,
            source: 'third_place_winner',
          ),
        );
        standings.add(
          FinalStanding(
            position: 4,
            team: thirdPlaceMatch.teamHome,
            source: 'third_place_loser',
          ),
        );
      }
    }

    // Add remaining teams from earlier stages
    int nextPosition = standings.length + 1;

    // Semi-final losers (if no 3rd place match)
    if (thirdPlaceMatch == null) {
      final semiStage =
          tournament.stages!
              .where((s) => s.stageName.toLowerCase().contains('semi'))
              .firstOrNull;

      if (semiStage != null) {
        for (final match in semiStage.matches) {
          if (match.status.isDone && match.result != null) {
            final loser =
                match.result!.winner == 'home'
                    ? match.teamAway
                    : match.teamHome;
            if (loser != null &&
                !standings.any((s) => s.team.teamName == loser.teamName)) {
              standings.add(
                FinalStanding(
                  position: nextPosition++,
                  team: loser,
                  source: 'semifinal_loser',
                ),
              );
            }
          }
        }
      }
    }

    return standings;
  }

  /// Group+Knockout: Knockout position takes priority
  static List<FinalStanding> _calculateGroupKnockoutStandings(
    TeamTournamentState tournament,
  ) {
    final standings = <FinalStanding>[];
    final processedTeams = <String>{};

    // First, add knockout stage results (these take priority)
    if (tournament.stages != null && tournament.stages!.isNotEmpty) {
      final knockoutStandings = _calculateKnockoutStandings(tournament);
      for (final standing in knockoutStandings) {
        standings.add(standing);
        processedTeams.add(standing.team.teamName);
      }
    }

    // Then add teams that didn't make it to knockout (from group stage)
    int nextPosition = standings.length + 1;

    if (tournament.groups != null) {
      // Collect all group standings
      final groupTeamStats = <String, _TeamStats>{};

      for (final group in tournament.groups!) {
        for (final round in group.rounds) {
          for (final match in round.matches) {
            if (match.isBye || !match.status.isDone || match.result == null) {
              continue;
            }

            // Update home team stats
            final homeStats = groupTeamStats.putIfAbsent(
              match.teamHome.teamName,
              () => _TeamStats(match.teamHome),
            );
            homeStats.addMatch(match, isHome: true);

            // Update away team stats
            if (match.teamAway != null) {
              final awayStats = groupTeamStats.putIfAbsent(
                match.teamAway!.teamName,
                () => _TeamStats(match.teamAway!),
              );
              awayStats.addMatch(match, isHome: false);
            }
          }
        }
      }

      // Sort remaining teams by group performance
      final remainingTeams =
          groupTeamStats.entries
              .where((e) => !processedTeams.contains(e.key))
              .toList()
            ..sort((a, b) {
              // Sort by points, then GD, then GW
              if (b.value.points != a.value.points) {
                return b.value.points.compareTo(a.value.points);
              }
              if (b.value.goalDifference != a.value.goalDifference) {
                return b.value.goalDifference.compareTo(a.value.goalDifference);
              }
              return b.value.goalsWon.compareTo(a.value.goalsWon);
            });

      for (final entry in remainingTeams) {
        standings.add(
          FinalStanding(
            position: nextPosition++,
            team: entry.value.team,
            source: 'group_stage',
            totalWins: entry.value.wins,
            totalLosses: entry.value.losses,
            totalPoints: entry.value.points,
            goalDifference: entry.value.goalDifference,
          ),
        );
      }
    }

    return standings;
  }

  /// Get the tournament winner
  static Team? getWinner(TeamTournamentState tournament) {
    final standings = calculateFinalStandings(tournament);
    if (standings.isNotEmpty) {
      return standings.first.team;
    }
    return null;
  }

  /// Finalize the tournament
  static TeamTournamentState finalizeTournament(
    TeamTournamentState tournament,
  ) {
    final standings = calculateFinalStandings(tournament);
    final winner = standings.isNotEmpty ? standings.first.team : null;

    return tournament.copyWith(
      tournamentStatus: TournamentStatus.completed,
      completedAt: DateTime.now(),
      winner: winner,
      finalStandings: standings,
    );
  }

  /// Undo tournament finalization (Admin only)
  static TeamTournamentState undoFinalization(TeamTournamentState tournament) {
    return TeamTournamentState(
      tournamentId: tournament.tournamentId,
      tournamentCode: tournament.tournamentCode,
      tournamentName: tournament.tournamentName,
      descriptionEn: tournament.descriptionEn,
      descriptionAr: tournament.descriptionAr,
      tournamentType: tournament.tournamentType,
      teams: tournament.teams,
      setsPerMatch: tournament.setsPerMatch,
      gamesFormat: tournament.gamesFormat,
      mixedFormatConfig: tournament.mixedFormatConfig,
      matchesPerPairing: tournament.matchesPerPairing,
      rounds: tournament.rounds,
      stages: tournament.stages,
      groups: tournament.groups,
      standings: tournament.standings,
      status: tournament.status,
      createdAt: tournament.createdAt,
      userRole: tournament.userRole,
      gameCode: tournament.gameCode,
      scheduledDate: tournament.scheduledDate,
      scheduledTime: tournament.scheduledTime,
      teamsAdvancePerGroup: tournament.teamsAdvancePerGroup, // Preserve this!
      tournamentStatus: TournamentStatus.active,
      completedAt: null,
      winner: null,
      finalStandings: null,
    );
  }
}

/// Helper class for tracking team statistics
class _TeamStats {
  final Team team;
  int wins = 0;
  int losses = 0;
  int draws = 0;
  int goalsWon = 0;
  int goalsLost = 0;

  _TeamStats(this.team);

  int get points => wins * 3 + draws;
  int get goalDifference => goalsWon - goalsLost;

  void addMatch(TeamMatch match, {required bool isHome}) {
    if (match.result == null) return;

    final result = match.result!;
    final myScore = isHome ? result.setsWonHome : result.setsWonAway;
    final oppScore = isHome ? result.setsWonAway : result.setsWonHome;

    goalsWon += myScore;
    goalsLost += oppScore;

    if (myScore > oppScore) {
      wins++;
    } else if (myScore < oppScore) {
      losses++;
    } else {
      draws++;
    }
  }
}
