import '../models/team_tournament_models.dart';

/// Service for editing tournament state (swap teams, disqualify, regenerate)
/// 
/// This service provides methods for modifying tournaments in both
/// DRAFT mode (full editing) and ACTIVE mode (limited editing).
/// 
/// Supports all tournament types:
/// - Round Robin: uses `rounds`
/// - Knockout: uses `stages`
/// - Group+Knockout: uses `groups` (with `rounds` inside) and `stages`
class TournamentEditService {
  
  // ═══════════════════════════════════════════════════════════════════════════
  // HELPER: Get ALL matches from a tournament (regardless of type)
  // ═══════════════════════════════════════════════════════════════════════════
  
  /// Get all matches from tournament (rounds, stages, groups)
  static List<TeamMatch> _getAllMatches(TeamTournamentState tournament) {
    final matches = <TeamMatch>[];
    
    // Round robin: check rounds
    for (final round in tournament.rounds ?? []) {
      matches.addAll(round.matches);
    }
    
    // Knockout: check stages
    for (final stage in tournament.stages ?? []) {
      matches.addAll(stage.matches);
    }
    
    // Group+Knockout: check groups (each group has rounds)
    for (final group in tournament.groups ?? []) {
      for (final round in group.rounds) {
        matches.addAll(round.matches);
      }
      // Also check tie-breaker matches
      matches.addAll(group.tieBreakerMatches ?? []);
    }
    
    return matches;
  }
  
  // ═══════════════════════════════════════════════════════════════════════════
  // TEAM STATUS CHECKS
  // ═══════════════════════════════════════════════════════════════════════════
  
  /// Check if a team has played any match (cannot be swapped/removed if true)
  /// Works for ALL tournament types (Round Robin, Knockout, Group+Knockout)
  static bool hasTeamPlayed(TeamTournamentState tournament, Team team) {
    final allMatches = _getAllMatches(tournament);
    
    for (final match in allMatches) {
      final isInMatch = match.teamHome.teamId == team.teamId || 
                        match.teamAway?.teamId == team.teamId;
      if (isInMatch) {
        // Use isDone helper which includes finished, completed, AND walkover
        if (match.status.isDone) {
          return true;
        }
      }
    }
    return false;
  }

  
  /// Check if both teams in a potential swap have not played
  static bool canSwapTeams(TeamTournamentState tournament, Team teamA, Team teamB) {
    return !hasTeamPlayed(tournament, teamA) && !hasTeamPlayed(tournament, teamB);
  }
  
  /// Get list of teams that can still be swapped (haven't played yet)
  static List<Team> getSwappableTeams(TeamTournamentState tournament) {
    return tournament.teams
        .where((team) => !hasTeamPlayed(tournament, team) && !team.isDisqualified)
        .toList();
  }
  
  // ═══════════════════════════════════════════════════════════════════════════
  // TEAM SWAP - Works for ALL tournament types
  // ═══════════════════════════════════════════════════════════════════════════
  
