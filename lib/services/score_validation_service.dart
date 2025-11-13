import '../models/team_tournament_models.dart';

/// Service for validating match scores based on game format
class ScoreValidationService {
  /// Validate a single set score based on game format
  static Map<String, dynamic> validateSetScore({
    required int homeScore,
    required int awayScore,
    required GamesFormat format,
  }) {
    switch (format) {
      case GamesFormat.bestOf3:
        return _validateBestOf3(homeScore, awayScore);
      
      case GamesFormat.bestOf5:
        return _validateBestOf5(homeScore, awayScore);
      
      case GamesFormat.firstTo4:
        return _validateFirstTo4(homeScore, awayScore);
      
      case GamesFormat.firstTo6:
        return _validateFirstTo6(homeScore, awayScore);
      
      case GamesFormat.mixed:
        // For mixed, we'll use firstTo6 validation as default
        return _validateFirstTo6(homeScore, awayScore);
    }
  }

  /// Validate best of 3 format (0-2 for each team)
  static Map<String, dynamic> _validateBestOf3(int homeScore, int awayScore) {
    // Both scores must be between 0 and 2
    if (homeScore < 0 || homeScore > 2 || awayScore < 0 || awayScore > 2) {
      return {
        'valid': false,
        'message': 'Scores must be between 0 and 2 for Best of 3',
      };
    }

    // If both are 0, it's valid (not played yet)
    if (homeScore == 0 && awayScore == 0) {
      return {'valid': true, 'message': 'Set not played yet'};
    }

    // One team must have won (reached 2)
    if (homeScore != 2 && awayScore != 2) {
      return {
        'valid': false,
        'message': 'One team must reach 2 games to win the set',
      };
    }

    return {'valid': true, 'message': 'Valid score'};
  }

  /// Validate best of 5 format (0-2 for each team, same as best of 3)
  static Map<String, dynamic> _validateBestOf5(int homeScore, int awayScore) {
    return _validateBestOf3(homeScore, awayScore);
  }

  /// Validate first to 4 format (0-5 for each team)
  static Map<String, dynamic> _validateFirstTo4(int homeScore, int awayScore) {
    // Both scores must be between 0 and 5
    if (homeScore < 0 || homeScore > 5 || awayScore < 0 || awayScore > 5) {
      return {
        'valid': false,
        'message': 'Scores must be between 0 and 5 for First to 4',
      };
    }

    // If both are 0, it's valid (not played yet)
    if (homeScore == 0 && awayScore == 0) {
      return {'valid': true, 'message': 'Set not played yet'};
    }

    // One team must have won (reached 4)
    if (homeScore < 4 && awayScore < 4) {
      return {
        'valid': false,
        'message': 'One team must reach 4 games to win the set',
      };
    }

    // If score is 5, the other team must have 4 (deuce situation)
    if (homeScore == 5 && awayScore != 4) {
      return {
        'valid': false,
        'message': 'Score can only reach 5 if the other team has 4',
      };
    }
    if (awayScore == 5 && homeScore != 4) {
      return {
        'valid': false,
        'message': 'Score can only reach 5 if the other team has 4',
      };
    }

    // Valid winning scores: 4-0, 4-1, 4-2, 4-3, 5-4
    return {'valid': true, 'message': 'Valid score'};
  }

  /// Validate first to 6 format (0-7 for each team)
  static Map<String, dynamic> _validateFirstTo6(int homeScore, int awayScore) {
    // Both scores must be between 0 and 7
    if (homeScore < 0 || homeScore > 7 || awayScore < 0 || awayScore > 7) {
      return {
        'valid': false,
        'message': 'Scores must be between 0 and 7 for First to 6',
      };
    }

    // If both are 0, it's valid (not played yet)
    if (homeScore == 0 && awayScore == 0) {
      return {'valid': true, 'message': 'Set not played yet'};
    }

    // One team must have won (reached 6)
    if (homeScore < 6 && awayScore < 6) {
      return {
        'valid': false,
        'message': 'One team must reach 6 games to win the set',
      };
    }

    // If score is 7, the other team must have 6 (tiebreak situation)
    if (homeScore == 7 && awayScore != 6) {
      return {
        'valid': false,
        'message': 'Score can only reach 7 if the other team has 6 (tiebreak)',
      };
    }
    if (awayScore == 7 && homeScore != 6) {
      return {
        'valid': false,
        'message': 'Score can only reach 7 if the other team has 6 (tiebreak)',
      };
    }

    // Valid winning scores: 6-0, 6-1, 6-2, 6-3, 6-4, 7-6
    return {'valid': true, 'message': 'Valid score'};
  }

