import '../models/team_tournament_models.dart';
import 'group_distribution_service.dart';

/// Service for validating team tournament creation and configuration
class TeamTournamentValidator {
  /// Validate tournament creation configuration
  ///
  /// Returns: List of error messages (empty if valid)
  static List<String> validateTournamentCreation(
    TeamTournamentState tournament,
  ) {
    final errors = <String>[];

    // 1. Validate tournament name
    if (tournament.tournamentName.trim().isEmpty) {
      errors.add('Tournament name is required');
    }
    if (tournament.tournamentName.length > 100) {
      errors.add('Tournament name must be 100 characters or less');
    }

    // 2. Validate descriptions
    if (tournament.descriptionEn != null &&
        tournament.descriptionEn!.length > 500) {
      errors.add('English description must be 500 characters or less');
    }
    if (tournament.descriptionAr != null &&
        tournament.descriptionAr!.length > 500) {
      errors.add('Arabic description must be 500 characters or less');
    }

    // 3. Validate number of teams
    final numTeams = tournament.teams.length;
    if (numTeams < 2) {
      errors.add('Minimum 2 teams required');
    }
    if (numTeams > 32) {
      errors.add('Maximum 32 teams allowed');
    }

    // 4. Tournament type specific validation
    switch (tournament.tournamentType) {
      case TeamTournamentType.roundRobin:
        if (numTeams < 3) {
          errors.add('Round Robin requires minimum 3 teams');
        }
        // Removed 16 team limit - allow up to 32 teams
        break;

      case TeamTournamentType.knockout:
        // Knockout can work with any number >= 2
        break;

      case TeamTournamentType.groupKnockout:
        final minTeams = GroupDistributionService.getMinTeamCount(
          tournament.groupSizePreference,
        );
        if (numTeams < minTeams) {
          errors.add('Group + Knockout requires minimum $minTeams teams for this configuration');
        }
        if (!GroupDistributionService.isValidTeamCount(
          numTeams,
          tournament.groupSizePreference,
        )) {
          final step = GroupDistributionService.getTeamCountStep(
            tournament.groupSizePreference,
          );
          errors.add(
            'Invalid team count. For this group size, use teams: $minTeams, ${minTeams + step}, ${minTeams + step * 2}...',
          );
        }
        break;
    }

    // 5. Validate sets per match
    if (![1, 3, 5].contains(tournament.setsPerMatch)) {
      errors.add('Sets per match must be 1, 3, or 5');
    }

    // 6. Validate games format
    if (tournament.gamesFormat == GamesFormat.mixed) {
      if (tournament.setsPerMatch == 1) {
        errors.add('Mixed format requires multiple sets');
      }
      if (tournament.mixedFormatConfig == null ||
          tournament.mixedFormatConfig!.isEmpty) {
        errors.add('Mixed format requires configuration for each set');
      }
      // Validate that all sets have a format configured
      if (tournament.mixedFormatConfig != null) {
        for (int i = 1; i <= tournament.setsPerMatch; i++) {
          if (!tournament.mixedFormatConfig!.containsKey(i)) {
            errors.add('Mixed format: Set $i configuration is missing');
          }
        }
      }
    }

    // 7. Validate matches per pairing (for round robin)
    if (tournament.tournamentType == TeamTournamentType.roundRobin) {
      if (![1, 2].contains(tournament.matchesPerPairing)) {
        errors.add('Matches per pairing must be 1 or 2');
      }
    }

    // 8. Validate teams
    if (tournament.teams.isEmpty) {
      errors.add('At least one team is required');
    }

    // 9. Check for duplicate team names
    final teamNames =
        tournament.teams.map((t) => t.teamName.toLowerCase()).toList();
    final uniqueNames = teamNames.toSet();
    if (teamNames.length != uniqueNames.length) {
      errors.add(
        'Duplicate team names found. Each team must have a unique name',
      );
    }

    // 10. Validate team data
    for (int i = 0; i < tournament.teams.length; i++) {
      final team = tournament.teams[i];
      if (team.teamName.trim().isEmpty) {
        errors.add('Team ${i + 1}: Team name cannot be empty');
      }
      if (team.player1.trim().isEmpty) {
        errors.add('Team ${i + 1}: Player 1 name cannot be empty');
      }
      if (team.player2.trim().isEmpty) {
        errors.add('Team ${i + 1}: Player 2 name cannot be empty');
      }
    }

    return errors;
  }

