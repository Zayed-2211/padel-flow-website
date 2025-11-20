import '../models/team_tournament_models.dart';

/// Service for calculating tournament standings
class StandingsCalculator {
  /// Calculate standings for round robin or group stage
  ///
  /// Points system:
  /// - Win: 3 points
  /// - Draw: 1 point (rare in padel)
  /// - Loss: 0 points
  ///
  /// Tie-breakers (in order):
  /// 1. Total points
  /// 2. Games won
  /// 3. Goal difference (games won - games lost)
  /// 4. Team name (alphabetical)
  static List<Standing> calculateStandings(
    List<Team> teams,
    List<TeamMatch> matches,
  ) {
    // Initialize standings for all teams
    final standingsMap = <int, Standing>{};

    for (final team in teams) {
      standingsMap[team.teamId] = Standing(
        teamId: team.teamId,
        teamName: team.teamName,
      );
    }

    // Process all completed and cancelled matches
    for (final match in matches) {
      final homeId = match.teamHome.teamId;
      final awayId = match.teamAway?.teamId;
      if (awayId == null) continue; // Skip bye matches

      // Skip if teams not in standings map (shouldn't happen but safety check)
      if (!standingsMap.containsKey(homeId) ||
          !standingsMap.containsKey(awayId)) {
        continue;
      }

      final homeStanding = standingsMap[homeId]!;
      final awayStanding = standingsMap[awayId]!;

      // Handle cancelled matches
      if (match.status == MatchStatus.cancelled) {
        homeStanding.matchesCancelled++;
        awayStanding.matchesCancelled++;
        // Cancelled matches don't give points but count as played
        homeStanding.matchesPlayed++;
        awayStanding.matchesPlayed++;
        continue;
      }

      // Process completed matches
      if ((match.status != MatchStatus.completed &&
              match.status != MatchStatus.finished) ||
          match.result == null) {
        continue;
      }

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
        // Draw (very rare in padel)
        homeStanding.matchesDrawn++;
        awayStanding.matchesDrawn++;
        homeStanding.points++;
        awayStanding.points++;
      }
    }

    // Calculate goal difference for all teams
    for (final standing in standingsMap.values) {
      standing.goalDifference = standing.gamesWon - standing.gamesLost;
    }

    // Sort standings
    final sortedStandings = standingsMap.values.toList();
    sortedStandings.sort((a, b) {
      // 1. Higher points first
      if (a.points != b.points) {
        return b.points.compareTo(a.points);
      }

      // 2. More games won
      if (a.gamesWon != b.gamesWon) {
        return b.gamesWon.compareTo(a.gamesWon);
      }

      // 3. Better goal difference
      if (a.goalDifference != b.goalDifference) {
        return b.goalDifference.compareTo(a.goalDifference);
      }

      // 4. Alphabetical by team name
      return a.teamName.compareTo(b.teamName);
    });

    // Assign ranks
    for (int i = 0; i < sortedStandings.length; i++) {
      sortedStandings[i].rank = i + 1;
    }

    return sortedStandings;
  }

  /// Get top N teams from standings
  static List<Team> getTopTeams(
    List<Standing> standings,
    List<Team> allTeams,
    int count,
  ) {
    final topStandings = standings.take(count).toList();
    final topTeams = <Team>[];

    for (final standing in topStandings) {
      final team = allTeams.firstWhere((t) => t.teamId == standing.teamId);
      topTeams.add(team);
    }

    return topTeams;
  }

  /// Calculate standings for multiple groups
  static Map<String, List<Standing>> calculateGroupStandings(
    List<Group> groups,
  ) {
    final groupStandings = <String, List<Standing>>{};

    for (final group in groups) {
      // Get all matches from all rounds in this group
      final allMatches = <TeamMatch>[];
      for (final round in group.rounds) {
        allMatches.addAll(round.matches);
      }

      // Calculate standings for this group
      final standings = calculateStandings(group.teams, allMatches);
      groupStandings[group.groupName] = standings;

      // Also update the group's standings
      group.standings = standings;
    }

    return groupStandings;
  }

  /// Get qualified teams from all groups
  static List<Team> getQualifiedTeamsFromGroups(
    List<Group> groups,
    int teamsPerGroup,
  ) {
    final qualifiedTeams = <Team>[];

    for (final group in groups) {
      if (group.standings == null || group.standings!.isEmpty) {
        throw StateError(
          'Group ${group.groupName} has no standings calculated',
        );
      }

      // Get top N teams from this group
      final topTeams = getTopTeams(
        group.standings!,
        group.teams,
        teamsPerGroup,
      );

      qualifiedTeams.addAll(topTeams);
    }

    return qualifiedTeams;
  }

  /// Check if all matches in a round/group are completed
  static bool areAllMatchesCompleted(List<TeamMatch> matches) {
    return matches.every(
      (match) =>
          match.status == MatchStatus.completed ||
          match.status == MatchStatus.finished ||
          match.isBye,
    );
  }

  /// Check if any matches were cancelled (for conditional column display)
  static bool hasAnyCancelledMatches(List<TeamMatch> matches) {
    return matches.any((match) => match.status == MatchStatus.cancelled);
  }

  /// Check if any team has cancelled matches (for conditional column display)
  static bool hasAnyCancelledMatchesInStandings(List<Standing> standings) {
    return standings.any((standing) => standing.matchesCancelled > 0);
  }

  /// Get match completion percentage
  static double getCompletionPercentage(List<TeamMatch> matches) {
    if (matches.isEmpty) return 0.0;

    final completedCount =
        matches
            .where(
              (match) => match.status == MatchStatus.completed || match.isBye,
            )
            .length;

    return (completedCount / matches.length) * 100;
  }
}