  /// Check if a match is complete based on sets and format
  static bool isMatchComplete({
    required List<SetResult> sets,
    required int setsPerMatch,
    required GamesFormat format,
  }) {
    // Count completed sets (non-zero scores)
    final completedSets = sets.where((set) => 
      set.gamesHome > 0 || set.gamesAway > 0
    ).toList();

    if (completedSets.isEmpty) {
      return false;
    }

    // For single set matches
    if (setsPerMatch == 1) {
      return completedSets.length >= 1;
    }

    // For best of 3 or 5 sets
    final requiredWins = (setsPerMatch / 2).ceil();
    int homeWins = 0;
    int awayWins = 0;

    for (var set in completedSets) {
      if (set.gamesHome > set.gamesAway) {
        homeWins++;
      } else {
        awayWins++;
      }
    }

    // Match is complete if one team has won enough sets
    return homeWins >= requiredWins || awayWins >= requiredWins;
  }

  /// Determine match status based on scores
  static MatchStatus determineMatchStatus({
    required List<SetResult> sets,
    required int setsPerMatch,
    required GamesFormat format,
    required MatchStatus currentStatus,
  }) {
    // If match is cancelled, keep it cancelled
    if (currentStatus == MatchStatus.cancelled) {
      return MatchStatus.cancelled;
    }

    // Check if any set has been started (non-zero scores)
    final hasStarted = sets.any((set) => set.gamesHome > 0 || set.gamesAway > 0);

    if (!hasStarted) {
      // No scores entered yet, keep current status (TBD or Scheduled)
      return currentStatus == MatchStatus.tbd || currentStatus == MatchStatus.scheduled
          ? currentStatus
          : MatchStatus.scheduled;
    }

    // Check if match is complete
    if (isMatchComplete(sets: sets, setsPerMatch: setsPerMatch, format: format)) {
      return MatchStatus.finished;
    }

    // Match has started but not finished
    return MatchStatus.playingNow;
  }

  /// Get valid score range for a game format
  static List<int> getValidScoreRange(GamesFormat format) {
    switch (format) {
      case GamesFormat.bestOf3:
      case GamesFormat.bestOf5:
        return List.generate(3, (i) => i); // 0, 1, 2
      
      case GamesFormat.firstTo4:
        return List.generate(6, (i) => i); // 0, 1, 2, 3, 4, 5
      
      case GamesFormat.firstTo6:
      case GamesFormat.mixed:
        return List.generate(8, (i) => i); // 0, 1, 2, 3, 4, 5, 6, 7
    }
  }

  /// Validate all sets in a match
  static Map<String, dynamic> validateAllSets({
    required List<SetResult> sets,
    required GamesFormat format,
  }) {
    for (int i = 0; i < sets.length; i++) {
      final set = sets[i];
      final validation = validateSetScore(
        homeScore: set.gamesHome,
        awayScore: set.gamesAway,
        format: format,
      );

      if (!validation['valid']) {
        return {
          'valid': false,
          'message': 'Set ${i + 1}: ${validation['message']}',
        };
      }
    }

    return {'valid': true, 'message': 'All sets are valid'};
  }

  /// Get maximum score for a format
  static int getMaxScore(GamesFormat format) {
    switch (format) {
      case GamesFormat.bestOf3:
      case GamesFormat.bestOf5:
        return 2;
      case GamesFormat.firstTo4:
        return 5;
      case GamesFormat.firstTo6:
      case GamesFormat.mixed:
        return 7;
    }
  }

  /// Get minimum winning score for a format
  static int getMinWinningScore(GamesFormat format) {
    switch (format) {
      case GamesFormat.bestOf3:
      case GamesFormat.bestOf5:
        return 2;
      case GamesFormat.firstTo4:
        return 4;
      case GamesFormat.firstTo6:
      case GamesFormat.mixed:
        return 6;
    }
  }
}