  /// Validate match result before saving
  ///
  /// Returns: List of error messages (empty if valid)
  static List<String> validateMatchResult(
    List<SetResult> sets,
    int setsPerMatch,
    GamesFormat gamesFormat,
  ) {
    final errors = <String>[];

    // 1. Validate number of sets
    if (sets.isEmpty) {
      errors.add('At least one set result is required');
      return errors;
    }

    if (sets.length > setsPerMatch) {
      errors.add(
        'Too many sets: expected max $setsPerMatch, got ${sets.length}',
      );
    }

    // 2. Validate each set
    for (int i = 0; i < sets.length; i++) {
      final set = sets[i];

      // Validate games are non-negative
      if (set.gamesHome < 0 || set.gamesAway < 0) {
        errors.add('Set ${i + 1}: Games cannot be negative');
      }

      // Validate based on games format
      switch (gamesFormat) {
        case GamesFormat.firstTo4:
          // First to 4 games (max 7 with deuce)
          if (set.gamesHome > 7 || set.gamesAway > 7) {
            errors.add('Set ${i + 1}: Maximum 7 games in First to 4 format');
          }
          break;

        case GamesFormat.firstTo6:
          // First to 6 games (max 13 with tiebreak)
          if (set.gamesHome > 13 || set.gamesAway > 13) {
            errors.add('Set ${i + 1}: Maximum 13 games in First to 6 format');
          }
          break;

        case GamesFormat.bestOf3:
          // Best of 3 games (max 3 total)
          if (set.gamesHome + set.gamesAway > 3) {
            errors.add(
              'Set ${i + 1}: Maximum 3 games total in Best of 3 format',
            );
          }
          break;

        case GamesFormat.bestOf5:
          // Best of 5 games (max 5 total)
          if (set.gamesHome + set.gamesAway > 5) {
            errors.add(
              'Set ${i + 1}: Maximum 5 games total in Best of 5 format',
            );
          }
          break;

        case GamesFormat.mixed:
          // Mixed format - validation depends on specific set configuration
          // This would need the mixed format config to validate properly
          break;
      }

      // Validate that there's a winner for the set
      if (set.gamesHome == set.gamesAway) {
        errors.add(
          'Set ${i + 1}: There must be a winner (games cannot be equal)',
        );
      }
    }

    // 3. Validate match winner based on sets
    int setsWonHome = 0;
    int setsWonAway = 0;
    for (var set in sets) {
      if (set.gamesHome > set.gamesAway) {
        setsWonHome++;
      } else {
        setsWonAway++;
      }
    }

    // Check if match is complete
    final setsNeededToWin = (setsPerMatch / 2).ceil();
    if (setsWonHome < setsNeededToWin && setsWonAway < setsNeededToWin) {
      errors.add('Match is not complete: no team has won enough sets');
    }

    return errors;
  }

  /// Get user-friendly tournament type description
  static String getTournamentTypeDescription(TeamTournamentType type) {
    switch (type) {
      case TeamTournamentType.roundRobin:
        return 'Every team plays every other team. Winner is decided by total points/games won across all matches.';
      case TeamTournamentType.knockout:
        return 'Lose once, you\'re out! Teams compete in bracket format until one champion remains.';
      case TeamTournamentType.groupKnockout:
        return 'Teams divided into groups (round robin), then top teams from each group advance to knockout stage.';
    }
  }

  /// Get recommended team count for tournament type
  static String getRecommendedTeamCount(TeamTournamentType type) {
    switch (type) {
      case TeamTournamentType.roundRobin:
        return '3-16 teams recommended';
      case TeamTournamentType.knockout:
        return 'Any number, but 4, 8, 16, 32 work perfectly';
      case TeamTournamentType.groupKnockout:
        return 'Must be 8, 12, 16, 20, 24, 28, or 32 teams';
    }
  }

  /// Validate team count is appropriate for tournament type
  static bool isValidTeamCount(TeamTournamentType type, int count) {
    switch (type) {
      case TeamTournamentType.roundRobin:
        return count >= 3 && count <= 32; // Allow up to 32 teams
      case TeamTournamentType.knockout:
        return count >= 2;
      case TeamTournamentType.groupKnockout:
        return count >= 6; // Minimum for groups of 3
    }
  }
}