  /// Swap two teams' positions in the tournament
  /// 
  /// This swaps their seed ranks and updates all matches where they appear.
  /// Only works if neither team has played any match.
  /// Works for Round Robin, Knockout, and Group+Knockout tournaments.
  static TeamTournamentState swapTeams(
    TeamTournamentState tournament,
    Team teamA,
    Team teamB,
  ) {
    if (!canSwapTeams(tournament, teamA, teamB)) {
      throw StateError('Cannot swap teams that have already played');
    }
    
    // Swap seed ranks
    final newTeams = tournament.teams.map((team) {
      if (team.teamId == teamA.teamId) {
        return team.copyWith(seedRank: teamB.seedRank);
      } else if (team.teamId == teamB.teamId) {
        return team.copyWith(seedRank: teamA.seedRank);
      }
      return team;
    }).toList();
    
    // Sort by new seed ranks
    newTeams.sort((a, b) => (a.seedRank ?? 999).compareTo(b.seedRank ?? 999));
    
    // Create team lookup map with swapped teams
    final teamLookup = <int, Team>{};
    for (final team in newTeams) {
      teamLookup[team.teamId] = team;
    }
    
    // Helper to swap teams in a match
    TeamMatch swapTeamsInMatch(TeamMatch match) {
      Team newTeamHome = match.teamHome;
      Team? newTeamAway = match.teamAway;
      
      // Swap home team if needed
      if (match.teamHome.teamId == teamA.teamId) {
        newTeamHome = teamLookup[teamB.teamId]!;
      } else if (match.teamHome.teamId == teamB.teamId) {
        newTeamHome = teamLookup[teamA.teamId]!;
      }
      
      // Swap away team if needed
      if (match.teamAway != null) {
        if (match.teamAway!.teamId == teamA.teamId) {
          newTeamAway = teamLookup[teamB.teamId]!;
        } else if (match.teamAway!.teamId == teamB.teamId) {
          newTeamAway = teamLookup[teamA.teamId]!;
        }
      }
      
      return match.copyWith(teamHome: newTeamHome, teamAway: newTeamAway);
    }
    
    // Update matches in ROUNDS (Round Robin)
    final newRounds = tournament.rounds?.map((round) {
      final newMatches = round.matches.map(swapTeamsInMatch).toList();
      return round.copyWith(matches: newMatches);
    }).toList();
    
    // Update matches in STAGES (Knockout)
    final newStages = tournament.stages?.map((stage) {
      final newMatches = stage.matches.map(swapTeamsInMatch).toList();
      return stage.copyWith(matches: newMatches);
    }).toList();
    
    // Update matches in GROUPS (Group+Knockout)
    final newGroups = tournament.groups?.map((group) {
      // Swap teams in group's team list
      final newGroupTeams = group.teams.map((team) {
        if (team.teamId == teamA.teamId) return teamLookup[teamB.teamId]!;
        if (team.teamId == teamB.teamId) return teamLookup[teamA.teamId]!;
        return team;
      }).toList();
      
      // Swap teams in group's rounds
      final newGroupRounds = group.rounds.map((round) {
        final newMatches = round.matches.map(swapTeamsInMatch).toList();
        return round.copyWith(matches: newMatches);
      }).toList();
      
      // Swap teams in tie-breaker matches if any
      final newTieBreakerMatches = group.tieBreakerMatches?.map(swapTeamsInMatch).toList();
      
      return group.copyWith(
        teams: newGroupTeams,
        rounds: newGroupRounds,
        tieBreakerMatches: newTieBreakerMatches,
      );
    }).toList();
    
    return tournament.copyWith(
      teams: newTeams,
      rounds: newRounds,
      stages: newStages,
      groups: newGroups,
    );
  }
  
  // ═══════════════════════════════════════════════════════════════════════════
  // DISQUALIFICATION (WALKOVER) - Works for ALL tournament types
  // ═══════════════════════════════════════════════════════════════════════════
  
  /// Get winning score based on games format
  /// Used for walkover matches
  static int _getWinningScore(GamesFormat format) {
    switch (format) {
      case GamesFormat.firstTo4:
        return 4;
      case GamesFormat.firstTo6:
        return 6;
      case GamesFormat.bestOf3:
        return 2;
      case GamesFormat.bestOf5:
        return 3;
      case GamesFormat.mixed:
        return 6; // Default to first to 6 for mixed
    }
  }
  
  /// Get number of sets to win based on setsPerMatch
  static int _getSetsToWin(int setsPerMatch) {
    return (setsPerMatch ~/ 2) + 1;
  }
  
  /// Create walkover match result with proper losing scores
  /// DQ team loses all sets with 0-X score based on format
  static MatchResult createWalkoverResult({
    required GamesFormat gamesFormat,
    required int setsPerMatch,
    required bool isHomeDQ, // true if home team is DQ'd (forfeited)
  }) {
    final winScore = _getWinningScore(gamesFormat);
    final setsToWin = _getSetsToWin(setsPerMatch);
    
    // Create sets where DQ team loses each with 0-X
    final sets = List.generate(setsToWin, (i) => SetResult(
      setNumber: i + 1,
      gamesHome: isHomeDQ ? 0 : winScore,
      gamesAway: isHomeDQ ? winScore : 0,
    ));
    
    return MatchResult(
      sets: sets,
      setsWonHome: isHomeDQ ? 0 : setsToWin,
      setsWonAway: isHomeDQ ? setsToWin : 0,
      totalGamesHome: isHomeDQ ? 0 : (winScore * setsToWin),
      totalGamesAway: isHomeDQ ? (winScore * setsToWin) : 0,
      winner: isHomeDQ ? 'away' : 'home',
      completedAt: DateTime.now(),
    );
  }

