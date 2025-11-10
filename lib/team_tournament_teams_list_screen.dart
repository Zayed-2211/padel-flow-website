import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_theme.dart';
import 'models/team_tournament_models.dart';
import 'team_tournament_team_detail_screen.dart';

/// Team List Screen - Shows all teams with quick stats
class TeamTournamentTeamsListScreen extends StatelessWidget {
  final String tournamentId;

  const TeamTournamentTeamsListScreen({
    super.key,
    required this.tournamentId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Teams'),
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

          // Sort teams by standing position
          final sortedTeams = tournament.teams.toList()
            ..sort((a, b) {
              final standingA = tournament.standings
                  .firstWhere((s) => s.teamId == a.teamId,
                      orElse: () => TeamStanding(teamId: a.teamId, position: 999));
              final standingB = tournament.standings
                  .firstWhere((s) => s.teamId == b.teamId,
                      orElse: () => TeamStanding(teamId: b.teamId, position: 999));
              return standingA.position.compareTo(standingB.position);
            });

          return ListView.builder(
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            itemCount: sortedTeams.length,
            itemBuilder: (context, index) {
              final team = sortedTeams[index];
              final standing = tournament.standings.firstWhere(
                (s) => s.teamId == team.teamId,
                orElse: () => TeamStanding(teamId: team.teamId, position: 0),
              );

              return _buildTeamCard(context, team, standing);
            },
          );
        },
      ),
    );
  }

  Widget _buildTeamCard(
    BuildContext context,
    TeamTournamentTeam team,
    TeamStanding standing,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMedium),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => TeamTournamentTeamDetailScreen(
                tournamentId: tournamentId,
                teamId: team.teamId,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingMedium),
          child: Row(
            children: [
              // Position badge
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _getPositionColor(standing.position).withOpacity(0.2),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _getPositionColor(standing.position),
                    width: 2,
                  ),
                ),
                child: Center(
                  child: Text(
                    '${standing.position}',
                    style: AppTheme.bodyText.copyWith(
                      fontWeight: FontWeight.bold,
                      color: _getPositionColor(standing.position),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppTheme.spacingMedium),

              // Team info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      team.teamName,
                      style: AppTheme.bodyText.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (team.player1Name.isNotEmpty &&
                        team.player2Name.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${team.player1Name}, ${team.player2Name}',
                        style: AppTheme.labelText,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),

              // Quick stats
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${standing.points} pts',
                    style: AppTheme.bodyText.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryTeal,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${standing.matchesWon}-${standing.matchesLost}',
                    style: AppTheme.labelText,
                  ),
                ],
              ),

              const SizedBox(width: AppTheme.spacingSmall),
              const Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: AppTheme.textSecondary,
              ),
            ],
          ),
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
}
