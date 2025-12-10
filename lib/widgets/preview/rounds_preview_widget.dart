import 'package:flutter/material.dart';
import '../../app_theme.dart';
import '../../models/team_tournament_models.dart';

/// Widget to preview round robin rounds and matches
/// Used in TournamentPreviewScreen to show the match structure
class RoundsPreviewWidget extends StatelessWidget {
  final List<Round> rounds;
  final bool isCompact;

  const RoundsPreviewWidget({
    super.key,
    required this.rounds,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    if (rounds.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMedium),
      itemCount: rounds.length,
      itemBuilder: (context, index) => _buildRoundCard(context, rounds[index]),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.sports_tennis,
            size: 64,
            color: AppTheme.textSecondary.withAlpha(128),
          ),
          const SizedBox(height: AppTheme.spacingMedium),
          const Text(
            'No rounds generated yet',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoundCard(BuildContext context, Round round) {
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
          // Round header
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.spacingMedium,
              vertical: AppTheme.spacingSmall,
            ),
            decoration: BoxDecoration(
              color: AppTheme.primaryTeal.withAlpha(30),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.sports_score,
                  size: 18,
                  color: AppTheme.primaryTeal,
                ),
                const SizedBox(width: 8),
                Text(
                  round.roundName,
                  style: const TextStyle(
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
                    '${round.matches.length} matches',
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
              children: round.matches.map((match) => _buildMatchRow(context, match)).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMatchRow(BuildContext context, TeamMatch match) {
    final team1 = match.teamHome.teamName;
    final team2 = match.teamAway?.teamName ?? 'BYE';
    final isBye = match.isBye || match.teamAway == null;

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
          // Match number badge
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: AppTheme.primaryTeal.withAlpha(50),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Center(
              child: Text(
                'M${match.matchId}',
                style: const TextStyle(
                  color: AppTheme.primaryTeal,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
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
              color: isBye 
                  ? AppTheme.textSecondary.withAlpha(30) 
                  : AppTheme.warningAmber.withAlpha(30),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              isBye ? 'BYE' : 'vs',
              style: TextStyle(
                color: isBye ? AppTheme.textSecondary : AppTheme.warningAmber,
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
                color: isBye ? AppTheme.textSecondary : AppTheme.textLight,
                fontSize: 13,
                fontStyle: isBye ? FontStyle.italic : FontStyle.normal,
              ),
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
