import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_theme.dart';
import 'models/team_tournament_models.dart';

/// Team Detail Screen - Shows individual team statistics
class TeamTournamentTeamDetailScreen extends StatelessWidget {
  final String tournamentId;
  final String teamId;

  const TeamTournamentTeamDetailScreen({
    super.key,
    required this.tournamentId,
    required this.teamId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Team Details'),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('team_tournaments')
            .doc(tournamentId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline,
                      size: 64, color: AppTheme.errorRed),
                  const SizedBox(height: AppTheme.spacingMedium),
                  Text('Error: ${snapshot.error}'),
                ],
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('Tournament not found'));
          }

          final data = snapshot.data!.data()!;
          final tournament = TeamTournament.fromJson(data);

          final team = tournament.teams.firstWhere(
            (t) => t.teamId == teamId,
            orElse: () => TeamTournamentTeam(
              teamId: teamId,
              teamNumber: 0,
              teamName: 'Unknown',
              player1Name: '',
              player2Name: '',
            ),
          );

          final standing = tournament.standings.firstWhere(
            (s) => s.teamId == teamId,
            orElse: () => TeamStanding(teamId: teamId, position: 0),
          );

          // Get team's matches
          final teamMatches = tournament.matches
              .where((m) => m.homeTeamId == teamId || m.awayTeamId == teamId)
              .toList();

          final completedMatches =
              teamMatches.where((m) => m.status == 'completed').toList();
          final upcomingMatches =
              teamMatches.where((m) => m.status != 'completed').toList();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Team header
                _buildTeamHeader(team, standing),
                const SizedBox(height: AppTheme.spacingLarge),

                // Statistics cards
                _buildStatisticsCards(standing, completedMatches, team),
                const SizedBox(height: AppTheme.spacingLarge),

                // Form guide
                if (standing.form.isNotEmpty) ...[
                  _buildFormSection(standing.form),
                  const SizedBox(height: AppTheme.spacingLarge),
                ],

                // Fixtures
                if (upcomingMatches.isNotEmpty) ...[
                  _buildFixturesSection(tournament, upcomingMatches, team),
                  const SizedBox(height: AppTheme.spacingLarge),
                ],

                // Results
                if (completedMatches.isNotEmpty) ...[
                  _buildResultsSection(tournament, completedMatches, team),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTeamHeader(TeamTournamentTeam team, TeamStanding standing) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLarge),
        child: Column(
          children: [
            // Team icon
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppTheme.primaryTeal.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.groups,
                size: 40,
                color: AppTheme.primaryTeal,
              ),
            ),
            const SizedBox(height: AppTheme.spacingMedium),

            // Team name
            Text(
              team.teamName,
              style: AppTheme.heroText,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingSmall),

            // Players
            if (team.player1Name.isNotEmpty && team.player2Name.isNotEmpty) ...[
              Text(
                '${team.player1Name} • ${team.player2Name}',
                style: AppTheme.bodyText.copyWith(
                  color: AppTheme.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTheme.spacingMedium),
            ],

            // Position badge
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingMedium,
                vertical: AppTheme.spacingSmall,
              ),
              decoration: BoxDecoration(
                color: _getPositionColor(standing.position).withOpacity(0.2),
                borderRadius: BorderRadius.circular(AppTheme.borderRadiusLarge),
                border: Border.all(
                  color: _getPositionColor(standing.position),
                  width: 2,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _getPositionIcon(standing.position),
                    color: _getPositionColor(standing.position),
                    size: 20,
                  ),
                  const SizedBox(width: AppTheme.spacingSmall),
                  Text(
                    '${_getPositionSuffix(standing.position)} Place',
                    style: AppTheme.titleText.copyWith(
                      color: _getPositionColor(standing.position),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getPositionColor(int position) {
    if (position == 1) return AppTheme.successGreen;
    if (position == 2) return AppTheme.infoBlue;
    if (position == 3) return AppTheme.warningAmber;
    return AppTheme.textSecondary;
  }

  IconData _getPositionIcon(int position) {
    if (position <= 3) return Icons.emoji_events;
    return Icons.leaderboard;
  }

  String _getPositionSuffix(int position) {
    if (position == 1) return '1st';
    if (position == 2) return '2nd';
    if (position == 3) return '3rd';
    return '${position}th';
  }

  Widget _buildStatisticsCards(
    TeamStanding standing,
    List<TeamTournamentMatch> completedMatches,
    TeamTournamentTeam team,
  ) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Points',
                '${standing.points}',
                Icons.star,
                AppTheme.primaryTeal,
              ),
            ),
            const SizedBox(width: AppTheme.spacingMedium),
            Expanded(
              child: _buildStatCard(
                'Matches',
                '${standing.matchesPlayed}',
                Icons.sports,
                AppTheme.infoBlue,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingMedium),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Won',
                '${standing.matchesWon}',
                Icons.check_circle,
                AppTheme.successGreen,
              ),
            ),
            const SizedBox(width: AppTheme.spacingMedium),
            Expanded(
              child: _buildStatCard(
                'Lost',
                '${standing.matchesLost}',
                Icons.cancel,
                AppTheme.errorRed,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingMedium),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Sets',
                '${standing.setsWon}/${standing.setsLost}',
                Icons.filter_1,
                AppTheme.warningAmber,
              ),
            ),
            const SizedBox(width: AppTheme.spacingMedium),
            Expanded(
              child: _buildStatCard(
                'Set Diff',
                '${standing.setDifference >= 0 ? '+' : ''}${standing.setDifference}',
                Icons.trending_up,
                standing.setDifference >= 0
                    ? AppTheme.successGreen
                    : AppTheme.errorRed,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingMedium),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Games',
                '${standing.gamesWon}/${standing.gamesLost}',
                Icons.filter_2,
                AppTheme.primaryTeal,
              ),
            ),
            const SizedBox(width: AppTheme.spacingMedium),
            Expanded(
              child: _buildStatCard(
                'Game Diff',
                '${standing.gameDifference >= 0 ? '+' : ''}${standing.gameDifference}',
                Icons.trending_up,
                standing.gameDifference >= 0
                    ? AppTheme.successGreen
                    : AppTheme.errorRed,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMedium),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: AppTheme.spacingSmall),
            Text(
              value,
              style: AppTheme.titleText.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: AppTheme.spacingXSmall),
            Text(
              label,
              style: AppTheme.labelText,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormSection(List<String> form) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Recent Form',
              style: AppTheme.titleText,
            ),
            const SizedBox(height: AppTheme.spacingMedium),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: form.map((result) {
                Color color;
                String label;
                switch (result) {
                  case 'W':
                    color = AppTheme.successGreen;
                    label = 'Win';
                    break;
                  case 'D':
                    color = AppTheme.textSecondary;
                    label = 'Draw';
                    break;
                  case 'L':
                    color = AppTheme.errorRed;
                    label = 'Loss';
                    break;
                  default:
                    color = AppTheme.textSecondary;
                    label = result;
                }

                return Column(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          result,
                          style: const TextStyle(
                            color: AppTheme.textLight,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingXSmall),
                    Text(label, style: AppTheme.labelText),
                  ],
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFixturesSection(
    TeamTournament tournament,
    List<TeamTournamentMatch> matches,
    TeamTournamentTeam team,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingSmall),
          child: Text(
            'Upcoming Fixtures',
            style: AppTheme.titleText,
          ),
        ),
        const SizedBox(height: AppTheme.spacingMedium),
        ...matches.map((match) => _buildMatchCard(tournament, match, team, false)),
      ],
    );
  }

  Widget _buildResultsSection(
    TeamTournament tournament,
    List<TeamTournamentMatch> matches,
    TeamTournamentTeam team,
  ) {
    // Sort by round descending (most recent first)
    final sortedMatches = matches.toList()
      ..sort((a, b) => b.roundNumber.compareTo(a.roundNumber));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingSmall),
          child: Text(
            'Results',
            style: AppTheme.titleText,
          ),
        ),
        const SizedBox(height: AppTheme.spacingMedium),
        ...sortedMatches.map((match) => _buildMatchCard(tournament, match, team, true)),
      ],
    );
  }

  Widget _buildMatchCard(
    TeamTournament tournament,
    TeamTournamentMatch match,
    TeamTournamentTeam currentTeam,
    bool isResult,
  ) {
    final isHome = match.homeTeamId == currentTeam.teamId;
    final opponentId = isHome ? match.awayTeamId : match.homeTeamId;

    final opponent = tournament.teams.firstWhere(
      (t) => t.teamId == opponentId,
      orElse: () => TeamTournamentTeam(
        teamId: opponentId,
        teamNumber: 0,
        teamName: 'Unknown',
        player1Name: '',
        player2Name: '',
      ),
    );

    final location = tournament.locations.firstWhere(
      (l) => l.locationId == match.locationId,
      orElse: () => TournamentLocation(
        locationId: match.locationId,
        locationName: 'Unknown',
      ),
    );

    final isWinner = isResult && match.winnerTeamId == currentTeam.teamId;
    final isLoser = isResult &&
        match.winnerTeamId != null &&
        match.winnerTeamId != currentTeam.teamId;

    Color? borderColor;
    if (isWinner) borderColor = AppTheme.successGreen;
    if (isLoser) borderColor = AppTheme.errorRed;

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMedium),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        side: borderColor != null
            ? BorderSide(color: borderColor, width: 2)
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spacingSmall,
                    vertical: AppTheme.spacingXSmall,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryTeal.withOpacity(0.2),
                    borderRadius:
                        BorderRadius.circular(AppTheme.borderRadiusSmall),
                  ),
                  child: Text(
                    'Round ${match.roundNumber}',
                    style: AppTheme.labelText.copyWith(
                      color: AppTheme.primaryTeal,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: AppTheme.spacingSmall),
                Icon(Icons.location_on, size: 12, color: AppTheme.textSecondary),
                const SizedBox(width: 4),
                Text(location.locationName, style: AppTheme.labelText),
                const Spacer(),
                if (isWinner)
                  const Icon(Icons.check_circle,
                      color: AppTheme.successGreen, size: 20),
                if (isLoser)
                  const Icon(Icons.cancel, color: AppTheme.errorRed, size: 20),
              ],
            ),
            const SizedBox(height: AppTheme.spacingMedium),
            Row(
              children: [
                Text(
                  isHome ? 'vs' : '@',
                  style: AppTheme.labelText.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: AppTheme.spacingSmall),
                Expanded(
                  child: Text(
                    opponent.teamName,
                    style: AppTheme.bodyText.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            if (isResult && match.set1 != null) ...[
              const SizedBox(height: AppTheme.spacingSmall),
              Row(
                children: [
                  if (match.set1 != null)
                    _buildSetScoreChip(match.set1!, isHome),
                  if (match.set2 != null) ...[
                    const SizedBox(width: AppTheme.spacingSmall),
                    _buildSetScoreChip(match.set2!, isHome),
                  ],
                  if (match.set3 != null && !match.set3!.isEmpty) ...[
                    const SizedBox(width: AppTheme.spacingSmall),
                    _buildSetScoreChip(match.set3!, isHome),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSetScoreChip(SetScore score, bool isHome) {
    final myScore = isHome ? score.home : score.away;
    final opponentScore = isHome ? score.away : score.home;
    final won = myScore > opponentScore;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spacingSmall,
        vertical: AppTheme.spacingXSmall,
      ),
      decoration: BoxDecoration(
        color: won
            ? AppTheme.successGreen.withOpacity(0.2)
            : AppTheme.errorRed.withOpacity(0.2),
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
        border: Border.all(
          color: won ? AppTheme.successGreen : AppTheme.errorRed,
        ),
      ),
      child: Text(
        '$myScore-$opponentScore',
        style: AppTheme.bodyText.copyWith(
          fontWeight: FontWeight.bold,
          color: won ? AppTheme.successGreen : AppTheme.errorRed,
        ),
      ),
    );
  }
}
