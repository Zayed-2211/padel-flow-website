/// Tournament type enumeration
enum TeamTournamentType { roundRobin, knockout, groupKnockout }

/// Games format enumeration
enum GamesFormat { firstTo4, firstTo6, bestOf3, bestOf5, mixed }

/// Match status enumeration
enum MatchStatus {
  tbd,
  scheduled,
  playingNow,
  finished,
  cancelled,
  walkover, // NEW: DQ match, opponent wins by default score, locked
  pending, // kept for backwards compatibility
  inProgress, // kept for backwards compatibility
  completed, // kept for backwards compatibility
}

/// Round status enumeration
enum RoundStatus { tbd, scheduled, playingNow, finished }

/// Tournament status enumeration
enum TournamentStatus { draft, active, completed, cancelled }

/// Extension for TournamentStatus
extension TournamentStatusExtension on TournamentStatus {
  String toJson() {
    switch (this) {
      case TournamentStatus.draft:
        return 'draft';
      case TournamentStatus.active:
        return 'active';
      case TournamentStatus.completed:
        return 'completed';
      case TournamentStatus.cancelled:
        return 'cancelled';
    }
  }

  static TournamentStatus fromJson(String? value) {
    switch (value) {
      case 'draft':
        return TournamentStatus.draft;
      case 'completed':
        return TournamentStatus.completed;
      case 'cancelled':
        return TournamentStatus.cancelled;
      case 'active':
      default:
        return TournamentStatus.active;
    }
  }

  bool get isDraft => this == TournamentStatus.draft;
  bool get isCompleted => this == TournamentStatus.completed;
  bool get isActive => this == TournamentStatus.active;
  bool get isCancelled => this == TournamentStatus.cancelled;
}

/// Extension to convert enum to string
extension TeamTournamentTypeExtension on TeamTournamentType {
  String toJson() {
    switch (this) {
      case TeamTournamentType.roundRobin:
        return 'round_robin';
      case TeamTournamentType.knockout:
        return 'knockout';
      case TeamTournamentType.groupKnockout:
        return 'group_knockout';
    }
  }

  static TeamTournamentType fromJson(String? value) {
    switch (value) {
      case 'round_robin':
        return TeamTournamentType.roundRobin;
      case 'knockout':
        return TeamTournamentType.knockout;
      case 'group_knockout':
        return TeamTournamentType.groupKnockout;
      default:
        return TeamTournamentType.roundRobin; // Safe default
    }
  }
}

extension GamesFormatExtension on GamesFormat {
  String toJson() {
    switch (this) {
      case GamesFormat.firstTo4:
        return 'first_to_4';
      case GamesFormat.firstTo6:
        return 'first_to_6';
      case GamesFormat.bestOf3:
        return 'best_of_3';
      case GamesFormat.bestOf5:
        return 'best_of_5';
      case GamesFormat.mixed:
        return 'mixed';
    }
  }

  static GamesFormat fromJson(String? value) {
    switch (value) {
      case 'first_to_4':
        return GamesFormat.firstTo4;
      case 'first_to_6':
        return GamesFormat.firstTo6;
      case 'best_of_3':
        return GamesFormat.bestOf3;
      case 'best_of_5':
        return GamesFormat.bestOf5;
      case 'mixed':
        return GamesFormat.mixed;
      default:
        return GamesFormat.firstTo4; // Safe default
    }
  }

  String get displayName {
    switch (this) {
      case GamesFormat.firstTo4:
        return 'First to 4 Games';
      case GamesFormat.firstTo6:
        return 'First to 6 Games';
      case GamesFormat.bestOf3:
        return 'Best of 3 Games';
      case GamesFormat.bestOf5:
        return 'Best of 5 Games';
      case GamesFormat.mixed:
        return 'Mixed Format';
    }
  }
}

extension MatchStatusExtension on MatchStatus {
  String toJson() {
    return toString().split('.').last;
  }

  static MatchStatus fromJson(String? value) {
    switch (value) {
      case 'tbd':
        return MatchStatus.tbd;
      case 'scheduled':
        return MatchStatus.scheduled;
      case 'playingNow':
        return MatchStatus.playingNow;
      case 'finished':
        return MatchStatus.finished;
      case 'cancelled':
        return MatchStatus.cancelled;
      case 'walkover':
        return MatchStatus.walkover;
      case 'pending':
        return MatchStatus.pending;
      case 'inProgress':
        return MatchStatus.inProgress;
      case 'completed':
        return MatchStatus.completed;
      default:
        return MatchStatus.tbd; // Safe default
    }
  }

  String get displayName {
    switch (this) {
      case MatchStatus.tbd:
        return 'TBD';
      case MatchStatus.scheduled:
        return 'Scheduled';
      case MatchStatus.playingNow:
        return 'Playing Now';
      case MatchStatus.finished:
        return 'Finished';
      case MatchStatus.cancelled:
        return 'Cancelled';
      case MatchStatus.walkover:
        return 'W.O.';
      case MatchStatus.pending:
        return 'Pending';
      case MatchStatus.inProgress:
        return 'In Progress';
      case MatchStatus.completed:
        return 'Completed';
    }
  }

  /// Returns true if the match is done (finished, completed, or walkover)
  bool get isDone {
    return this == MatchStatus.finished ||
        this == MatchStatus.completed ||
        this == MatchStatus.walkover;
  }

  /// Returns true if the match is a walkover (DQ, locked scores)
  bool get isLocked {
    return this == MatchStatus.walkover;
  }

  /// Returns true if the match is currently being played
  bool get isPlaying {
    return this == MatchStatus.playingNow || this == MatchStatus.inProgress;
  }

  /// Returns true if the match is waiting to be played
  bool get isPending {
    return this == MatchStatus.tbd ||
        this == MatchStatus.pending ||
        this == MatchStatus.scheduled;
  }

  /// Returns true if the match counts towards standings (done or cancelled)
  bool get countsForStandings {
    return isDone || this == MatchStatus.cancelled;
  }
}

