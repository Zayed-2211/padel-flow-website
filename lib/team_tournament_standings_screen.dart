import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_theme.dart';
import 'models/team_tournament_models.dart';

/// Team Tournament Standings Screen
class TeamTournamentStandingsScreen extends StatelessWidget {
  final String tournamentId;

  const TeamTournamentStandingsScreen({
    super.key,
    required this.tournamentId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Standings'),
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
            return const Center(
              child: Text('Tournament not found'),
            );
          }

          // Parse tournament data
          final data = snapshot.data!.data()!;
          final tournament = TeamTournament.fromJson(data);

          if (tournament.standings.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.leaderboard,
                      size: 64, color: AppTheme.textSecondary),
                  const SizedBox(height: AppTheme.spacingMedium),
                  const Text(
                    'No standings yet',
                    style: AppTheme.titleText,
                  ),
                  const SizedBox(height: AppTheme.spacingSmall),
                  Text(
                    'Standings will appear after matches are completed',
                    style: AppTheme.bodyTextSecondary,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Tournament info card
                _buildInfoCard(tournament),
                const SizedBox(height: AppTheme.spacingLarge),

                // Points system
                _buildPointsSystem(tournament),
                const SizedBox(height: AppTheme.spacingMedium),
                
                // Standings table
                _buildStandingsTable(tournament),
                
                const SizedBox(height: AppTheme.spacingLarge),
                
                // Legend
                _buildLegend(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoCard(TeamTournament tournament) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tournament.tournamentName,
              style: AppTheme.titleText.copyWith(
                color: AppTheme.primaryTeal,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppTheme.spacingSmall),
            Row(
              children: [
                _buildInfoItem(
                  Icons.groups,
                  '${tournament.teams.length} Teams',
                ),
                const SizedBox(width: AppTheme.spacingLarge),
                _buildInfoItem(
                  Icons.sports,
                  '${tournament.stats.completedMatches}/${tournament.stats.totalMatches} Matches',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppTheme.textSecondary),
        const SizedBox(width: AppTheme.spacingXSmall),
        Text(text, style: AppTheme.bodyTextSecondary),
      ],
    );
  }

  Widget _buildPointsSystem(TeamTournament tournament) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Points System',
              style: AppTheme.titleText,
            ),
            const SizedBox(height: AppTheme.spacingSmall),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildPointsItem(
                  'Win',
                  tournament.settings.pointsForWin,
                  AppTheme.successGreen,
                  Icons.emoji_events,
                ),
                _buildPointsItem(
                  'Draw',
                  tournament.settings.pointsForDraw,
                  AppTheme.warningAmber,
                  Icons.handshake,
                ),
                _buildPointsItem(
                  'Loss',
                  tournament.settings.pointsForLoss,
                  AppTheme.errorRed,
                  Icons.close,
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingMedium),
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingSmall),
              decoration: BoxDecoration(
                color: AppTheme.infoBlue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                border: Border.all(color: AppTheme.infoBlue.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, size: 16, color: AppTheme.infoBlue),
                  const SizedBox(width: AppTheme.spacingSmall),
                  Expanded(
                    child: Text(
                      'Tie-breaker: Sets won → Games won → Head-to-head',
                      style: AppTheme.labelText.copyWith(
                        color: AppTheme.infoBlue,
                        fontSize: 11,
                      ),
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

  Widget _buildPointsItem(String label, int points, Color color, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: AppTheme.spacingXSmall),
        Text(
          '$points pts',
          style: AppTheme.bodyText.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
            fontSize: 18,
          ),
        ),
        Text(
          label,
          style: AppTheme.labelText.copyWith(fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildStandingsTable(TeamTournament tournament) {
    return Card(
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingSmall),
            decoration: const BoxDecoration(
              color: AppTheme.surfaceDark,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(AppTheme.borderRadiusMedium),
                topRight: Radius.circular(AppTheme.borderRadiusMedium),
              ),
            ),
            child: Row(
              children: [
                _buildHeaderCell('#', flex: 1),
                _buildHeaderCell('Team', flex: 5),
                _buildHeaderCell('P', flex: 1),
                _buildHeaderCell('W', flex: 1),
                _buildHeaderCell('L', flex: 1),
                _buildHeaderCell('Pts', flex: 2),
              ],
            ),
          ),
          
          // Rows
          ...tournament.standings.asMap().entries.map((entry) {
            final index = entry.key;
            final standing = entry.value;
            final team = tournament.teams.firstWhere(
              (t) => t.teamId == standing.teamId,
              orElse: () => TeamTournamentTeam(
                teamId: standing.teamId,
                teamNumber: 0,
                teamName: 'Unknown',
                player1Name: '',
                player2Name: '',
              ),
            );
            
            return _buildStandingRow(
              standing,
              team,
              index,
              tournament.standings.length,
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildHeaderCell(String text, {int flex = 1}) {
    return Expanded(
      flex: flex,
      child: Text(
        text,
        style: AppTheme.labelText.copyWith(
          fontWeight: FontWeight.bold,
          color: AppTheme.textSecondary,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildStandingRow(
    TeamStanding standing,
    TeamTournamentTeam team,
    int index,
    int totalTeams,
  ) {
    // Color code positions
    Color? positionColor;
    if (index == 0) {
      positionColor = AppTheme.successGreen; // 1st place
    } else if (index == 1) {
      positionColor = AppTheme.infoBlue; // 2nd place
    } else if (index == 2) {
      positionColor = AppTheme.warningAmber; // 3rd place
    } else if (index == totalTeams - 1) {
      positionColor = AppTheme.errorRed; // Last place
    }

    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: AppTheme.borderGray.withOpacity(0.3),
            width: 1,
          ),
        ),
        color: index % 2 == 0
            ? Colors.transparent
            : AppTheme.surfaceDark.withOpacity(0.3),
      ),
      padding: const EdgeInsets.symmetric(
        vertical: AppTheme.spacingSmall,
        horizontal: AppTheme.spacingXSmall,
      ),
      child: Row(
        children: [
          // Position
          Expanded(
            flex: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: positionColor != null
                    ? BoxDecoration(
                        color: positionColor.withOpacity(0.2),
                        borderRadius:
                            BorderRadius.circular(AppTheme.borderRadiusSmall),
                        border: Border.all(color: positionColor, width: 1),
                      )
                    : null,
                child: Text(
                  '${standing.position}',
                  style: AppTheme.bodyText.copyWith(
                    fontWeight: FontWeight.bold,
                    color: positionColor ?? AppTheme.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
          
          // Team name
          Expanded(
            flex: 5,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingXSmall),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    team.teamName,
                    style: AppTheme.bodyText.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (team.player1Name.isNotEmpty &&
                      team.player2Name.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      '${team.player1Name}, ${team.player2Name}',
                      style: AppTheme.labelText.copyWith(
                        fontSize: 10,
                      ),
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ),
          
          // Played
          Expanded(
            flex: 1,
            child: _buildStatCell('${standing.matchesPlayed}'),
          ),
          
          // Won
          Expanded(
            flex: 1,
            child: _buildStatCell(
              '${standing.matchesWon}',
              color: AppTheme.successGreen,
            ),
          ),
          
          // Lost
          Expanded(
            flex: 1,
            child: _buildStatCell(
              '${standing.matchesLost}',
              color: AppTheme.errorRed,
            ),
          ),
          
          // Points
          Expanded(
            flex: 2,
            child: _buildStatCell(
              '${standing.points}',
              bold: true,
              color: AppTheme.primaryTeal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCell(String text, {Color? color, bool bold = false}) {
    return Text(
      text,
      style: AppTheme.bodyText.copyWith(
        color: color,
        fontWeight: bold ? FontWeight.bold : FontWeight.normal,
      ),
      textAlign: TextAlign.center,
    );
  }

  Widget _buildLegend() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Legend',
              style: AppTheme.titleText,
            ),
            const SizedBox(height: AppTheme.spacingSmall),
            Wrap(
              spacing: AppTheme.spacingMedium,
              runSpacing: AppTheme.spacingSmall,
              children: [
                _buildLegendItem('P', 'Played'),
                _buildLegendItem('W', 'Won', AppTheme.successGreen),
                _buildLegendItem('L', 'Lost', AppTheme.errorRed),
                _buildLegendItem('Pts', 'Points', AppTheme.primaryTeal),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(String abbr, String full, [Color? color]) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$abbr:',
          style: AppTheme.bodyText.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(width: AppTheme.spacingXSmall),
        Text(full, style: AppTheme.bodyTextSecondary),
      ],
    );
  }
}
