import 'package:flutter/material.dart';
import '../../models/team_tournament_models.dart';
import '../../app_theme.dart';

class TeamTournamentTeamsTab extends StatelessWidget {
  final List<Team> teams;
  final Function(Team) onTeamTap;

  const TeamTournamentTeamsTab({
    Key? key,
    required this.teams,
    required this.onTeamTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'All Teams (${teams.length})',
          style: AppTheme.titleText.copyWith(
            color: AppTheme.textLight,
            fontSize: 20,
          ),
        ),
        const SizedBox(height: 16),
        ...teams
            .map(
              (team) => Card(
                color: AppTheme.cardDark,
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  title: Text(
                    team.teamName,
                    style: AppTheme.bodyText.copyWith(
                      color: AppTheme.textLight,
                    ),
                  ),
                  subtitle: Text(
                    '${team.player1} & ${team.player2}',
                    style: AppTheme.smallText.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.arrow_forward_ios,
                    color: AppTheme.textSecondary,
                    size: 16,
                  ),
                  onTap: () => onTeamTap(team),
                ),
              ),
            )
            .toList(),
      ],
    );
  }
}