  /// Disqualify a team - all their remaining matches become walkovers
  /// 
  /// Sets proper losing scores based on tournament's games format:
  /// - firstTo4: 0-4 per set
  /// - firstTo6: 0-6 per set
  /// - bestOf3: 0-2 per set
  /// - bestOf5: 0-3 per set
  /// 
  /// Match status is set to `walkover` (locked, cannot be edited)
  static TeamTournamentState disqualifyTeam(
    TeamTournamentState tournament,
    Team team,
  ) {
    // Mark the team as disqualified
    final newTeams = tournament.teams.map((t) {
      if (t.teamId == team.teamId) {
        return t.copyWith(isDisqualified: true);
      }
      return t;
    }).toList();
    
    // Create disqualified team object
    final disqualifiedTeam = team.copyWith(isDisqualified: true);
    
    // Get format info from tournament
    final gamesFormat = tournament.gamesFormat;
    final setsPerMatch = tournament.setsPerMatch;
    
    // Helper to apply walkover to a match with proper scores
    TeamMatch applyWalkover(TeamMatch match) {
      // Only affect unfinished/non-walkover matches
      if (match.status == MatchStatus.finished || 
          match.status == MatchStatus.completed ||
          match.status == MatchStatus.walkover) {
        return match;
      }
      
      // Check if disqualified team is in this match
      final isHomeDisqualified = match.teamHome.teamId == team.teamId;
      final isAwayDisqualified = match.teamAway?.teamId == team.teamId;
      
      if (!isHomeDisqualified && !isAwayDisqualified) {
        return match;
      }
      
      // Can't apply walkover if opponent is also DQ'd or missing
      if (isHomeDisqualified && (match.teamAway == null || match.teamAway!.isDisqualified)) {
        return match;
      }
      if (isAwayDisqualified && match.teamHome.isDisqualified) {
        return match;
      }
      
      // Update team objects with disqualified flag
      final newTeamHome = isHomeDisqualified 
          ? disqualifiedTeam 
          : match.teamHome;
      final newTeamAway = isAwayDisqualified && match.teamAway != null
          ? disqualifiedTeam
          : match.teamAway;
      
      // Create walkover result with proper losing scores
      final walkoverResult = createWalkoverResult(
        gamesFormat: gamesFormat,
        setsPerMatch: setsPerMatch,
        isHomeDQ: isHomeDisqualified,
      );
      
      // Set status to walkover (locked)
      return match.copyWith(
        teamHome: newTeamHome,
        teamAway: newTeamAway,
        status: MatchStatus.walkover,
        isWalkover: true,
        result: walkoverResult,
      );
    }
    
    // Update matches in ROUNDS (Round Robin)
    final newRounds = tournament.rounds?.map((round) {
      final newMatches = round.matches.map(applyWalkover).toList();
      return round.copyWith(matches: newMatches);
    }).toList();
    
    // Update matches in STAGES (Knockout)
    final newStages = tournament.stages?.map((stage) {
      final newMatches = stage.matches.map(applyWalkover).toList();
      return stage.copyWith(matches: newMatches);
    }).toList();
    
    // Update matches in GROUPS (Group+Knockout)
    final newGroups = tournament.groups?.map((group) {
      // Mark team as disqualified in group's team list
      final newGroupTeams = group.teams.map((t) {
        if (t.teamId == team.teamId) {
          return t.copyWith(isDisqualified: true);
        }
        return t;
      }).toList();
      
      // Apply walkover to group's rounds
      final newGroupRounds = group.rounds.map((round) {
        final newMatches = round.matches.map(applyWalkover).toList();
        return round.copyWith(matches: newMatches);
      }).toList();
      
      // Apply walkover to tie-breaker matches if any
      final newTieBreakerMatches = group.tieBreakerMatches?.map(applyWalkover).toList();
      
      return group.copyWith(
        teams: newGroupTeams,
        rounds: newGroupRounds,
        tieBreakerMatches: newTieBreakerMatches,
      );
    }).toList();
    
    return tournament.copyWith(
      teams: newTeams,
      rounds: newRounds,
      stages: newStages,
      groups: newGroups,
    );
  }
  
