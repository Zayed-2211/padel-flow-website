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

  /// Validate first to 4 format
  /// Tiebreak starts at 3-3, so valid final scores are:
  /// - 4-0, 4-1, 4-2 (won before tiebreak)
  /// - 5-3, 5-4 (tiebreak win - must win by 2 after 3-3)
  /// Note: 4-3 is NOT valid because at 3-3 you must play tiebreak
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

    // Get higher and lower scores
    final high = homeScore > awayScore ? homeScore : awayScore;
    final low = homeScore > awayScore ? awayScore : homeScore;

    // Valid winning scores: 4-0, 4-1, 4-2, 5-3, 5-4
    // 4-3 is NOT valid (at 3-3 tiebreak is required)
    if (high == 4 && low <= 2) {
      return {'valid': true, 'message': 'Valid score'};
    }
    if (high == 5 && (low == 3 || low == 4)) {
      return {'valid': true, 'message': 'Valid score (tiebreak)'};
    }

    // Invalid scores
    if (high == 4 && low == 3) {
      return {
        'valid': false,
        'message': 'At 3-3 a tiebreak is required. Score must be 5-3 or 5-4',
      };
    }
    if (high == 5 && low < 3) {
      return {
        'valid': false,
        'message': 'Score can only reach 5 after a tiebreak (5-3 or 5-4)',
      };
    }
    if (high < 4) {
      return {
        'valid': false,
        'message': 'One team must reach 4 games to win the set',
      };
    }

    return {'valid': false, 'message': 'Invalid score'};
  }

  /// Validate first to 6 format
  /// Tiebreak starts at 5-5, so valid final scores are:
  /// - 6-0, 6-1, 6-2, 6-3, 6-4 (won before tiebreak)
  /// - 7-5, 7-6 (tiebreak win - must win by 2 after 5-5)
  /// Note: 6-5 is NOT valid because at 5-5 you must play tiebreak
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

    // Get higher and lower scores
    final high = homeScore > awayScore ? homeScore : awayScore;
    final low = homeScore > awayScore ? awayScore : homeScore;

    // Valid winning scores: 6-0, 6-1, 6-2, 6-3, 6-4, 7-5, 7-6
    // 6-5 is NOT valid (at 5-5 tiebreak is required)
    if (high == 6 && low <= 4) {
      return {'valid': true, 'message': 'Valid score'};
    }
    if (high == 7 && (low == 5 || low == 6)) {
      return {'valid': true, 'message': 'Valid score (tiebreak)'};
    }

    // Invalid scores
    if (high == 6 && low == 5) {
      return {
        'valid': false,
        'message': 'At 5-5 a tiebreak is required. Score must be 7-5 or 7-6',
      };
    }
    if (high == 7 && low < 5) {
      return {
        'valid': false,
        'message': 'Score can only reach 7 after a tiebreak (7-5 or 7-6)',
      };
    }
    if (high < 6) {
      return {
        'valid': false,
        'message': 'One team must reach 6 games to win the set',
      };
    }

    return {'valid': false, 'message': 'Invalid score'};
  }

  /// Check if a set has a valid winner (score is a valid final score)
  static bool isSetComplete({
    required int homeScore,
    required int awayScore,
    required GamesFormat format,
  }) {
    // A set is complete only if the score is a valid final score
    final validation = validateSetScore(
      homeScore: homeScore,
      awayScore: awayScore,
      format: format,
    );

    // Must be valid AND not 0-0 (not played yet)
    return validation['valid'] == true && !(homeScore == 0 && awayScore == 0);
  }

  /// Check if a match is complete based on sets and format
  static bool isMatchComplete({
    required List<SetResult> sets,
    required int setsPerMatch,
    required GamesFormat format,
  }) {
    // Count sets that have valid winning scores
    int homeWins = 0;
    int awayWins = 0;

    for (var set in sets) {
      // Only count sets with valid final scores
      if (isSetComplete(
        homeScore: set.gamesHome,
        awayScore: set.gamesAway,
        format: format,
      )) {
        if (set.gamesHome > set.gamesAway) {
          homeWins++;
        } else {
          awayWins++;
        }
      }
    }

    // For single set matches
    if (setsPerMatch == 1) {
      return homeWins >= 1 || awayWins >= 1;
    }

    // For best of 3 or 5 sets
    final requiredWins = (setsPerMatch / 2).ceil();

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
    final hasStarted = sets.any(
      (set) => set.gamesHome > 0 || set.gamesAway > 0,
    );

    if (!hasStarted) {
      // No scores entered yet, keep current status (TBD or Scheduled)
      return currentStatus == MatchStatus.tbd ||
              currentStatus == MatchStatus.scheduled
          ? currentStatus
          : MatchStatus.scheduled;
    }

    // Check if match is complete
    if (isMatchComplete(
      sets: sets,
      setsPerMatch: setsPerMatch,
      format: format,
    )) {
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
