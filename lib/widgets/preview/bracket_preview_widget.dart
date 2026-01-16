import 'package:flutter/material.dart';
import '../../app_theme.dart';
import '../../models/team_tournament_models.dart';

/// Widget to preview knockout bracket stages and matches
/// Used in TournamentPreviewScreen to show knockout structure
class BracketPreviewWidget extends StatelessWidget {
  final List<Stage> stages;
  final bool isCompact;

  const BracketPreviewWidget({
    super.key,
    required this.stages,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    if (stages.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMedium),
      itemCount: stages.length,
      itemBuilder: (context, index) => _buildStageCard(context, stages[index]),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.account_tree,
            size: 64,
            color: AppTheme.textSecondary.withAlpha(128),
          ),
          const SizedBox(height: AppTheme.spacingMedium),
          const Text(
            'No bracket generated yet',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStageCard(BuildContext context, Stage stage) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMedium),
      decoration: BoxDecoration(
        color: AppTheme.getCard(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.getSurface(context),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Stage header
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.spacingMedium,
              vertical: AppTheme.spacingSmall,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  _getStageColor(stage.stageName).withAlpha(50),
                  _getStageColor(stage.stageName).withAlpha(20),
                ],
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            ),
            child: Row(
              children: [
                Icon(
                  _getStageIcon(stage.stageName),
                  size: 18,
                  color: _getStageColor(stage.stageName),
                ),
                const SizedBox(width: 8),
                Text(
                  stage.stageName,
                  style: TextStyle(
                    color: AppTheme.textLight,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.getSurface(context),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${stage.matches.length} match${stage.matches.length > 1 ? 'es' : ''}',
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Matches
          Padding(
            padding: const EdgeInsets.all(AppTheme.spacingSmall),
            child: Column(
              children: stage.matches.map((match) => _buildMatchRow(context, match)).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMatchRow(BuildContext context, TeamMatch match) {
    final team1 = match.teamHome.teamName;
    final team2 = match.teamAway?.teamName ?? 'Waiting...';
    final isBye = match.isBye;
    final isTBD = (match.teamAway == null || match.teamAway!.teamName == 'Waiting...') && !isBye;

    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spacingSmall,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: AppTheme.getSurface(context),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          // Match label or number
          Container(
            constraints: const BoxConstraints(minWidth: 40),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppTheme.primaryTeal.withAlpha(30),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              match.matchLabel ?? 'M${match.matchId}',
              style: const TextStyle(
                color: AppTheme.primaryTeal,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(width: 12),
          // Team 1
          Expanded(
            child: Text(
              team1,
              style: const TextStyle(
                color: AppTheme.textLight,
                fontSize: 13,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // VS badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: isTBD
                  ? AppTheme.textSecondary.withAlpha(30)
                  : isBye
                      ? AppTheme.textSecondary.withAlpha(30)
                      : AppTheme.warningAmber.withAlpha(30),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              isBye ? 'BYE' : isTBD ? 'PENDING' : 'vs',
              style: TextStyle(
                color: isBye || isTBD ? AppTheme.textSecondary : AppTheme.warningAmber,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Team 2
          Expanded(
            child: Text(
              team2,
              style: TextStyle(
                color: isTBD || isBye ? AppTheme.textSecondary : AppTheme.textLight,
                fontSize: 13,
                fontStyle: isTBD || isBye ? FontStyle.italic : FontStyle.normal,
              ),
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Color _getStageColor(String stageName) {
    final lowerName = stageName.toLowerCase();
    if (lowerName.contains('final') && !lowerName.contains('semi') && !lowerName.contains('quarter')) {
      return AppTheme.finalGold;
    } else if (lowerName.contains('semi')) {
      return AppTheme.successGreen;
    } else if (lowerName.contains('quarter')) {
      return AppTheme.primaryTeal;
    } else if (lowerName.contains('third') || lowerName.contains('3rd')) {
      return AppTheme.warningAmber;
    }
    return AppTheme.primaryTeal;
  }

  IconData _getStageIcon(String stageName) {
    final lowerName = stageName.toLowerCase();
    if (lowerName.contains('final') && !lowerName.contains('semi') && !lowerName.contains('quarter')) {
      return Icons.emoji_events;
    } else if (lowerName.contains('semi')) {
      return Icons.looks_two;
    } else if (lowerName.contains('quarter')) {
      return Icons.looks_4;
    } else if (lowerName.contains('third') || lowerName.contains('3rd')) {
      return Icons.looks_3;
    }
    return Icons.account_tree;
  }
}