  /// Check if a DQ'd team can be reinstated
  /// Only possible if group stage is not fully complete
  static bool canReinstateTeam(TeamTournamentState tournament, Team team) {
    if (!team.isDisqualified) return false;
    
    // Check if all group matches are finished
    for (final group in tournament.groups ?? []) {
      for (final round in group.rounds) {
        for (final match in round.matches) {
          // If any match except walkovers is unfinished, can reinstate
          if (match.status != MatchStatus.walkover &&
              match.status != MatchStatus.finished &&
              match.status != MatchStatus.completed) {
            return true;
          }
        }
      }
    }
    
    // For round robin, check if any matches are unfinished
    for (final round in tournament.rounds ?? []) {
      for (final match in round.matches) {
        if (match.status != MatchStatus.walkover &&
            match.status != MatchStatus.finished &&
            match.status != MatchStatus.completed) {
          return true;
        }
      }
    }
    
    // All non-walkover matches finished = cannot reinstate
    return false;
  }
  
  /// Reinstate a disqualified team
  /// Resets all walkover matches back to scheduled
  static TeamTournamentState reinstateTeam(
    TeamTournamentState tournament,
    Team team,
  ) {
    if (!canReinstateTeam(tournament, team)) {
      throw StateError('Cannot reinstate team: group stage already complete');
    }
    
    // Mark the team as not disqualified
    final newTeams = tournament.teams.map((t) {
      if (t.teamId == team.teamId) {
        return t.copyWith(isDisqualified: false);
      }
      return t;
    }).toList();
    
    // Create reinstated team object
    final reinstatedTeam = team.copyWith(isDisqualified: false);
    
    // Helper to undo walkover on a match
    TeamMatch undoWalkover(TeamMatch match) {
      // Only affect walkover matches for this team
      if (match.status != MatchStatus.walkover) {
        return match;
      }
      
      final isHomeTeam = match.teamHome.teamId == team.teamId;
      final isAwayTeam = match.teamAway?.teamId == team.teamId;
      
      if (!isHomeTeam && !isAwayTeam) {
        return match;
      }
      
      // Update team objects
      final newTeamHome = isHomeTeam ? reinstatedTeam : match.teamHome;
      final newTeamAway = isAwayTeam && match.teamAway != null
          ? reinstatedTeam
          : match.teamAway;
      
      // Reset to scheduled, clear result
      return match.copyWith(
        teamHome: newTeamHome,
        teamAway: newTeamAway,
        status: MatchStatus.scheduled,
        isWalkover: false,
        clearResult: true,
      );
    }
    
    // Update matches in ROUNDS
    final newRounds = tournament.rounds?.map((round) {
      final newMatches = round.matches.map(undoWalkover).toList();
      return round.copyWith(matches: newMatches);
    }).toList();
    
    // Update matches in STAGES
    final newStages = tournament.stages?.map((stage) {
      final newMatches = stage.matches.map(undoWalkover).toList();
      return stage.copyWith(matches: newMatches);
    }).toList();
    
    // Update matches in GROUPS
    final newGroups = tournament.groups?.map((group) {
      final newGroupTeams = group.teams.map((t) {
        if (t.teamId == team.teamId) {
          return t.copyWith(isDisqualified: false);
        }
        return t;
      }).toList();
      
      final newGroupRounds = group.rounds.map((round) {
        final newMatches = round.matches.map(undoWalkover).toList();
        return round.copyWith(matches: newMatches);
      }).toList();
      
      final newTieBreakerMatches = group.tieBreakerMatches?.map(undoWalkover).toList();
      
      return group.copyWith(
        teams: newGroupTeams,
        rounds: newGroupRounds,
        tieBreakerMatches: newTieBreakerMatches,
      );
    }).toList();
    
    return tournament.copyWith(
      teams: newTeams,
      rounds: newRounds,
      stages: newStages,
      groups: newGroups,
    );
  }
  
