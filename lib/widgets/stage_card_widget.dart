import 'package:flutter/material.dart';
import '../models/team_tournament_models.dart';
import '../app_theme.dart';

/// Widget to display a knockout stage card
class StageCardWidget extends StatelessWidget {
  final Stage stage;
  final VoidCallback onTap;
  final bool canEdit;

  const StageCardWidget({
    Key? key,
    required this.stage,
    required this.onTap,
    this.canEdit = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final completedMatches =
        stage.matches
            .where(
              (m) =>
                  m.status == MatchStatus.finished ||
                  m.status == MatchStatus.completed,
            )
            .length;
    final totalMatches = stage.matches.length;
    final progress = '$completedMatches/$totalMatches matches completed';

    // Determine overall stage status
    final stageStatus = _getStageStatus();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: AppTheme.cardDark,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingMedium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Stage name and status
              Row(
                children: [
                  // Stage icon
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryTeal.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      _getStageIcon(),
                      color: AppTheme.primaryTeal,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Stage name
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          stage.stageName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          progress,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Status badge
                  _buildStatusBadge(stageStatus),
                ],
              ),

              const SizedBox(height: AppTheme.spacingMedium),

              // Progress bar
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: totalMatches > 0 ? completedMatches / totalMatches : 0,
                  backgroundColor: AppTheme.borderGray,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppTheme.primaryTeal,
                  ),
                  minHeight: 6,
                ),
              ),

              const SizedBox(height: AppTheme.spacingMedium),

              // All matches
              ..._buildMatchPreviews(),
            ],
          ),
        ),
      ),
    );
  }

  /// Get stage icon based on stage name
  IconData _getStageIcon() {
    final stageName = stage.stageName.toLowerCase();
    if (stageName.contains('final') && !stageName.contains('semi')) {
      return Icons.emoji_events; // Trophy for final
    } else if (stageName.contains('semi')) {
      return Icons.stars; // Stars for semi-finals
    } else if (stageName.contains('quarter')) {
      return Icons.filter_4;
    } else if (stageName.contains('16')) {
      return Icons.filter_8;
    } else if (stageName.contains('32')) {
      return Icons.filter_9_plus;
    }
    return Icons.account_tree; // Default bracket icon
  }

  /// Get overall stage status
  String _getStageStatus() {
    final allFinished = stage.matches.every(
      (m) =>
          m.status == MatchStatus.finished ||
          m.status == MatchStatus.completed ||
          m.status == MatchStatus.cancelled,
    );

    final anyPlaying = stage.matches.any(
      (m) =>
          m.status == MatchStatus.playingNow ||
          m.status == MatchStatus.inProgress,
    );

    final anyScheduled = stage.matches.any(
      (m) => m.status == MatchStatus.scheduled,
    );

    final allPending = stage.matches.every(
      (m) => m.status == MatchStatus.pending,
    );

    if (allFinished) {
      return 'Finished';
    } else if (anyPlaying) {
      return 'Playing Now';
    } else if (anyScheduled) {
      return 'Scheduled';
    } else if (allPending) {
      return 'Pending';
    } else {
      return 'TBD';
    }
  }

  /// Build status badge
  Widget _buildStatusBadge(String status) {
    Color color;
    switch (status) {
      case 'Finished':
        color = Colors.green;
        break;
      case 'Playing Now':
        color = Colors.orange;
        break;
      case 'Scheduled':
        color = Colors.blue;
        break;
      case 'Pending':
        color = Colors.grey;
        break;
      default:
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  /// Build all match previews
  List<Widget> _buildMatchPreviews() {
    return stage.matches.asMap().entries.map((entry) {
      final index = entry.key;
      final match = entry.value;

      final isFinished =
          match.status == MatchStatus.finished ||
          match.status == MatchStatus.completed;

      // Determine match label
      String matchLabel;
      if (match.isThirdPlaceMatch) {
        matchLabel = '3rd Place';
      } else if (stage.stageName.toLowerCase().contains('final') &&
          !match.isThirdPlaceMatch) {
        matchLabel = '1st Place';
      } else {
        matchLabel = 'Match ${index + 1}';
      }

      // Handle BYE matches differently
      if (match.isBye) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              // Match label
              SizedBox(
                width: 60,
                child: Text(
                  matchLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

              const SizedBox(width: 8),

              // Team name
              Expanded(
                child: Text(
                  match.teamHome.teamName,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),

              // Automatically Qualified badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryTeal.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.primaryTeal, width: 1),
                ),
                child: const Text(
                  'Automatically Qualified',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppTheme.primaryTeal,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        );
      }

      // Regular match display
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            // Match label
            SizedBox(
              width: 60,
              child: Text(
                matchLabel,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

            const SizedBox(width: 8),

            // Team 1
            Expanded(
              child: Text(
                match.teamHome.teamName,
                style: TextStyle(
                  fontSize: 13,
                  color: _getTeamColor(match, true),
                  fontWeight: isFinished ? FontWeight.bold : FontWeight.normal,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),

            // Score or VS
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                isFinished && match.result != null
                    ? '${match.result!.setsWonHome}-${match.result!.setsWonAway}'
                    : 'vs',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            // Team 2
            Expanded(
              child: Text(
                match.teamAway?.teamName ?? 'TBD',
                style: TextStyle(
                  fontSize: 13,
                  color: _getTeamColor(match, false),
                  fontWeight: isFinished ? FontWeight.bold : FontWeight.normal,
                ),
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
              ),
            ),
          ],
        ),
      );
    }).toList();
  }

  /// Get team color based on match result (green for winner, red for loser)
  Color _getTeamColor(TeamMatch match, bool isHomeTeam) {
    final isFinished =
        match.status == MatchStatus.finished ||
        match.status == MatchStatus.completed;

    if (match.result == null || !isFinished) {
      return AppTheme.textPrimary;
    }

    final winner = match.result!.winner;
    if (winner == 'draw') {
      return AppTheme.textPrimary;
    }

    final isWinner =
        (isHomeTeam && winner == 'home') || (!isHomeTeam && winner == 'away');
    return isWinner ? Colors.green : Colors.red;
  }
}
