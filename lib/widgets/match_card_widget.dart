import 'package:flutter/material.dart';
import '../models/team_tournament_models.dart';
import '../app_theme.dart';

/// Widget for displaying a match card with team info and scores
class MatchCardWidget extends StatelessWidget {
  final TeamMatch match;
  final VoidCallback? onTap;
  final bool canEdit;

  const MatchCardWidget({
    Key? key,
    required this.match,
    this.onTap,
    this.canEdit = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bool isCompleted = match.status == MatchStatus.completed;

    return Card(
      color: AppTheme.cardDark,
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: canEdit ? onTap : null,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Match status badge
              Row(
                children: [
                  _buildStatusBadge(match.status),
                  const Spacer(),
                  if (match.isBye)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.textSecondary.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'BYE',
                        style: AppTheme.smallText.copyWith(
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              
              // Team Home
              _buildTeamRow(
                match.teamHome.teamName,
                '${match.teamHome.player1} & ${match.teamHome.player2}',
                match.result?.setsWonHome,
                isCompleted && match.result?.winner == 'home',
              ),
              
              const SizedBox(height: 8),
              
              Center(
                child: Text(
                  'VS',
                  style: AppTheme.smallText.copyWith(
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              
              const SizedBox(height: 8),
              
              // Team Away
              if (match.teamAway != null && !match.isBye)
                _buildTeamRow(
                  match.teamAway!.teamName,
                  '${match.teamAway!.player1} & ${match.teamAway!.player2}',
                  match.result?.setsWonAway,
                  isCompleted && match.result?.winner == 'away',
                )
              else
                _buildTeamRow('TBD', 'Waiting for previous match', null, false),
              
              // Show set scores if completed
              if (isCompleted && match.result != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: _buildSetScores(match.result!),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTeamRow(String teamName, String players, int? sets, bool isWinner) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isWinner 
            ? AppTheme.primaryTeal.withOpacity(0.2)
            : AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(8),
        border: isWinner 
            ? Border.all(color: AppTheme.primaryTeal, width: 2)
            : null,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  teamName,
                  style: AppTheme.bodyText.copyWith(
                    color: AppTheme.textLight,
                    fontWeight: isWinner ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  players,
                  style: AppTheme.smallText.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (sets != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isWinner ? AppTheme.primaryTeal : AppTheme.backgroundDark,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$sets',
                style: AppTheme.titleText.copyWith(
                  color: AppTheme.textLight,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSetScores(MatchResult result) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.backgroundDark,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Set Scores:',
            style: AppTheme.smallText.copyWith(
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            children: result.sets.map((set) {
              return Text(
                '${set.gamesHome}-${set.gamesAway}',
                style: AppTheme.bodyText.copyWith(
                  color: AppTheme.textLight,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(MatchStatus status) {
    Color color;
    String text;
    
    switch (status) {
      case MatchStatus.tbd:
        color = Colors.grey;
        text = 'TBD';
        break;
      case MatchStatus.scheduled:
        color = Colors.blue;
        text = 'Scheduled';
        break;
      case MatchStatus.playingNow:
        color = Colors.orange;
        text = 'Playing Now';
        break;
      case MatchStatus.finished:
        color = Colors.green;
        text = 'Finished';
        break;
      case MatchStatus.cancelled:
        color = Colors.red;
        text = 'Cancelled';
        break;
      case MatchStatus.pending:
        color = AppTheme.textSecondary;
        text = 'Pending';
        break;
      case MatchStatus.inProgress:
        color = Colors.orange;
        text = 'In Progress';
        break;
      case MatchStatus.completed:
        color = Colors.green;
        text = 'Completed';
        break;
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Text(
        text,
        style: AppTheme.smallText.copyWith(
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
