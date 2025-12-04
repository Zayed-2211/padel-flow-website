import 'mixer_tournament_models.dart';
import 'team_tournament_models.dart';

/// Unified tournament wrapper to handle both mixer and team tournaments
class UnifiedTournament {
  final String type; // 'mixer' or 'team'
  final dynamic tournament; // TournamentState or TeamTournamentState
  final dynamic id; // int or String depending on type
  final DateTime? createdAt;
  final String? gameCode;
  final String? userRole;
  final bool isFinished;
  final String displayName;
  final int playerCount;
  final int totalMatches;
  final int completedMatches;
  final String? winnerName; // Winner team/player name for completed tournaments
  final DateTime? completedAt; // When tournament was completed

  UnifiedTournament({
    required this.type,
    required this.tournament,
    this.id,
    this.createdAt,
    this.gameCode,
    this.userRole,
    required this.isFinished,
    required this.displayName,
    required this.playerCount,
    required this.totalMatches,
    required this.completedMatches,
    this.winnerName,
    this.completedAt,
  });

  factory UnifiedTournament.fromMixer(TournamentState mixer) {
    final completedMatches =
        mixer.schedule
            .where((m) => m.status == 'done' || m.status == 'skipped')
            .length;

    return UnifiedTournament(
      type: 'mixer',
      tournament: mixer,
      id: mixer.id,
      createdAt:
          mixer.id != null
              ? DateTime.fromMillisecondsSinceEpoch(mixer.id!)
              : null,
      gameCode: mixer.gameCode,
      userRole: mixer.userRole,
      isFinished: mixer.isFinished,
      displayName: 'Mixer Tournament',
      playerCount: mixer.players.length,
      totalMatches: mixer.schedule.length,
      completedMatches: completedMatches,
    );
  }

  factory UnifiedTournament.fromTeam(TeamTournamentState team) {
    // Count total and completed matches
    int totalMatches = 0;
    int completedMatches = 0;

    // Count from rounds (round robin)
    for (var round in team.rounds ?? <Round>[]) {
      totalMatches = totalMatches + round.matches.length;
      completedMatches =
          completedMatches +
          round.matches.where((m) => m.status == MatchStatus.completed).length;
    }

    // Count from stages (knockout)
    for (var stage in team.stages ?? <Stage>[]) {
      totalMatches = totalMatches + stage.matches.length;
      completedMatches =
          completedMatches +
          stage.matches.where((m) => m.status == MatchStatus.completed).length;
    }

    // Count from groups (group stage)
    for (var group in team.groups ?? <Group>[]) {
      for (var round in group.rounds) {
        totalMatches = totalMatches + round.matches.length;
        completedMatches =
            completedMatches +
            round.matches
                .where((m) => m.status == MatchStatus.completed)
                .length;
      }
    }

    // Use tournamentStatus enum for completion check
    final isFinished = team.tournamentStatus.isCompleted;

    // Get winner name if tournament is completed
    String? winnerName;
    if (isFinished && team.winner != null) {
      winnerName = team.winner!.teamName;
    }

    return UnifiedTournament(
      type: 'team',
      tournament: team,
      id: team.tournamentId,
      createdAt: team.createdAt,
      gameCode: team.tournamentCode,
      userRole: team.userRole,
      isFinished: isFinished,
      displayName: team.tournamentName,
      playerCount: team.teams.length * 2, // 2 players per team
      totalMatches: totalMatches,
      completedMatches: completedMatches,
      winnerName: winnerName,
      completedAt: team.completedAt,
    );
  }
}
