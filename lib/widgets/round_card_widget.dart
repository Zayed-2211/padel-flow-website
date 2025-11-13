import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/team_tournament_models.dart';
import '../app_theme.dart';

/// Widget to display a round card in the rounds list
class RoundCardWidget extends StatelessWidget {
  final Round round;
  final VoidCallback onTap;

  const RoundCardWidget({
    Key? key,
    required this.round,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Column(
          children: [
            // Top section: Round name, date, time
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _getStatusColor().withOpacity(0.1),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(8),
                  topRight: Radius.circular(8),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Round name
                  Flexible(
                    child: Text(
                      round.roundName,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  // Date and Time
                  Row(
                    children: [
                      Text(
                        _formatDate(),
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _formatTime(),
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            // Middle section: Status and Progress
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Status badge
                  _buildStatusBadge(),
                  // Progress
                  Text(
                    round.progress,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            
            // Divider
            const Divider(height: 1),
            
            // Match summary list
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ...round.matches.take(5).map((match) => _buildMatchSummary(match)),
                  if (round.matches.length > 5)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Center(
                        child: Text(
                          '+ ${round.matches.length - 5} more matches',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                            fontStyle: FontStyle.italic,
                          ),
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

  /// Build match summary row
  Widget _buildMatchSummary(TeamMatch match) {
    final isFinished = match.status == MatchStatus.finished || 
                      match.status == MatchStatus.completed;
    
    final team1 = match.teamHome.teamName;
    final team2 = match.teamAway?.teamName ?? "TBD";
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: isFinished && match.result != null
                ? _buildColoredMatchText(team1, team2, match.result!.winner)
                : Text(
                    '$team1 vs $team2',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
          ),
          const SizedBox(width: 8),
          _buildMatchStatusBadge(match.status),
        ],
      ),
    );
  }
  
  /// Build colored match text with winner in green and loser in red
  Widget _buildColoredMatchText(String team1, String team2, String winner) {
    Color team1Color = AppTheme.textPrimary;
    Color team2Color = AppTheme.textPrimary;
    
    if (winner == 'home') {
      team1Color = Colors.green;
      team2Color = Colors.red;
    } else if (winner == 'away') {
      team1Color = Colors.red;
      team2Color = Colors.green;
    }
    
    return RichText(
      overflow: TextOverflow.ellipsis,
      maxLines: 1,
      text: TextSpan(
        style: const TextStyle(fontSize: 12),
        children: [
          TextSpan(
            text: team1,
            style: TextStyle(
              color: team1Color,
              fontWeight: FontWeight.bold,
            ),
          ),
          const TextSpan(
            text: ' vs ',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
          TextSpan(
            text: team2,
            style: TextStyle(
              color: team2Color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  /// Build match status badge (smaller version)
  Widget _buildMatchStatusBadge(MatchStatus status) {
    Color color;
    switch (status) {
      case MatchStatus.tbd:
        color = Colors.grey;
        break;
      case MatchStatus.scheduled:
        color = Colors.blue;
        break;
      case MatchStatus.playingNow:
        color = Colors.orange;
        break;
      case MatchStatus.finished:
        color = Colors.green;
        break;
      case MatchStatus.cancelled:
        color = Colors.red;
        break;
      default:
        color = Colors.grey;
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color, width: 1),
      ),
      child: Text(
        status.displayName,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  /// Build status badge with color
  Widget _buildStatusBadge() {
    final color = _getStatusColor();
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Text(
        round.status.displayName,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  /// Get status color
  Color _getStatusColor() {
    switch (round.status) {
      case RoundStatus.tbd:
        return Colors.grey;
      case RoundStatus.scheduled:
        return Colors.blue;
      case RoundStatus.playingNow:
        return Colors.orange;
      case RoundStatus.finished:
        return Colors.green;
    }
  }

  /// Format date as "12 Oct" or "TBD"
  String _formatDate() {
    if (round.scheduledDate == null) {
      return 'TBD';
    }
    return DateFormat('d MMM').format(round.scheduledDate!);
  }

  /// Format time as "5:30 AM" or "TBD"
  String _formatTime() {
    if (round.scheduledTime == null) {
      return 'TBD';
    }
    return round.scheduledTime!;
  }
}
