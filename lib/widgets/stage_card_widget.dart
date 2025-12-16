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

  // Text shadow for better visibility
  static const List<Shadow> _textShadow = [
    Shadow(color: Colors.black54, blurRadius: 3, offset: Offset(0, 1)),
  ];

  @override
  Widget build(BuildContext context) {
    final completedMatches = stage.matches
        .where((m) => m.status == MatchStatus.finished || m.status == MatchStatus.completed)
        .length;
    final totalMatches = stage.matches.length;
    final progress = totalMatches > 0 ? completedMatches / totalMatches : 0.0;
    final isComplete = completedMatches == totalMatches && totalMatches > 0;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      color: AppTheme.cardDark,
      elevation: 4,
      shadowColor: Colors.black54,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isComplete 
              ? AppTheme.successGreen.withOpacity(0.6) 
              : AppTheme.primaryTeal.withOpacity(0.4),
          width: 1.5,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Stage name and progress badge
              Row(
                children: [
                  // Stage icon
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isComplete 
                          ? AppTheme.successGreen.withOpacity(0.15) 
                          : AppTheme.primaryTeal.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      _getStageIcon(),
                      color: isComplete ? AppTheme.successGreen : AppTheme.primaryTeal,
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
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                            shadows: [
                              Shadow(
                                color: Colors.black.withOpacity(0.3),
                                blurRadius: 2,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$completedMatches of $totalMatches matches',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Progress badge (matches style of group cards)
                  _buildProgressBadge(completedMatches, totalMatches, isComplete),
                ],
              ),

              const SizedBox(height: 12),

              // Progress bar
              Container(
                height: 6,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3),
                  color: AppTheme.borderGray.withOpacity(0.3),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: progress,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      gradient: LinearGradient(
                        colors: isComplete 
                            ? [AppTheme.successGreen, AppTheme.successGreen.withOpacity(0.8)]
                            : [AppTheme.primaryTeal, AppTheme.primaryTeal.withOpacity(0.7)],
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // All matches
              ..._buildMatchPreviews(),
            ],
          ),
        ),
      ),
    );
  }

  /// Build progress badge showing X/Y completed
  Widget _buildProgressBadge(int completed, int total, bool isComplete) {
    final Color bgColor;
    final Color textColor;
    final Color borderColor;
    
    if (isComplete) {
      bgColor = AppTheme.successGreen;
      textColor = Colors.white;
      borderColor = AppTheme.successGreen;
    } else if (completed > 0) {
      bgColor = AppTheme.primaryTeal.withOpacity(0.2);
      textColor = AppTheme.primaryTeal;
      borderColor = AppTheme.primaryTeal;
    } else {
      bgColor = AppTheme.borderGray.withOpacity(0.2);
      textColor = AppTheme.textSecondary;
      borderColor = AppTheme.borderGray;
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor.withOpacity(0.5), width: 1),
      ),
      child: Text(
        isComplete ? 'Done' : '$completed / $total',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: textColor,
        ),
      ),
    );
  }

  /// Get stage icon based on stage name
  IconData _getStageIcon() {
    final stageName = stage.stageName.toLowerCase();
    if (stageName.contains('final') && !stageName.contains('semi')) {
      return Icons.emoji_events;
    } else if (stageName.contains('semi')) {
      return Icons.stars;
    } else if (stageName.contains('quarter')) {
      return Icons.filter_4;
    }
    return Icons.account_tree;
  }

  /// Get overall stage status
  String _getStageStatus() {
    final allFinished = stage.matches.every(
      (m) => m.status.isDone || m.status == MatchStatus.cancelled,
    );
    if (allFinished) return 'Finished';
    
    final anyPlaying = stage.matches.any((m) => m.status.isPlaying);
    if (anyPlaying) return 'In Progress';
    
    return 'Waiting';
  }

  /// Build status badge - simplified
  Widget _buildStatusBadge(String status) {
    return AppTheme.buildStatusBadge(
      text: status,
      color: AppTheme.getStatusColor(status),
    );
  }

  /// Build all match previews with clean A1/B2 format
  List<Widget> _buildMatchPreviews() {
    return stage.matches.asMap().entries.map((entry) {
      final index = entry.key;
      final match = entry.value;
      final isFinished = match.status.isDone;

      // Handle BYE matches - team advances automatically
      if (match.isBye) {
        final teamName = _getCleanTeamName(match.teamHome.teamName);
        return _buildByeRow(teamName);
      }

      // Get clean team names (A1, B2 format or actual name)
      final homeTeam = _getCleanTeamName(match.teamHome.teamName);
      final awayTeam = match.teamAway != null 
          ? _getCleanTeamName(match.teamAway!.teamName)
          : _getPlaceholderName(match, false);
      
      // Check if teams are still placeholders
      final isHomePlaceholder = match.teamHome.teamId < 0;
      final isAwayPlaceholder = match.teamAway == null || match.teamAway!.teamId < 0;

      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isFinished 
              ? const Color(0xFF1A3A2A) // Darker green-tinted
              : const Color(0xFF1A2F3A), // Darker gray-blue
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isFinished 
                ? AppTheme.successGreen.withOpacity(0.35)
                : AppTheme.borderGray.withOpacity(0.35),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            // Home team
            Expanded(
              child: Text(
                homeTeam,
                style: TextStyle(
                  fontSize: 14,
                  color: isHomePlaceholder 
                      ? AppTheme.textSecondary 
                      : _getTeamColor(match, true),
                  fontWeight: isFinished && !isHomePlaceholder 
                      ? FontWeight.bold 
                      : FontWeight.w500,
                  shadows: _textShadow,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),

            // Center: Score or VS indicator
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: isFinished 
                    ? AppTheme.primaryTeal.withOpacity(0.2) 
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                isFinished && match.result != null
                    ? '${match.result!.setsWonHome} - ${match.result!.setsWonAway}'
                    : 'vs',
                style: TextStyle(
                  fontSize: 13,
                  color: isFinished ? AppTheme.primaryTeal : AppTheme.textSecondary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            // Away team
            Expanded(
              child: Text(
                awayTeam,
                style: TextStyle(
                  fontSize: 14,
                  color: isAwayPlaceholder 
                      ? AppTheme.textSecondary 
                      : _getTeamColor(match, false),
                  fontWeight: isFinished && !isAwayPlaceholder 
                      ? FontWeight.bold 
                      : FontWeight.w500,
                  shadows: _textShadow,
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

  /// Build a BYE row - team advances automatically
  Widget _buildByeRow(String teamName) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.withOpacity(AppTheme.successGreen, 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppTheme.withOpacity(AppTheme.successGreen, 0.3),
        ),
      ),
      child: Row(
        children: [
          // Team name
          Expanded(
            child: Text(
              teamName,
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          // Advances badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppTheme.successGreen,
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text(
              'Advances',
              style: TextStyle(
                fontSize: 11,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Convert team name to clean format (A1, B2, etc. or real name)
  String _getCleanTeamName(String name) {
    if (name == 'Waiting...' || name.isEmpty) {
      return '—'; // Em dash for empty
    }
    // If it's a real team name, return as is
    return name;
  }

  /// Get placeholder name for matches waiting on previous rounds
  String _getPlaceholderName(TeamMatch match, bool isHome) {
    // Check if match has dependsOn info
    if (match.dependsOn != null && match.dependsOn!.isNotEmpty) {
      final depIndex = isHome ? 0 : (match.dependsOn!.length > 1 ? 1 : 0);
      if (depIndex < match.dependsOn!.length) {
        return 'Winner M${match.dependsOn![depIndex]}';
      }
    }
    return 'Waiting';
  }

  /// Get team color based on match result (green for winner, red for loser)
  Color _getTeamColor(TeamMatch match, bool isHomeTeam) {
    if (match.result == null || !match.status.isDone) {
      return AppTheme.textPrimary;
    }

    final winner = match.result!.winner;
    if (winner == 'draw') {
      return AppTheme.drawColor;
    }

    final isWinner =
        (isHomeTeam && winner == 'home') || (!isHomeTeam && winner == 'away');
    return isWinner ? AppTheme.winnerColor : AppTheme.loserColor;
  }
}
