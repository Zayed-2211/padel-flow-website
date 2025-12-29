import '../models/team_tournament_models.dart';

/// Service for automatically advancing winners to next knockout stage
class WinnerAdvancementService {
  /// Get winner from a completed match
  static Team? getWinner(TeamMatch match) {
    if (match.result == null) return null;
    // Use isDone helper which includes finished, completed, AND walkover
    if (!match.status.isDone) return null;

    final winner = match.result!.winner;
    if (winner == 'home') return match.teamHome;
    if (winner == 'away') return match.teamAway;
    return null; // Draw (shouldn't happen in knockout)
  }

  /// Get loser from a completed match
  static Team? getLoser(TeamMatch match) {
    if (match.result == null) return null;
    final winner = getWinner(match);
    if (winner == null) return null;

    return winner.teamId == match.teamHome.teamId
        ? match.teamAway
        : match.teamHome;
  }

  /// Advance winner to next stage
  ///
  /// Finds the match that the completed match feeds into and updates it with the winner
  static List<Stage> advanceWinner(
    List<Stage> stages,
    TeamMatch completedMatch,
  ) {
    final winner = getWinner(completedMatch);
    if (winner == null) return stages;

    // Find the match that this feeds into
    final feedsInto = completedMatch.feedsIntoMatch;
    if (feedsInto == null) return stages;

    // Find and update the next match
    List<Stage> updatedStages = [];

    for (var stage in stages) {
      List<TeamMatch> updatedMatches = [];

      for (var match in stage.matches) {
        if (match.matchId == feedsInto) {
          // This is the match to update
          // Determine if winner goes to home or away based on dependsOn order
          final dependsOn = match.dependsOn ?? [];
          final matchIndex = dependsOn.indexOf(completedMatch.matchId);

          TeamMatch updatedMatch;
          if (matchIndex == 0 || matchIndex == -1) {
            // Winner goes to home team (first dependency or not found)
            updatedMatch = match.copyWith(teamHome: winner);
          } else {
            // Winner goes to away team (second dependency)
            updatedMatch = match.copyWith(teamAway: winner);
          }
          updatedMatches.add(updatedMatch);
        } else {
          updatedMatches.add(match);
        }
      }

      updatedStages.add(stage.copyWith(matches: updatedMatches));
    }

    return updatedStages;
  }

  /// Advance loser to third place match
  ///
  /// For semi-final matches, the loser should be placed in the third place match
  static List<Stage> advanceLoserToThirdPlace(
    List<Stage> stages,
    TeamMatch completedMatch,
  ) {
    final loser = getLoser(completedMatch);
    if (loser == null) return stages;

    // Find third place match in final stage
    List<Stage> updatedStages = [];

    for (var stage in stages) {
      List<TeamMatch> updatedMatches = [];

      for (var match in stage.matches) {
        if (match.isThirdPlaceMatch) {
          // Update third place match with loser
          final dependsOn = match.dependsOn ?? [];
          final matchIndex = dependsOn.indexOf(completedMatch.matchId);

          TeamMatch updatedMatch;
          if (matchIndex == 0 || matchIndex == -1) {
            // Loser goes to home team
            updatedMatch = match.copyWith(teamHome: loser);
          } else {
            // Loser goes to away team
            updatedMatch = match.copyWith(teamAway: loser);
          }
          updatedMatches.add(updatedMatch);
        } else {
          updatedMatches.add(match);
        }
      }

      updatedStages.add(stage.copyWith(matches: updatedMatches));
    }

    return updatedStages;
  }

  /// Auto-advance all completed matches in all stages
  ///
  /// This can be called to ensure all winners are properly advanced
  /// Useful for fixing existing tournaments or after bulk updates
  static List<Stage> autoAdvanceAll(List<Stage> stages) {
    List<Stage> currentStages = stages;

    // Process stages in order (first to last)
    for (var stage in stages) {
      for (var match in stage.matches) {
        // Use isDone helper which includes finished, completed, AND walkover
        if (match.status.isDone) {
          // Advance winner
          currentStages = advanceWinner(currentStages, match);

          // If semi-final, also advance loser to third place
          if (stage.stageName.toLowerCase().contains('semi')) {
            currentStages = advanceLoserToThirdPlace(currentStages, match);
          }
        }
      }
    }

    return currentStages;
  }

  /// Check if a stage is the semi-final stage
  /// Uses robust detection: second-to-last stage OR stage name contains 'semi'
  static bool isSemiFinal(Stage stage, {List<Stage>? allStages}) {
    // Primary check: stage name (works for most cases)
    if (stage.stageName.toLowerCase().contains('semi')) {
      return true;
    }

    // Secondary check: position-based (second-to-last stage with 2+ matches)
    if (allStages != null && allStages.length >= 2) {
      final secondToLastIndex = allStages.length - 2;
      final secondToLastStage = allStages[secondToLastIndex];
      if (stage.stageNumber == secondToLastStage.stageNumber &&
          stage.matches.where((m) => !m.isThirdPlaceMatch).length >= 2) {
        return true;
      }
    }

    return false;
  }

  /// Check if a stage is the semi-final using only the stage (legacy method)
  static bool isSemiFinalByName(Stage stage) {
    return stage.stageName.toLowerCase().contains('semi');
  }
}
