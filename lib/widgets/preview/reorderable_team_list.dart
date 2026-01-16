import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../app_theme.dart';
import '../../models/team_tournament_models.dart';

/// Reorderable team list widget with drag-and-drop functionality
/// Used for team seeding changes in DRAFT mode
class ReorderableTeamList extends StatelessWidget {
  final List<Team> teams;
  final bool enabled;
  final Function(int oldIndex, int newIndex) onReorder;
  final Function(Team team)? onDelete;
  final Function(Team team)? onTeamTap; // For editing team
  final TeamTournamentState? tournament; // For first match time lookup

  const ReorderableTeamList({
    super.key,
    required this.teams,
    required this.onReorder,
    this.onDelete,
    this.onTeamTap,
    this.enabled = true,
    this.tournament,
  });

  @override
  Widget build(BuildContext context) {
    if (teams.isEmpty) {
      return _buildEmptyState();
    }

    return ReorderableListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMedium),
      itemCount: teams.length,
      proxyDecorator: (child, index, animation) {
        return AnimatedBuilder(
          animation: animation,
          builder: (context, child) {
            final animValue = Curves.easeInOut.transform(animation.value);
            final elevation = lerpDouble(0, 8, animValue)!;
            final scale = lerpDouble(1, 1.02, animValue)!;
            return Transform.scale(
              scale: scale,
              child: Material(
                elevation: elevation,
                color: Colors.transparent,
                shadowColor: AppTheme.primaryTeal.withAlpha(100),
                borderRadius: BorderRadius.circular(12),
                child: child,
              ),
            );
          },
          child: child,
        );
      },
      onReorder: enabled ? onReorder : (_, __) {},
      itemBuilder: (context, index) {
        final team = teams[index];
        return _buildTeamCard(context, team, index);
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.people_outline,
            size: 64,
            color: AppTheme.textSecondary.withAlpha(128),
          ),
          const SizedBox(height: AppTheme.spacingMedium),
          const Text(
            'No teams added',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamCard(BuildContext context, Team team, int index) {
    return Container(
      key: ValueKey(team.teamId),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppTheme.getCard(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: enabled 
              ? AppTheme.primaryTeal.withAlpha(50) 
              : AppTheme.getSurface(context),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: enabled && onTeamTap != null ? () => onTeamTap!(team) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                // Drag handle
                if (enabled)
                  ReorderableDragStartListener(
                    index: index,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      child: const Icon(
                        Icons.drag_handle,
                        color: AppTheme.primaryTeal,
                        size: 22,
                      ),
                    ),
                  )
                else
                  Icon(
                    Icons.drag_handle,
                    color: AppTheme.textSecondary.withAlpha(80),
                    size: 22,
                  ),
                const SizedBox(width: 10),
                // Seed badge
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.primaryTeal,
                        AppTheme.primaryTeal.withAlpha(180),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryTeal.withAlpha(60),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      '${index + 1}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Team info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        team.teamName,
                        style: const TextStyle(
                          color: AppTheme.textLight,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      // Show group assignment
                      if (tournament != null && _findTeamGroup(team) != null)
                        Row(
                          children: [
                            Icon(Icons.group_work_outlined, size: 11, color: AppTheme.primaryTeal.withAlpha(200)),
                            const SizedBox(width: 4),
                            Text(
                              _findTeamGroup(team)!,
                              style: TextStyle(
                                fontSize: 11,
                                color: AppTheme.primaryTeal,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      // First match time (if scheduled)
                      if (tournament != null)
                        Builder(builder: (context) {
                          final firstMatch = _getFirstMatchForTeam(team);
                          if (firstMatch != null && 
                              (firstMatch.scheduledDate != null || firstMatch.scheduledTime != null)) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Row(
                                children: [
                                  Icon(Icons.schedule, size: 11, color: AppTheme.textSecondary),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      _formatMatchTime(firstMatch),
                                      style: TextStyle(
                                        color: AppTheme.textSecondary,
                                        fontSize: 11,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        }),
                    ],
                  ),
                ),
                // Disqualified badge (if applicable)
                if (team.isDisqualified)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.errorRed.withAlpha(30),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.block, size: 12, color: AppTheme.errorRed),
                        SizedBox(width: 4),
                        Text(
                          'DQ',
                          style: TextStyle(
                            color: AppTheme.errorRed,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                // Delete button (only in DRAFT mode when onDelete is provided)
                if (onDelete != null && enabled)
                  IconButton(
                    icon: const Icon(Icons.close, color: AppTheme.errorRed, size: 20),
                    onPressed: () => onDelete!(team),
                    tooltip: 'Remove team',
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    padding: EdgeInsets.zero,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Find the first match for a given team
  TeamMatch? _getFirstMatchForTeam(Team team) {
    if (tournament == null) return null;
    
    // Search in rounds (round robin)
    for (final round in tournament!.rounds ?? []) {
      for (final match in round.matches) {
        if (match.teamHome.teamId == team.teamId || 
            match.teamAway?.teamId == team.teamId) {
          return match;
        }
      }
    }
    
    // Search in groups
    for (final group in tournament!.groups ?? []) {
      for (final round in group.rounds) {
        for (final match in round.matches) {
          if (match.teamHome.teamId == team.teamId || 
              match.teamAway?.teamId == team.teamId) {
            return match;
          }
        }
      }
    }
    
    // Search in knockout stages
    for (final stage in tournament!.stages ?? []) {
      for (final match in stage.matches) {
        if (match.teamHome.teamId == team.teamId || 
            match.teamAway?.teamId == team.teamId) {
          return match;
        }
      }
    }
    
    return null;
  }

  /// Format match scheduled time for display
  String _formatMatchTime(TeamMatch match) {
    final parts = <String>[];
    
    if (match.scheduledDate != null) {
      parts.add(DateFormat('EEE d/M').format(match.scheduledDate!));
    }
    if (match.scheduledTime != null) {
      parts.add(match.scheduledTime!);
    }
    
    return parts.isEmpty ? 'Scheduled' : parts.join(' • ');
  }
  
  /// Get player names, filtering out duplicates of team name
  String _getPlayerNames(Team team) {
    final players = [team.player1DisplayName, team.player2DisplayName]
        .where((p) => p.isNotEmpty && p != team.teamName)
        .toList();
    return players.join(' & ');
  }
  
  /// Find which group a team belongs to
  String? _findTeamGroup(Team team) {
    if (tournament == null || tournament!.groups == null) return null;
    
    for (final group in tournament!.groups!) {
      for (final groupTeam in group.teams) {
        if (groupTeam.teamName == team.teamName) {
          return group.groupName;
        }
      }
    }
    return null;
  }
}

double? lerpDouble(num? a, num? b, double t) {
  if (a == b || (a?.isNaN ?? false) && (b?.isNaN ?? false)) {
    return a?.toDouble();
  }
  a ??= 0.0;
  b ??= 0.0;
  return a + (b - a) * t;
}