  // ═══════════════════════════════════════════════════════════════════════════
  // TOURNAMENT STATUS TRANSITIONS
  // ═══════════════════════════════════════════════════════════════════════════
  
  /// Start the tournament (DRAFT → ACTIVE)
  static TeamTournamentState startTournament(TeamTournamentState tournament) {
    if (!tournament.tournamentStatus.isDraft) {
      throw StateError('Tournament must be in draft status to start');
    }
    return tournament.copyWith(
      tournamentStatus: TournamentStatus.active,
      status: 'active',
    );
  }
  
  /// Return tournament to draft mode (ACTIVE → DRAFT)
  /// Only allowed if no matches have been played
  static TeamTournamentState returnToDraft(TeamTournamentState tournament) {
    // Check if any match has been played using our comprehensive check
    final allMatches = _getAllMatches(tournament);
    for (final match in allMatches) {
      // Use isDone helper which includes finished, completed, AND walkover
      if (match.status.isDone) {
        throw StateError('Cannot return to draft - matches have been played');
      }
    }
    return tournament.copyWith(
      tournamentStatus: TournamentStatus.draft,
      status: 'draft',
    );
  }

  
  // ═══════════════════════════════════════════════════════════════════════════
  // DRAFT MODE OPERATIONS
  // ═══════════════════════════════════════════════════════════════════════════
  
  /// Reorder teams by new seed order (only in DRAFT mode)
  /// 
  /// Takes a list of team IDs in the new order and updates seed ranks.
  static TeamTournamentState reorderTeams(
    TeamTournamentState tournament,
    List<int> newOrder,
  ) {
    if (!tournament.tournamentStatus.isDraft) {
      throw StateError('Teams can only be reordered in draft mode');
    }
    
    // Validate all team IDs are present
    final existingIds = tournament.teams.map((t) => t.teamId).toSet();
    final newOrderSet = newOrder.toSet();
    if (!existingIds.containsAll(newOrderSet) || 
        !newOrderSet.containsAll(existingIds)) {
      throw ArgumentError('New order must contain all existing team IDs');
    }
    
    // Update seed ranks based on new order
    final newTeams = tournament.teams.map((team) {
      final newRank = newOrder.indexOf(team.teamId) + 1;
      return team.copyWith(seedRank: newRank);
    }).toList();
    
    // Sort by new seed ranks
    newTeams.sort((a, b) => (a.seedRank ?? 999).compareTo(b.seedRank ?? 999));
    
    return tournament.copyWith(teams: newTeams);
  }
  
  /// Check if tournament can be started (has minimum requirements)
  /// Works for ALL tournament types
  static bool canStartTournament(TeamTournamentState tournament) {
    // Must be in draft mode
    if (!tournament.tournamentStatus.isDraft) return false;
    
    // Must have at least 2 teams
    if (tournament.teams.length < 2) return false;
    
    // Must have matches generated (check all possible sources)
    final hasRounds = tournament.rounds != null && tournament.rounds!.isNotEmpty;
    final hasStages = tournament.stages != null && tournament.stages!.isNotEmpty;
    final hasGroups = tournament.groups != null && tournament.groups!.isNotEmpty;
    
    if (!hasRounds && !hasStages && !hasGroups) return false;
    
    return true;
  }
  
  /// Get start tournament error message if canStartTournament is false
  static String? getStartTournamentError(TeamTournamentState tournament) {
    if (!tournament.tournamentStatus.isDraft) {
      return 'Tournament is not in draft mode';
    }
    if (tournament.teams.length < 2) {
      return 'Need at least 2 teams to start';
    }
    
    final hasRounds = tournament.rounds != null && tournament.rounds!.isNotEmpty;
    final hasStages = tournament.stages != null && tournament.stages!.isNotEmpty;
    final hasGroups = tournament.groups != null && tournament.groups!.isNotEmpty;
    
    if (!hasRounds && !hasStages && !hasGroups) {
      return 'No matches have been generated';
    }
    return null;
  }
}