extension RoundStatusExtension on RoundStatus {
  String toJson() {
    return toString().split('.').last;
  }

  static RoundStatus fromJson(String? value) {
    if (value == null) return RoundStatus.tbd;

    switch (value) {
      case 'tbd':
        return RoundStatus.tbd;
      case 'scheduled':
        return RoundStatus.scheduled;
      case 'playingNow':
        return RoundStatus.playingNow;
      case 'finished':
        return RoundStatus.finished;
      default:
        return RoundStatus.tbd; // Return default instead of throwing
    }
  }

  String get displayName {
    switch (this) {
      case RoundStatus.tbd:
        return 'TBD';
      case RoundStatus.scheduled:
        return 'Scheduled';
      case RoundStatus.playingNow:
        return 'Playing Now';
      case RoundStatus.finished:
        return 'Finished';
    }
  }
}

/// Team model
class Team {
  final int teamId;
  final String teamName;
  final String player1;
  final String player2;
  final int? seedRank;
  final bool isDisqualified;

  Team({
    required this.teamId,
    required this.teamName,
    required this.player1,
    required this.player2,
    this.seedRank,
    this.isDisqualified = false,
  });

  /// Get player 1 display name (returns "Player 1" if empty)
  String get player1DisplayName => player1.isEmpty ? 'Player 1' : player1;

  /// Get player 2 display name (returns "Player 2" if empty)
  String get player2DisplayName => player2.isEmpty ? 'Player 2' : player2;

  Map<String, dynamic> toJson() {
    return {
      'team_id': teamId,
      'team_name': teamName,
      'player_1': player1,
      'player_2': player2,
      if (seedRank != null) 'seed_rank': seedRank,
      'is_disqualified': isDisqualified,
    };
  }

  factory Team.fromJson(Map<String, dynamic> json) {
    return Team(
      teamId: json['team_id'] as int,
      teamName: json['team_name'] as String,
      player1: json['player_1'] as String,
      player2: json['player_2'] as String,
      seedRank: json['seed_rank'] as int?,
      isDisqualified: json['is_disqualified'] as bool? ?? false,
    );
  }

