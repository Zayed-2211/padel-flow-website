import '../models/team_tournament_models.dart';

/// Centralized service for calculating status of rounds, stages, and groups
/// based on their match statuses.
///
/// This service provides a single source of truth for status calculation,
/// eliminating duplicate logic across multiple screens.
class StatusCalculationService {
  /// Calculate status for a round/stage based on match statuses
  ///
  /// Logic (in priority order):
  /// 1. If any match is playing now/in progress → playingNow
  /// 2. If all non-BYE matches are done (finished/completed/walkover/cancelled) → finished
  /// 3. If some matches are done AND some are scheduled/pending/TBD → playingNow (in progress)
  /// 4. If any match is scheduled (but none done) → scheduled
  /// 5. If any match is pending (knockout waiting for winners) → tbd
  /// 6. Otherwise → tbd
  static RoundStatus calculateFromMatches(List<TeamMatch> matches) {
    if (matches.isEmpty) return RoundStatus.tbd;

    int tbdCount = 0;
    int scheduledCount = 0;
    int playingCount = 0;
    int finishedCount = 0;
    int pendingCount = 0;
    int byeCount = 0;

    for (var match in matches) {
      // BYE matches don't count towards status calculation
      if (match.isBye) {
        byeCount++;
        continue;
      }

      switch (match.status) {
        case MatchStatus.tbd:
          tbdCount++;
          break;
        case MatchStatus.pending:
          pendingCount++;
          break;
        case MatchStatus.scheduled:
          scheduledCount++;
          break;
        case MatchStatus.playingNow:
        case MatchStatus.inProgress:
          playingCount++;
          break;
        case MatchStatus.finished:
        case MatchStatus.completed:
        case MatchStatus.cancelled:
        case MatchStatus.walkover:
          finishedCount++;
          break;
      }
    }

    // Total non-BYE matches
    final activeTotal = matches.length - byeCount;

    // If all matches are BYE, consider finished
    if (activeTotal == 0) {
      return RoundStatus.finished;
    }

    // Priority 1: Any match actively playing → playingNow
    if (playingCount > 0) {
      return RoundStatus.playingNow;
    }

    // Priority 2: All non-BYE matches are done → finished
    if (finishedCount == activeTotal) {
      return RoundStatus.finished;
    }

    // Priority 3: Some matches done, some not → playingNow (round is in progress)
    if (finishedCount > 0 &&
        (scheduledCount > 0 || pendingCount > 0 || tbdCount > 0)) {
      return RoundStatus.playingNow;
    }

    // Priority 4: Some scheduled, none done → scheduled
    if (scheduledCount > 0) {
      return RoundStatus.scheduled;
    }

    // Priority 5: Only TBD and/or pending matches → tbd
    return RoundStatus.tbd;
  }

  /// Calculate status for a Stage (knockout)
  static RoundStatus calculateStageStatus(Stage stage) {
    return calculateFromMatches(stage.matches);
  }

  /// Calculate status for a Round (round robin)
  static RoundStatus calculateRoundStatus(Round round) {
    return calculateFromMatches(round.matches);
  }

  /// Calculate status for a Group based on ALL matches across all rounds
  ///
  /// This calculates directly from matches, not from round statuses,
  /// to avoid stale status propagation.
  static RoundStatus calculateGroupStatus(Group group) {
    // Collect all matches from all rounds
    final allMatches = <TeamMatch>[];
    for (var round in group.rounds) {
      allMatches.addAll(round.matches);
    }
    return calculateFromMatches(allMatches);
  }

  /// Update a Round with calculated status
  static Round updateRoundWithStatus(Round round) {
    final calculatedStatus = calculateRoundStatus(round);
    if (round.status == calculatedStatus) return round;

    return Round(
      roundNumber: round.roundNumber,
      roundName: round.roundName,
      phase: round.phase,
      groupName: round.groupName,
      status: calculatedStatus,
      matches: round.matches,
      scheduledDate: round.scheduledDate,
      scheduledTime: round.scheduledTime,
    );
  }

  /// Update a Stage with calculated status
  static Stage updateStageWithStatus(Stage stage) {
    final calculatedStatus = calculateStageStatus(stage);
    if (stage.status == calculatedStatus) return stage;

    return Stage(
      stageNumber: stage.stageNumber,
      stageName: stage.stageName,
      status: calculatedStatus,
      matches: stage.matches,
      scheduledDate: stage.scheduledDate,
      scheduledTime: stage.scheduledTime,
    );
  }

  /// Update a Group with calculated status (also updates inner rounds)
  static Group updateGroupWithStatus(Group group) {
    // First update all round statuses
    final updatedRounds =
        group.rounds.map((round) {
          return updateRoundWithStatus(round);
        }).toList();

    // Then calculate group status from all matches
    final groupWithRounds = Group(
      groupName: group.groupName,
      groupLetter: group.groupLetter,
      teams: group.teams,
      rounds: updatedRounds,
      status: group.status,
      standings: group.standings,
      scheduledDate: group.scheduledDate,
      scheduledTime: group.scheduledTime,
    );

    final calculatedStatus = calculateGroupStatus(groupWithRounds);

    return Group(
      groupName: group.groupName,
      groupLetter: group.groupLetter,
      teams: group.teams,
      rounds: updatedRounds,
      status: calculatedStatus,
      standings: group.standings,
      scheduledDate: group.scheduledDate,
      scheduledTime: group.scheduledTime,
    );
  }

  /// Update all stages with calculated statuses
  static List<Stage> updateAllStagesWithStatus(List<Stage> stages) {
    return stages.map((stage) => updateStageWithStatus(stage)).toList();
  }

  /// Update all rounds with calculated statuses
  static List<Round> updateAllRoundsWithStatus(List<Round> rounds) {
    return rounds.map((round) => updateRoundWithStatus(round)).toList();
  }

  /// Update all groups with calculated statuses
  static List<Group> updateAllGroupsWithStatus(List<Group> groups) {
    return groups.map((group) => updateGroupWithStatus(group)).toList();
  }
}
