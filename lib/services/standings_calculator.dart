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

      // Process completed matches - use isDone helper for consistency
      if (!match.status.isDone || match.result == null) {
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

    // Build a map of team ID to DQ status for sorting
    final teamDqStatus = <int, bool>{};
    for (final team in teams) {
      teamDqStatus[team.teamId] = team.isDisqualified;
    }

    // Sort standings using consistent order across the app:
    // Points → Sets Won → Games Won → Team Name (alphabetical)
    final sortedStandings = standingsMap.values.toList();
    sortedStandings.sort((a, b) {
      // 0. Disqualified teams ALWAYS rank last
      final aDq = teamDqStatus[a.teamId] ?? false;
      final bDq = teamDqStatus[b.teamId] ?? false;
      if (aDq && !bDq) return 1; // a is DQ, goes to bottom
      if (!aDq && bDq) return -1; // b is DQ, goes to bottom

      // 1. Higher points first
      if (a.points != b.points) {
        return b.points.compareTo(a.points);
      }

      // 2. More sets won
      if (a.setsWon != b.setsWon) {
        return b.setsWon.compareTo(a.setsWon);
      }

      // 3. More games won
      if (a.gamesWon != b.gamesWon) {
        return b.gamesWon.compareTo(a.gamesWon);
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
    return matches.every((match) => match.status.isDone || match.isBye);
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
        matches.where((match) => match.status.isDone || match.isBye).length;

    return (completedCount / matches.length) * 100;
  }
}

/// Cached standings calculator for performance optimization
///
/// Use this class when you need to calculate standings multiple times
/// for the same tournament data. It caches results and only recalculates
/// when the underlying data changes.
class CachedStandingsCalculator {
  /// Cache key based on match data hash
  int _lastMatchesHash = 0;

  /// Cached standings
  List<Standing>? _cachedStandings;

  /// Cached group standings
  Map<String, List<Standing>>? _cachedGroupStandings;
  int _lastGroupsHash = 0;

  /// Calculate standings with caching
  ///
  /// Returns cached result if matches haven't changed
  List<Standing> calculateStandings(List<Team> teams, List<TeamMatch> matches) {
    final currentHash = _calculateMatchesHash(matches);

    if (currentHash == _lastMatchesHash && _cachedStandings != null) {
      return _cachedStandings!;
    }

    _cachedStandings = StandingsCalculator.calculateStandings(teams, matches);
    _lastMatchesHash = currentHash;

    return _cachedStandings!;
  }

  /// Calculate group standings with caching
  Map<String, List<Standing>> calculateGroupStandings(List<Group> groups) {
    final currentHash = _calculateGroupsHash(groups);

    if (currentHash == _lastGroupsHash && _cachedGroupStandings != null) {
      return _cachedGroupStandings!;
    }

    _cachedGroupStandings = StandingsCalculator.calculateGroupStandings(groups);
    _lastGroupsHash = currentHash;

    return _cachedGroupStandings!;
  }

  /// Clear all cached data
  void clearCache() {
    _cachedStandings = null;
    _cachedGroupStandings = null;
    _lastMatchesHash = 0;
    _lastGroupsHash = 0;
  }

  /// Calculate a hash for the matches list based on relevant data
  int _calculateMatchesHash(List<TeamMatch> matches) {
    int hash = 0;
    for (final match in matches) {
      hash = hash ^ match.matchId.hashCode;
      hash = hash ^ match.status.hashCode;
      if (match.result != null) {
        hash = hash ^ match.result!.setsWonHome.hashCode;
        hash = hash ^ match.result!.setsWonAway.hashCode;
        hash = hash ^ match.result!.totalGamesHome.hashCode;
        hash = hash ^ match.result!.totalGamesAway.hashCode;
      }
    }
    return hash;
  }

  /// Calculate a hash for groups based on their matches
  int _calculateGroupsHash(List<Group> groups) {
    int hash = 0;
    for (final group in groups) {
      hash = hash ^ group.groupName.hashCode;
      for (final round in group.rounds) {
        hash = hash ^ _calculateMatchesHash(round.matches);
      }
    }
    return hash;
  }
}