  Team copyWith({
    int? teamId,
    String? teamName,
    String? player1,
    String? player2,
    int? seedRank,
    bool? isDisqualified,
  }) {
    return Team(
      teamId: teamId ?? this.teamId,
      teamName: teamName ?? this.teamName,
      player1: player1 ?? this.player1,
      player2: player2 ?? this.player2,
      seedRank: seedRank ?? this.seedRank,
      isDisqualified: isDisqualified ?? this.isDisqualified,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Team &&
          runtimeType == other.runtimeType &&
          teamId == other.teamId;

  @override
  int get hashCode => teamId.hashCode;
}

/// Set result model
class SetResult {
  final int setNumber;
  final int gamesHome;
  final int gamesAway;
  final String? tiebreakScore;
  final int? durationMinutes;

  SetResult({
    required this.setNumber,
    required this.gamesHome,
    required this.gamesAway,
    this.tiebreakScore,
    this.durationMinutes,
  });

  Map<String, dynamic> toJson() {
    return {
      'set_number': setNumber,
      'games_home': gamesHome,
      'games_away': gamesAway,
      if (tiebreakScore != null) 'tiebreak_score': tiebreakScore,
      if (durationMinutes != null) 'duration_minutes': durationMinutes,
    };
  }

  factory SetResult.fromJson(Map<String, dynamic> json) {
    return SetResult(
      setNumber: json['set_number'] as int,
      gamesHome: json['games_home'] as int,
      gamesAway: json['games_away'] as int,
      tiebreakScore: json['tiebreak_score'] as String?,
      durationMinutes: json['duration_minutes'] as int?,
    );
  }

  /// Get the winner of this set. Returns null if it's a draw (which shouldn't happen in valid sets).
  String? get winner {
    if (gamesHome > gamesAway) return 'home';
    if (gamesAway > gamesHome) return 'away';
    return null; // Draw - should not happen for valid sets
  }
}

/// Match result model
class MatchResult {
  final List<SetResult> sets;
  final int setsWonHome;
  final int setsWonAway;
  final int totalGamesHome;
  final int totalGamesAway;
  final String winner; // 'home' or 'away'
  final DateTime completedAt;

  MatchResult({
    required this.sets,
    required this.setsWonHome,
    required this.setsWonAway,
    required this.totalGamesHome,
    required this.totalGamesAway,
    required this.winner,
    required this.completedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'sets': sets.map((s) => s.toJson()).toList(),
      'sets_won_home': setsWonHome,
      'sets_won_away': setsWonAway,
      'total_games_home': totalGamesHome,
      'total_games_away': totalGamesAway,
      'winner': winner,
      'completed_at': completedAt.toIso8601String(),
    };
  }

  factory MatchResult.fromJson(Map<String, dynamic> json) {
    return MatchResult(
      sets:
          (json['sets'] as List)
              .map((s) => SetResult.fromJson(s as Map<String, dynamic>))
              .toList(),
      setsWonHome: json['sets_won_home'] as int,
      setsWonAway: json['sets_won_away'] as int,
      totalGamesHome: json['total_games_home'] as int,
      totalGamesAway: json['total_games_away'] as int,
      winner: json['winner'] as String,
      completedAt: DateTime.parse(json['completed_at'] as String),
    );
  }

  /// Create match result from set data
  static MatchResult fromSets(List<SetResult> sets, int setsPerMatch) {
    int setsWonHome = 0;
    int setsWonAway = 0;
    int totalGamesHome = 0;
    int totalGamesAway = 0;

    for (var set in sets) {
      if (set.gamesHome > set.gamesAway) {
        setsWonHome++;
      } else {
        setsWonAway++;
      }
      totalGamesHome += set.gamesHome;
      totalGamesAway += set.gamesAway;
    }

    String winner;
    if (setsPerMatch == 1) {
      winner = setsWonHome > 0 ? 'home' : 'away';
    } else {
      winner = setsWonHome > setsWonAway ? 'home' : 'away';
    }

    return MatchResult(
      sets: sets,
      setsWonHome: setsWonHome,
      setsWonAway: setsWonAway,
      totalGamesHome: totalGamesHome,
      totalGamesAway: totalGamesAway,
      winner: winner,
      completedAt: DateTime.now(),
    );
  }
}

/// Team match model
class TeamMatch {
  final int matchId;
  final int? roundNumber;
  final String? stage;
  final String? groupName;
  final Team teamHome;
  final Team? teamAway;
  final bool isBye;
  final MatchStatus status;
  final List<int>? dependsOn;
  final int? feedsIntoMatch;
  final MatchResult? result;
  final String? matchLabel;
  final String? phase;
  final int? reverseOf;
  final DateTime? scheduledDate;
  final String? scheduledTime; // Format: "5:30 AM"
  final bool isThirdPlaceMatch;
  final bool isWalkover; // Walkover (W.O.) - opponent wins automatically

  TeamMatch({
    required this.matchId,
    this.roundNumber,
    this.stage,
    this.groupName,
    required this.teamHome,
    this.teamAway,
    this.isBye = false,
    required this.status,
    this.dependsOn,
    this.feedsIntoMatch,
    this.result,
    this.matchLabel,
    this.phase,
    this.reverseOf,
    this.scheduledDate,
    this.scheduledTime,
    this.isThirdPlaceMatch = false,
    this.isWalkover = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'match_id': matchId,
      if (roundNumber != null) 'round_number': roundNumber,
      if (stage != null) 'stage': stage,
      if (groupName != null) 'group_name': groupName,
      'team_home': teamHome.toJson(),
      if (teamAway != null) 'team_away': teamAway!.toJson(),
      'is_bye': isBye,
      'status': status.toJson(),
      if (dependsOn != null) 'depends_on': dependsOn,
      if (feedsIntoMatch != null) 'feeds_into_match': feedsIntoMatch,
      if (result != null) 'result': result!.toJson(),
      if (matchLabel != null) 'match_label': matchLabel,
      if (phase != null) 'phase': phase,
      if (reverseOf != null) 'reverse_of': reverseOf,
      if (scheduledDate != null)
        'scheduled_date': scheduledDate!.toIso8601String(),
      if (scheduledTime != null) 'scheduled_time': scheduledTime,
      'is_third_place_match': isThirdPlaceMatch,
      'is_walkover': isWalkover,
    };
  }

  factory TeamMatch.fromJson(Map<String, dynamic> json) {
    return TeamMatch(
      matchId: json['match_id'] as int,
      roundNumber: json['round_number'] as int?,
      stage: json['stage'] as String?,
      groupName: json['group_name'] as String?,
      teamHome: Team.fromJson(json['team_home'] as Map<String, dynamic>),
      teamAway:
          json['team_away'] != null
              ? Team.fromJson(json['team_away'] as Map<String, dynamic>)
              : null,
      isBye: json['is_bye'] as bool? ?? false,
      status: MatchStatusExtension.fromJson(json['status'] as String),
      dependsOn: (json['depends_on'] as List?)?.cast<int>(),
      feedsIntoMatch: json['feeds_into_match'] as int?,
      result:
          json['result'] != null
              ? MatchResult.fromJson(json['result'] as Map<String, dynamic>)
              : null,
      matchLabel: json['match_label'] as String?,
      phase: json['phase'] as String?,
      reverseOf: json['reverse_of'] as int?,
      scheduledDate:
          json['scheduled_date'] != null
              ? DateTime.parse(json['scheduled_date'] as String)
              : null,
      scheduledTime: json['scheduled_time'] as String?,
      isThirdPlaceMatch:
          (json['is_third_place_match'] is bool)
              ? json['is_third_place_match'] as bool
              : false,
      isWalkover: json['is_walkover'] as bool? ?? false,
    );
  }

  /// Creates a copy of this match with the given fields replaced.
  ///
  /// Use [clearResult] = true to explicitly set result to null.
  /// Use [clearScheduledDate] = true to explicitly set scheduledDate to null.
  /// Use [clearScheduledTime] = true to explicitly set scheduledTime to null.
  TeamMatch copyWith({
    int? matchId,
    int? roundNumber,
    String? stage,
    String? groupName,
    Team? teamHome,
    Team? teamAway,
    bool? isBye,
    MatchStatus? status,
    List<int>? dependsOn,
    int? feedsIntoMatch,
    MatchResult? result,
    bool clearResult = false,
    String? matchLabel,
    String? phase,
    int? reverseOf,
    DateTime? scheduledDate,
    bool clearScheduledDate = false,
    String? scheduledTime,
    bool clearScheduledTime = false,
    bool? isThirdPlaceMatch,
    bool? isWalkover,
  }) {
    return TeamMatch(
      matchId: matchId ?? this.matchId,
      roundNumber: roundNumber ?? this.roundNumber,
      stage: stage ?? this.stage,
      groupName: groupName ?? this.groupName,
      teamHome: teamHome ?? this.teamHome,
      teamAway: teamAway ?? this.teamAway,
      isBye: isBye ?? this.isBye,
      status: status ?? this.status,
      dependsOn: dependsOn ?? this.dependsOn,
      feedsIntoMatch: feedsIntoMatch ?? this.feedsIntoMatch,
      result: clearResult ? null : (result ?? this.result),
      matchLabel: matchLabel ?? this.matchLabel,
      phase: phase ?? this.phase,
      reverseOf: reverseOf ?? this.reverseOf,
      scheduledDate:
          clearScheduledDate ? null : (scheduledDate ?? this.scheduledDate),
      scheduledTime:
          clearScheduledTime ? null : (scheduledTime ?? this.scheduledTime),
      isThirdPlaceMatch: isThirdPlaceMatch ?? this.isThirdPlaceMatch,
      isWalkover: isWalkover ?? this.isWalkover,
    );
  }

  /// Generate a hash for quick comparison
  String get dataHash {
    final buffer = StringBuffer();
    buffer.write(matchId);
    buffer.write(status.toJson());
    buffer.write(teamHome.teamId);
    buffer.write(teamAway?.teamId ?? 0);
    buffer.write(result?.toJson().toString() ?? '');
    return buffer.toString().hashCode.toString();
  }

  /// Check if this match has the same data as another
  bool hasSameData(TeamMatch other) {
    return dataHash == other.dataHash;
  }
}

/// Round model (for round robin)
class Round {
  final int roundNumber;
  final String roundName;
  final String? phase;
  final String? groupName;
  final List<TeamMatch> matches;
  final RoundStatus status;
  final DateTime? scheduledDate;
  final String? scheduledTime; // Format: "5:30 AM"

  Round({
    required this.roundNumber,
    required this.roundName,
    this.phase,
    this.groupName,
    required this.matches,
    this.status = RoundStatus.tbd,
    this.scheduledDate,
    this.scheduledTime,
  });

  Map<String, dynamic> toJson() {
    return {
      'round_number': roundNumber,
      'round_name': roundName,
      if (phase != null) 'phase': phase,
      if (groupName != null) 'group_name': groupName,
      'matches': matches.map((m) => m.toJson()).toList(),
      'status': status.toJson(),
      if (scheduledDate != null)
        'scheduled_date': scheduledDate!.toIso8601String(),
      if (scheduledTime != null) 'scheduled_time': scheduledTime,
    };
  }

  factory Round.fromJson(Map<String, dynamic> json) {
    return Round(
      roundNumber: json['round_number'] as int,
      roundName: json['round_name'] as String,
      phase: json['phase'] as String?,
      groupName: json['group_name'] as String?,
      matches:
          (json['matches'] as List)
              .map((m) => TeamMatch.fromJson(m as Map<String, dynamic>))
              .toList(),
      status: RoundStatusExtension.fromJson(json['status'] as String?),
      scheduledDate:
          json['scheduled_date'] != null
              ? DateTime.parse(json['scheduled_date'] as String)
              : null,
      scheduledTime: json['scheduled_time'] as String?,
    );
  }

  /// Calculate progress (completed matches / total matches)
  String get progress {
    // Use isDone helper which includes finished, completed, AND walkover
    final completed = matches.where((m) => m.status.isDone).length;
    return '$completed/${matches.length}';
  }

  /// Copy with method for Round
  Round copyWith({
    int? roundNumber,
    String? roundName,
    String? phase,
    String? groupName,
    List<TeamMatch>? matches,
    RoundStatus? status,
    DateTime? scheduledDate,
    String? scheduledTime,
  }) {
    return Round(
      roundNumber: roundNumber ?? this.roundNumber,
      roundName: roundName ?? this.roundName,
      phase: phase ?? this.phase,
      groupName: groupName ?? this.groupName,
      matches: matches ?? this.matches,
      status: status ?? this.status,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      scheduledTime: scheduledTime ?? this.scheduledTime,
    );
  }

  /// Generate a hash for quick comparison
  String get dataHash {
    final buffer = StringBuffer();
    buffer.write(roundNumber);
    buffer.write(status.toJson());
    for (var match in matches) {
      buffer.write(match.dataHash);
    }
    return buffer.toString().hashCode.toString();
  }

  /// Check if this round has the same data as another
  bool hasSameData(Round other) {
    return dataHash == other.dataHash;
  }
}

/// Stage model (for knockout)
class Stage {
  final int stageNumber;
  final String stageName;
  final List<TeamMatch> matches;
  final RoundStatus status;
  final DateTime? scheduledDate;
  final String? scheduledTime;

  Stage({
    required this.stageNumber,
    required this.stageName,
    required this.matches,
    this.status = RoundStatus.tbd,
    this.scheduledDate,
    this.scheduledTime,
  });

  Map<String, dynamic> toJson() {
    return {
      'stage_number': stageNumber,
      'stage_name': stageName,
      'matches': matches.map((m) => m.toJson()).toList(),
      'status': status.toJson(),
      'scheduled_date': scheduledDate?.toIso8601String(),
      'scheduled_time': scheduledTime,
    };
  }

  factory Stage.fromJson(Map<String, dynamic> json) {
    return Stage(
      stageNumber: json['stage_number'] as int,
      stageName: json['stage_name'] as String,
      matches:
          (json['matches'] as List)
              .map((m) => TeamMatch.fromJson(m as Map<String, dynamic>))
              .toList(),
      status: RoundStatusExtension.fromJson(json['status'] as String?),
      scheduledDate:
          json['scheduled_date'] != null
              ? DateTime.parse(json['scheduled_date'] as String)
              : null,
      scheduledTime: json['scheduled_time'] as String?,
    );
  }

  Stage copyWith({
    int? stageNumber,
    String? stageName,
    List<TeamMatch>? matches,
    RoundStatus? status,
    DateTime? scheduledDate,
    String? scheduledTime,
  }) {
    return Stage(
      stageNumber: stageNumber ?? this.stageNumber,
      stageName: stageName ?? this.stageName,
      matches: matches ?? this.matches,
      status: status ?? this.status,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      scheduledTime: scheduledTime ?? this.scheduledTime,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // CONVENIENCE GETTERS - Progress tracking and match access
  // ═══════════════════════════════════════════════════════════════════════════

  /// Get total number of matches in this stage
  int get totalMatches => matches.length;

  /// Get number of completed matches (finished, completed, or walkover)
  int get completedMatches {
    return matches.where((m) => m.status.isDone || m.isBye).length;
  }

  /// Get number of remaining matches (excluding BYEs)
  int get remainingMatches {
    return matches.where((m) => !m.status.isDone && !m.isBye).length;
  }

  /// Get completion percentage (0.0 - 1.0)
  double get completionPercentage {
    if (totalMatches == 0) return 0.0;
    return completedMatches / totalMatches;
  }

  /// Get progress string (e.g., "4/6")
  String get progress => '$completedMatches/$totalMatches';

  /// Check if all stage matches are completed
  bool get isCompleted => totalMatches > 0 && remainingMatches == 0;

  /// Check if any matches have been played
  bool get hasStarted => matches.any((m) => m.status.isDone);

  /// Check if stage is in progress (some but not all matches completed)
  bool get isInProgress => hasStarted && !isCompleted;

  /// Get match by its matchId
  TeamMatch? getMatchById(int matchId) {
    return matches.where((m) => m.matchId == matchId).firstOrNull;
  }

  /// Get matches by their status
  List<TeamMatch> getMatchesByStatus(MatchStatus status) {
    return matches.where((m) => m.status == status).toList();
  }

  /// Get all matches for a specific team
  List<TeamMatch> getMatchesForTeam(Team team) {
    return matches
        .where(
          (m) =>
              m.teamHome.teamId == team.teamId ||
              m.teamAway?.teamId == team.teamId,
        )
        .toList();
  }

  /// Get the next unplayed match (first match that is not done and not a BYE)
  TeamMatch? get nextMatch {
    return matches.where((m) => !m.status.isDone && !m.isBye).firstOrNull;
  }

  /// Check if this is the final stage
  bool get isFinal =>
      stageName.toLowerCase().contains('final') &&
      !stageName.toLowerCase().contains('semi') &&
      !stageName.toLowerCase().contains('quarter');

  /// Check if this is a semi-final stage
  bool get isSemiFinal => stageName.toLowerCase().contains('semi');

  // ═══════════════════════════════════════════════════════════════════════════
  // DATA COMPARISON
  // ═══════════════════════════════════════════════════════════════════════════

  /// Generate a hash for quick comparison
  String get dataHash {
    final buffer = StringBuffer();
    buffer.write(stageNumber);
    buffer.write(status.toJson());
    for (var match in matches) {
      buffer.write(match.dataHash);
    }
    return buffer.toString().hashCode.toString();
  }

  /// Check if this stage has the same data as another
  bool hasSameData(Stage other) {
    return dataHash == other.dataHash;
  }
}

/// Standing model
class Standing {
  final int teamId;
  final String teamName;
  int rank;
  int matchesPlayed;
  int matchesWon;
  int matchesDrawn;
  int matchesLost;
  int matchesCancelled;
  int setsWon;
  int setsLost;
  int gamesWon;
  int gamesLost;
  int goalDifference;
  int points;

  Standing({
    required this.teamId,
    required this.teamName,
    this.rank = 0,
    this.matchesPlayed = 0,
    this.matchesWon = 0,
    this.matchesDrawn = 0,
    this.matchesLost = 0,
    this.matchesCancelled = 0,
    this.setsWon = 0,
    this.setsLost = 0,
    this.gamesWon = 0,
    this.gamesLost = 0,
    this.goalDifference = 0,
    this.points = 0,
  });

  Map<String, dynamic> toJson() {
    return {
      'team_id': teamId,
      'team_name': teamName,
      'rank': rank,
      'matches_played': matchesPlayed,
      'matches_won': matchesWon,
      'matches_drawn': matchesDrawn,
      'matches_lost': matchesLost,
      'matches_cancelled': matchesCancelled,
      'sets_won': setsWon,
      'sets_lost': setsLost,
      'games_won': gamesWon,
      'games_lost': gamesLost,
      'goal_difference': goalDifference,
      'points': points,
    };
  }

  factory Standing.fromJson(Map<String, dynamic> json) {
    return Standing(
      teamId: json['team_id'] as int,
      teamName: json['team_name'] as String,
      rank: json['rank'] as int? ?? 0,
      matchesPlayed: json['matches_played'] as int? ?? 0,
      matchesWon: json['matches_won'] as int? ?? 0,
      matchesDrawn: json['matches_drawn'] as int? ?? 0,
      matchesLost: json['matches_lost'] as int? ?? 0,
      matchesCancelled: json['matches_cancelled'] as int? ?? 0,
      setsWon: json['sets_won'] as int? ?? 0,
      setsLost: json['sets_lost'] as int? ?? 0,
      gamesWon: json['games_won'] as int? ?? 0,
      gamesLost: json['games_lost'] as int? ?? 0,
      goalDifference: json['goal_difference'] as int? ?? 0,
      points: json['points'] as int? ?? 0,
    );
  }
}

/// Group model (for group+knockout)
class Group {
  final String groupName;
  final String groupLetter;
  final List<Team> teams;
  final List<Round> rounds;
  List<Standing>? standings;
  final RoundStatus status;
  final DateTime? scheduledDate;
  final String? scheduledTime;
  final List<TeamMatch>? tieBreakerMatches;
  final bool hasPendingTieBreakers;

  Group({
    required this.groupName,
    required this.groupLetter,
    required this.teams,
    required this.rounds,
    this.standings,
    this.status = RoundStatus.tbd,
    this.scheduledDate,
    this.scheduledTime,
    this.tieBreakerMatches,
    this.hasPendingTieBreakers = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'group_name': groupName,
      'group_letter': groupLetter,
      'teams': teams.map((t) => t.toJson()).toList(),
      'rounds': rounds.map((r) => r.toJson()).toList(),
      if (standings != null)
        'standings': standings!.map((s) => s.toJson()).toList(),
      'status': status.toString().split('.').last,
      if (scheduledDate != null)
        'scheduled_date': scheduledDate!.toIso8601String(),
      if (scheduledTime != null) 'scheduled_time': scheduledTime,
      if (tieBreakerMatches != null)
        'tie_breaker_matches':
            tieBreakerMatches!.map((m) => m.toJson()).toList(),
      'has_pending_tie_breakers': hasPendingTieBreakers,
    };
  }

  factory Group.fromJson(Map<String, dynamic> json) {
    return Group(
      groupName: json['group_name'] as String,
      groupLetter: json['group_letter'] as String,
      teams:
          (json['teams'] as List)
              .map((t) => Team.fromJson(t as Map<String, dynamic>))
              .toList(),
      rounds:
          (json['rounds'] as List)
              .map((r) => Round.fromJson(r as Map<String, dynamic>))
              .toList(),
      standings:
          json['standings'] != null
              ? (json['standings'] as List)
                  .map((s) => Standing.fromJson(s as Map<String, dynamic>))
                  .toList()
              : null,
      status: _parseRoundStatus(json['status']),
      scheduledDate:
          json['scheduled_date'] != null
              ? DateTime.parse(json['scheduled_date'] as String)
              : null,
      scheduledTime: json['scheduled_time'] as String?,
      tieBreakerMatches:
          json['tie_breaker_matches'] != null
              ? (json['tie_breaker_matches'] as List)
                  .map((m) => TeamMatch.fromJson(m as Map<String, dynamic>))
                  .toList()
              : null,
      hasPendingTieBreakers: json['has_pending_tie_breakers'] as bool? ?? false,
    );
  }

  Group copyWith({
    String? groupName,
    String? groupLetter,
    List<Team>? teams,
    List<Round>? rounds,
    List<Standing>? standings,
    RoundStatus? status,
    DateTime? scheduledDate,
    String? scheduledTime,
    List<TeamMatch>? tieBreakerMatches,
    bool? hasPendingTieBreakers,
  }) {
    return Group(
      groupName: groupName ?? this.groupName,
      groupLetter: groupLetter ?? this.groupLetter,
      teams: teams ?? this.teams,
      rounds: rounds ?? this.rounds,
      standings: standings ?? this.standings,
      status: status ?? this.status,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      tieBreakerMatches: tieBreakerMatches ?? this.tieBreakerMatches,
      hasPendingTieBreakers:
          hasPendingTieBreakers ?? this.hasPendingTieBreakers,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // CONVENIENCE GETTERS - Flat access to matches without traversing rounds
  // ═══════════════════════════════════════════════════════════════════════════

  /// Get all matches from all rounds as a flat list (ordered by round)
  ///
  /// This provides simple access pattern: `group.allMatches` instead of
  /// having to iterate `group.rounds.expand((r) => r.matches)`
  List<TeamMatch> get allMatches {
    return rounds.expand((round) => round.matches).toList();
  }

  /// Get total number of matches in this group
  int get totalMatches => allMatches.length;

  /// Get number of completed matches (finished, completed, or walkover)
  int get completedMatches {
    return allMatches.where((m) => m.status.isDone).length;
  }

  /// Get number of remaining matches
  int get remainingMatches => totalMatches - completedMatches;

  /// Get completion percentage (0.0 - 1.0)
  double get completionPercentage {
    if (totalMatches == 0) return 0.0;
    return completedMatches / totalMatches;
  }

  /// Get progress string (e.g., "4/6")
  String get progress => '$completedMatches/$totalMatches';

  /// Check if all group matches are completed
  bool get isCompleted => totalMatches > 0 && completedMatches == totalMatches;

  /// Check if any matches have been played
  bool get hasStarted => completedMatches > 0;

  /// Check if group is in progress (some but not all matches completed)
  bool get isInProgress => hasStarted && !isCompleted;

  /// Get matches by their status
  List<TeamMatch> getMatchesByStatus(MatchStatus status) {
    return allMatches.where((m) => m.status == status).toList();
  }

  /// Get the match at a specific index across all rounds (0-based)
  TeamMatch? getMatchByIndex(int index) {
    final matches = allMatches;
    if (index < 0 || index >= matches.length) return null;
    return matches[index];
  }

  /// Get match by its matchId
  TeamMatch? getMatchById(int matchId) {
    return allMatches.where((m) => m.matchId == matchId).firstOrNull;
  }

  /// Get all matches for a specific team
  List<TeamMatch> getMatchesForTeam(Team team) {
    return allMatches
        .where(
          (m) =>
              m.teamHome.teamId == team.teamId ||
              m.teamAway?.teamId == team.teamId,
        )
        .toList();
  }

  /// Get the next unplayed match (first match that is not done)
  TeamMatch? get nextMatch {
    return allMatches.where((m) => !m.status.isDone && !m.isBye).firstOrNull;
  }

  /// Get total number of rounds
  int get totalRounds => rounds.length;

  // ═══════════════════════════════════════════════════════════════════════════
  // UTILITY METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Helper method to safely parse RoundStatus from JSON

  static RoundStatus _parseRoundStatus(dynamic statusValue) {
    if (statusValue == null) return RoundStatus.tbd;

    try {
      final statusString = statusValue.toString();
      return RoundStatus.values.firstWhere(
        (e) => e.toString().split('.').last == statusString,
        orElse: () => RoundStatus.tbd,
      );
    } catch (e) {
      return RoundStatus.tbd;
    }
  }

  /// Generate a hash for quick comparison
  String get dataHash {
    final buffer = StringBuffer();
    buffer.write(groupLetter);
    buffer.write(status.toJson());
    for (var round in rounds) {
      buffer.write(round.dataHash);
    }
    return buffer.toString().hashCode.toString();
  }

  /// Check if this group has the same data as another
  bool hasSameData(Group other) {
    return dataHash == other.dataHash;
  }
}

/// Final standing for completed tournaments
class FinalStanding {
  final int position;
  final Team team;
  final String
  source; // "knockout_winner", "knockout_runnerup", "group_stage", etc.
  final int totalWins;
  final int totalLosses;
  final int totalPoints;
  final int goalDifference;

  const FinalStanding({
    required this.position,
    required this.team,
    required this.source,
    this.totalWins = 0,
    this.totalLosses = 0,
    this.totalPoints = 0,
    this.goalDifference = 0,
  });

  Map<String, dynamic> toJson() {
    return {
      'position': position,
      'team': team.toJson(),
      'source': source,
      'total_wins': totalWins,
      'total_losses': totalLosses,
      'total_points': totalPoints,
      'goal_difference': goalDifference,
    };
  }

  factory FinalStanding.fromJson(Map<String, dynamic> json) {
    return FinalStanding(
      position: json['position'] as int,
      team: Team.fromJson(json['team'] as Map<String, dynamic>),
      source: json['source'] as String? ?? 'unknown',
      totalWins: json['total_wins'] as int? ?? 0,
      totalLosses: json['total_losses'] as int? ?? 0,
      totalPoints: json['total_points'] as int? ?? 0,
      goalDifference: json['goal_difference'] as int? ?? 0,
    );
  }
}

/// Main tournament state model
class TeamTournamentState {
  final int? tournamentId;
  final String? tournamentCode;
  final String tournamentName;
  final String? descriptionEn;
  final String? descriptionAr;
  final TeamTournamentType tournamentType;
  final List<Team> teams;
  final int setsPerMatch;
  final GamesFormat gamesFormat;
  final Map<int, GamesFormat>? mixedFormatConfig;
  final int matchesPerPairing; // 1 or 2, for round robin
  final List<Round>? rounds;
  final List<Stage>? stages;
  final List<Group>? groups;
  final Map<String, List<Standing>>? standings;
  final String status; // 'draft', 'active', 'completed'
  final DateTime createdAt;
  final String? userRole;
  final String? gameCode;
  final DateTime? scheduledDate;
  final String? scheduledTime;
  final TournamentStatus tournamentStatus;
  final DateTime? completedAt;
  final Team? winner;
  final List<FinalStanding>? finalStandings;

  /// Group size preference: 'prefer4', 'prefer3', 'mix' (auto-optimize)
  final String groupSizePreference;

  /// Number of teams that advance from each group (1 or 2)
  final int teamsAdvancePerGroup;

  TeamTournamentState({
    this.tournamentId,
    this.tournamentCode,
    required this.tournamentName,
    this.descriptionEn,
    this.descriptionAr,
    required this.tournamentType,
    required this.teams,
    required this.setsPerMatch,
    required this.gamesFormat,
    this.mixedFormatConfig,
    this.matchesPerPairing = 1,
    this.rounds,
    this.stages,
    this.groups,
    this.standings,
    this.status = 'draft',
    required this.createdAt,
    this.userRole,
    this.gameCode,
    this.scheduledDate,
    this.scheduledTime,
    this.tournamentStatus = TournamentStatus.draft,
    this.completedAt,
    this.winner,
    this.finalStandings,
    this.groupSizePreference = 'prefer4',
    this.teamsAdvancePerGroup = 2,
  });

  Map<String, dynamic> toJson() {
    return {
      if (tournamentId != null) 'tournament_id': tournamentId,
      if (tournamentCode != null) 'tournament_code': tournamentCode,
      'tournament_name': tournamentName,
      if (descriptionEn != null) 'description_en': descriptionEn,
      if (descriptionAr != null) 'description_ar': descriptionAr,
      'tournament_type': tournamentType.toJson(),
      'teams': teams.map((t) => t.toJson()).toList(),
      'sets_per_match': setsPerMatch,
      'games_format': gamesFormat.toJson(),
      if (mixedFormatConfig != null)
        'mixed_format_config': mixedFormatConfig!.map(
          (k, v) => MapEntry(k.toString(), v.toJson()),
        ),
      'matches_per_pairing': matchesPerPairing,
      if (rounds != null) 'rounds': rounds!.map((r) => r.toJson()).toList(),
      if (stages != null) 'stages': stages!.map((s) => s.toJson()).toList(),
      if (groups != null) 'groups': groups!.map((g) => g.toJson()).toList(),
      if (standings != null)
        'standings': standings!.map(
          (k, v) => MapEntry(k, v.map((s) => s.toJson()).toList()),
        ),
      'status': status,
      'created_at': createdAt.toIso8601String(),
      if (userRole != null) 'user_role': userRole,
      if (gameCode != null) 'game_code': gameCode,
      if (scheduledDate != null)
        'scheduled_date': scheduledDate!.toIso8601String(),
      if (scheduledTime != null) 'scheduled_time': scheduledTime,
      'tournament_status': tournamentStatus.toJson(),
      if (completedAt != null) 'completed_at': completedAt!.toIso8601String(),
      if (winner != null) 'winner': winner!.toJson(),
      if (finalStandings != null)
        'final_standings': finalStandings!.map((s) => s.toJson()).toList(),
      'group_size_preference': groupSizePreference,
      'teams_advance_per_group': teamsAdvancePerGroup,
    };
  }

  factory TeamTournamentState.fromJson(Map<String, dynamic> json) {
    return TeamTournamentState(
      tournamentId: json['tournament_id'] as int?,
      tournamentCode: json['tournament_code'] as String?,
      tournamentName: json['tournament_name'] as String,
      descriptionEn: json['description_en'] as String?,
      descriptionAr: json['description_ar'] as String?,
      tournamentType: TeamTournamentTypeExtension.fromJson(
        json['tournament_type'] as String,
      ),
      teams:
          (json['teams'] as List)
              .map((t) => Team.fromJson(t as Map<String, dynamic>))
              .toList(),
      setsPerMatch: json['sets_per_match'] as int,
      gamesFormat: GamesFormatExtension.fromJson(
        json['games_format'] as String,
      ),
      mixedFormatConfig:
          json['mixed_format_config'] != null
              ? (json['mixed_format_config'] as Map<String, dynamic>).map(
                (k, v) => MapEntry(
                  int.parse(k),
                  GamesFormatExtension.fromJson(v as String),
                ),
              )
              : null,
      matchesPerPairing: json['matches_per_pairing'] as int? ?? 1,
      rounds:
          json['rounds'] != null
              ? (json['rounds'] as List)
                  .map((r) => Round.fromJson(r as Map<String, dynamic>))
                  .toList()
              : null,
      stages:
          json['stages'] != null
              ? (json['stages'] as List)
                  .map((s) => Stage.fromJson(s as Map<String, dynamic>))
                  .toList()
              : null,
      groups:
          json['groups'] != null
              ? (json['groups'] as List)
                  .map((g) => Group.fromJson(g as Map<String, dynamic>))
                  .toList()
              : null,
      standings:
          json['standings'] != null
              ? (json['standings'] as Map<String, dynamic>).map(
                (k, v) => MapEntry(
                  k,
                  (v as List)
                      .map((s) => Standing.fromJson(s as Map<String, dynamic>))
                      .toList(),
                ),
              )
              : null,
      status: json['status'] as String? ?? 'draft',
      createdAt: DateTime.parse(json['created_at'] as String),
      userRole: json['user_role'] as String?,
      gameCode: json['game_code'] as String?,
      scheduledDate:
          json['scheduled_date'] != null
              ? DateTime.parse(json['scheduled_date'] as String)
              : null,
      scheduledTime: json['scheduled_time'] as String?,
      tournamentStatus: TournamentStatusExtension.fromJson(
        json['tournament_status'] as String?,
      ),
      completedAt:
          json['completed_at'] != null
              ? DateTime.parse(json['completed_at'] as String)
              : null,
      winner:
          json['winner'] != null
              ? Team.fromJson(json['winner'] as Map<String, dynamic>)
              : null,
      finalStandings:
          json['final_standings'] != null
              ? (json['final_standings'] as List)
                  .map((s) => FinalStanding.fromJson(s as Map<String, dynamic>))
                  .toList()
              : null,
      groupSizePreference:
          json['group_size_preference'] as String? ?? 'prefer4',
      teamsAdvancePerGroup: json['teams_advance_per_group'] as int? ?? 2,
    );
  }

  TeamTournamentState copyWith({
    int? tournamentId,
    String? tournamentCode,
    String? tournamentName,
    String? descriptionEn,
    String? descriptionAr,
    TeamTournamentType? tournamentType,
    List<Team>? teams,
    int? setsPerMatch,
    GamesFormat? gamesFormat,
    Map<int, GamesFormat>? mixedFormatConfig,
    int? matchesPerPairing,
    List<Round>? rounds,
    List<Stage>? stages,
    List<Group>? groups,
    Map<String, List<Standing>>? standings,
    String? status,
    DateTime? createdAt,
    String? userRole,
    String? gameCode,
    DateTime? scheduledDate,
    String? scheduledTime,
    TournamentStatus? tournamentStatus,
    DateTime? completedAt,
    Team? winner,
    List<FinalStanding>? finalStandings,
    String? groupSizePreference,
    int? teamsAdvancePerGroup,
  }) {
    return TeamTournamentState(
      tournamentId: tournamentId ?? this.tournamentId,
      tournamentCode: tournamentCode ?? this.tournamentCode,
      tournamentName: tournamentName ?? this.tournamentName,
      descriptionEn: descriptionEn ?? this.descriptionEn,
      descriptionAr: descriptionAr ?? this.descriptionAr,
      tournamentType: tournamentType ?? this.tournamentType,
      teams: teams ?? this.teams,
      setsPerMatch: setsPerMatch ?? this.setsPerMatch,
      gamesFormat: gamesFormat ?? this.gamesFormat,
      mixedFormatConfig: mixedFormatConfig ?? this.mixedFormatConfig,
      matchesPerPairing: matchesPerPairing ?? this.matchesPerPairing,
      rounds: rounds ?? this.rounds,
      stages: stages ?? this.stages,
      groups: groups ?? this.groups,
      standings: standings ?? this.standings,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      userRole: userRole ?? this.userRole,
      gameCode: gameCode ?? this.gameCode,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      tournamentStatus: tournamentStatus ?? this.tournamentStatus,
      completedAt: completedAt ?? this.completedAt,
      winner: winner ?? this.winner,
      finalStandings: finalStandings ?? this.finalStandings,
      groupSizePreference: groupSizePreference ?? this.groupSizePreference,
      teamsAdvancePerGroup: teamsAdvancePerGroup ?? this.teamsAdvancePerGroup,
    );
  }

  /// Generate a hash of the tournament data for quick comparison
  /// This is used to detect if the tournament data has actually changed
  /// without doing deep equality checks on all nested objects
  String get dataHash {
    // Create a simple hash based on key changing fields
    final buffer = StringBuffer();
    buffer.write(tournamentName);
    buffer.write(status);
    buffer.write(tournamentStatus.toJson());
    buffer.write(teams.length);

    // Hash rounds
    if (rounds != null) {
      for (var round in rounds!) {
        buffer.write(round.status.toJson());
        for (var match in round.matches) {
          buffer.write(match.status.toJson());
          buffer.write(match.result?.toJson().toString() ?? '');
        }
      }
    }

    // Hash stages
    if (stages != null) {
      for (var stage in stages!) {
        buffer.write(stage.status.toJson());
        for (var match in stage.matches) {
          buffer.write(match.status.toJson());
          buffer.write(match.teamHome.teamId);
          buffer.write(match.teamAway?.teamId ?? 0);
          buffer.write(match.result?.toJson().toString() ?? '');
        }
      }
    }

    // Hash groups
    if (groups != null) {
      for (var group in groups!) {
        buffer.write(group.status.toJson());
        for (var round in group.rounds) {
          buffer.write(round.status.toJson());
          for (var match in round.matches) {
            buffer.write(match.status.toJson());
            buffer.write(match.result?.toJson().toString() ?? '');
          }
        }
      }
    }

    // Hash teams (for edits)
    for (var team in teams) {
      buffer.write(team.teamName);
      buffer.write(team.player1);
      buffer.write(team.player2);
    }

    return buffer.toString().hashCode.toString();
  }

  /// Check if this tournament has the same data as another
  /// Uses dataHash for efficient comparison
  bool hasSameData(TeamTournamentState other) {
    return dataHash == other.dataHash;
  }
}
