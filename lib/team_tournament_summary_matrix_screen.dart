import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_theme.dart';
import 'models/team_tournament_models.dart';

/// Summary Matrix Screen - Head-to-head grid of all matches
class TeamTournamentSummaryMatrixScreen extends StatelessWidget {
  final String tournamentId;

  const TeamTournamentSummaryMatrixScreen({
    super.key,
    required this.tournamentId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Summary Matrix'),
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

          if (tournament.teams.isEmpty) {
            return const Center(
              child: Text('No teams found', style: AppTheme.bodyTextSecondary),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Info card
                Card(
                  color: AppTheme.infoBlue.withOpacity(0.1),
                  child: Padding(
                    padding: const EdgeInsets.all(AppTheme.spacingMedium),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, color: AppTheme.infoBlue),
                        const SizedBox(width: AppTheme.spacingSmall),
                        Expanded(
                          child: Text(
                            'Shows head-to-head results between all teams',
                            style: AppTheme.bodyText.copyWith(
                              color: AppTheme.infoBlue,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppTheme.spacingLarge),

                // Matrix
                _buildMatrix(tournament),
                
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

  Widget _buildMatrix(TeamTournament tournament) {
    final teams = tournament.teams;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingSmall),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row
              Row(
                children: [
                  // Empty top-left corner
                  _buildCornerCell(),
                  // Team headers
                  ...teams.map((team) => _buildHeaderCell(team)),
                ],
              ),
              
              // Data rows
              ...teams.map((homeTeam) {
                return Row(
                  children: [
                    // Row header (team name)
                    _buildRowHeaderCell(homeTeam),
                    // Match cells
                    ...teams.map((awayTeam) {
                      if (homeTeam.teamId == awayTeam.teamId) {
                        return _buildDiagonalCell();
                      }
                      return _buildMatchCell(
                        tournament,
                        homeTeam,
                        awayTeam,
                      );
                    }),
                  ],
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCornerCell() {
    return Container(
      width: 100,
      height: 60,
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        border: Border.all(color: AppTheme.textSecondary.withOpacity(0.3)),
      ),
      child: const Center(
        child: Text(
          'vs',
          style: AppTheme.labelText,
        ),
      ),
    );
  }

  Widget _buildHeaderCell(TeamTournamentTeam team) {
    return Container(
      width: 80,
      height: 60,
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        border: Border.all(color: AppTheme.textSecondary.withOpacity(0.3)),
      ),
      padding: const EdgeInsets.all(AppTheme.spacingXSmall),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            team.teamName,
            style: AppTheme.bodyText.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildRowHeaderCell(TeamTournamentTeam team) {
    return Container(
      width: 100,
      height: 80,
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        border: Border.all(color: AppTheme.textSecondary.withOpacity(0.3)),
      ),
      padding: const EdgeInsets.all(AppTheme.spacingXSmall),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            team.teamName,
            style: AppTheme.bodyText.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (team.player1Name.isNotEmpty && team.player2Name.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              '${team.player1Name}, ${team.player2Name}',
              style: AppTheme.labelText.copyWith(fontSize: 9),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDiagonalCell() {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        color: AppTheme.backgroundDark,
        border: Border.all(color: AppTheme.textSecondary.withOpacity(0.3)),
      ),
      child: CustomPaint(
        painter: DiagonalLinePainter(),
      ),
    );
  }

  Widget _buildMatchCell(
    TeamTournament tournament,
    TeamTournamentTeam homeTeam,
    TeamTournamentTeam awayTeam,
  ) {
    // Find match where row team (homeTeam) is HOME and column team (awayTeam) is AWAY
    final match = tournament.matches.firstWhere(
      (m) => m.homeTeamId == homeTeam.teamId && m.awayTeamId == awayTeam.teamId,
      orElse: () => TeamTournamentMatch(
        matchId: '',
        matchNumber: 0,
        roundNumber: 0,
        homeTeamId: '',
        awayTeamId: '',
        locationId: '',
        status: 'not_found',
      ),
    );

    if (match.status == 'not_found') {
      return _buildEmptyCell();
    }

    // Determine background color based on match status and winner
    Color? backgroundColor;
    if (match.status == 'completed') {
      if (match.winnerTeamId == homeTeam.teamId) {
        backgroundColor = AppTheme.successGreen.withOpacity(0.3);
      } else {
        backgroundColor = AppTheme.errorRed.withOpacity(0.3);
      }
    }

    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.transparent,
        border: Border.all(color: AppTheme.textSecondary.withOpacity(0.3)),
      ),
      padding: const EdgeInsets.all(AppTheme.spacingXSmall),
      child: Center(
        child: Text(
          'R${match.roundNumber}',
          style: AppTheme.titleText.copyWith(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: match.status == 'completed'
                ? (match.winnerTeamId == homeTeam.teamId
                    ? AppTheme.successGreen
                    : AppTheme.errorRed)
                : AppTheme.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyCell() {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        border: Border.all(color: AppTheme.textSecondary.withOpacity(0.3)),
      ),
      child: const Center(
        child: Text(
          '-',
          style: AppTheme.bodyTextSecondary,
        ),
      ),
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
            _buildLegendItem(
              'Green background',
              'Row team (home) won this match',
              AppTheme.successGreen,
            ),
            const SizedBox(height: AppTheme.spacingXSmall),
            _buildLegendItem(
              'Red background',
              'Row team (home) lost this match',
              AppTheme.errorRed,
            ),
            const SizedBox(height: AppTheme.spacingXSmall),
            _buildLegendItem(
              'No color',
              'Match not yet played',
              AppTheme.textSecondary,
            ),
            const SizedBox(height: AppTheme.spacingSmall),
            const Text(
              'Each cell shows the round number (R1, R2, etc.) when row team plays as HOME against column team',
              style: AppTheme.labelText,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(String title, String description, Color color) {
    return Row(
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            border: Border.all(color: color),
            borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
          ),
        ),
        const SizedBox(width: AppTheme.spacingSmall),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTheme.bodyText.copyWith(fontWeight: FontWeight.bold),
              ),
              Text(
                description,
                style: AppTheme.labelText,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Custom painter for diagonal line in matrix diagonal cells
class DiagonalLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.textSecondary.withOpacity(0.3)
      ..strokeWidth = 1;

    canvas.drawLine(
      Offset(0, 0),
      Offset(size.width, size.height),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
