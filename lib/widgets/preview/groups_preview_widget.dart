import 'package:flutter/material.dart';
import '../../app_theme.dart';
import '../../models/team_tournament_models.dart';

/// Widget to preview group knockout groups and their matches
/// Used in TournamentPreviewScreen to show group structure
class GroupsPreviewWidget extends StatelessWidget {
  final List<Group> groups;
  final int teamsAdvancePerGroup;
  final bool isCompact;

  const GroupsPreviewWidget({
    super.key,
    required this.groups,
    this.teamsAdvancePerGroup = 2,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    if (groups.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMedium),
      itemCount: groups.length,
      itemBuilder: (context, index) => _buildGroupCard(context, groups[index]),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.group_work,
            size: 64,
            color: AppTheme.textSecondary.withAlpha(128),
          ),
          const SizedBox(height: AppTheme.spacingMedium),
          const Text(
            'No groups generated yet',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupCard(BuildContext context, Group group) {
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
          // Group header
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.spacingMedium,
              vertical: AppTheme.spacingSmall,
            ),
            decoration: BoxDecoration(
              color: AppTheme.warningAmber.withAlpha(30),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.group,
                  size: 18,
                  color: AppTheme.warningAmber,
                ),
                const SizedBox(width: 8),
                Text(
                  group.groupName,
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
                    '${group.teams.length} teams • Top $teamsAdvancePerGroup advance',
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Teams list
          Padding(
            padding: const EdgeInsets.all(AppTheme.spacingSmall),
            child: Column(
              children: group.teams.asMap().entries.map((entry) {
                final index = entry.key;
                final team = entry.value;
                return _buildTeamRow(context, team, index + 1);
              }).toList(),
            ),
          ),
          // Matches section
          if (group.rounds.isNotEmpty) ...[
            Divider(
              color: AppTheme.getSurface(context),
              height: 1,
            ),
            Padding(
              padding: const EdgeInsets.all(AppTheme.spacingSmall),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8, left: 4),
                    child: Text(
                      'Group Matches',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  ...group.rounds.expand((round) => 
                    round.matches.map((match) => _buildMatchRow(context, match))
                  ).toList(),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTeamRow(BuildContext context, Team team, int position) {
    final isQualifying = position <= teamsAdvancePerGroup;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spacingSmall,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: isQualifying 
            ? AppTheme.successGreen.withAlpha(20) 
            : AppTheme.getSurface(context),
        borderRadius: BorderRadius.circular(6),
        border: isQualifying
            ? Border.all(color: AppTheme.successGreen.withAlpha(50))
            : null,
      ),
      child: Row(
        children: [
          // Position badge
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: isQualifying
                  ? AppTheme.successGreen.withAlpha(80)
                  : AppTheme.textSecondary.withAlpha(50),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Center(
              child: Text(
                '$position',
                style: TextStyle(
                  color: isQualifying ? AppTheme.textLight : AppTheme.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Team name
          Expanded(
            child: Text(
              team.teamName,
              style: const TextStyle(
                color: AppTheme.textLight,
                fontSize: 13,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // Seed badge
          if (team.seedRank != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppTheme.primaryTeal.withAlpha(30),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '#${team.seedRank}',
                style: const TextStyle(
                  color: AppTheme.primaryTeal,
                  fontSize: 10,
                ),
              ),
            ),
          // Qualifying indicator
          if (isQualifying) ...[
            const SizedBox(width: 8),
            Icon(
              Icons.arrow_forward,
              size: 14,
              color: AppTheme.successGreen,
            ),
          ],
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
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: AppTheme.getSurface(context),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              team1,
              style: const TextStyle(
                color: AppTheme.textLight,
                fontSize: 12,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Text(
              isBye ? 'BYE' : 'vs',
              style: TextStyle(
                color: isBye ? AppTheme.textSecondary : AppTheme.warningAmber,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              team2,
              style: TextStyle(
                color: isBye ? AppTheme.textSecondary : AppTheme.textLight,
                fontSize: 12,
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
