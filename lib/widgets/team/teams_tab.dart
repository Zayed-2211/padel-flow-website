import 'package:flutter/material.dart';
import '../../models/team_tournament_models.dart';
import '../../app_theme.dart';
import '../../services/tournament_edit_service.dart';

/// Teams tab for team tournament screen
/// Shows all teams with actions for swap and disqualify
class TeamTournamentTeamsTab extends StatelessWidget {
  final TeamTournamentState tournament;
  final Function(Team) onTeamTap;
  final Function(Team)? onSwapTeam;
  final Function(Team)? onDisqualifyTeam;
  final bool canEdit;

  const TeamTournamentTeamsTab({
    Key? key,
    required this.tournament,
    required this.onTeamTap,
    this.onSwapTeam,
    this.onDisqualifyTeam,
    this.canEdit = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final teams = tournament.teams;
    final activeTeams = teams.where((t) => !t.isDisqualified).toList();
    final dqTeams = teams.where((t) => t.isDisqualified).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Header with action buttons
        Row(
          children: [
            Expanded(
              child: Text(
                'All Teams (${teams.length})',
                style: AppTheme.titleText.copyWith(
                  color: AppTheme.textLight,
                  fontSize: 20,
                ),
              ),
            ),
            if (canEdit) ...[
              // Swap button
              _ActionButton(
                icon: Icons.swap_horiz,
                label: 'Swap',
                color: AppTheme.primaryTeal,
                onTap:
                    onSwapTeam != null ? () => onSwapTeam!(teams.first) : null,
              ),
              const SizedBox(width: 8),
            ],
          ],
        ),
        const SizedBox(height: 16),

        // Active teams
        ...activeTeams.map(
          (team) => _TeamCard(
            team: team,
            tournament: tournament,
            onTap: () => onTeamTap(team),
            onSwap:
                canEdit && onSwapTeam != null ? () => onSwapTeam!(team) : null,
            onDisqualify:
                canEdit && onDisqualifyTeam != null
                    ? () => onDisqualifyTeam!(team)
                    : null,
          ),
        ),

        // Disqualified teams section
        if (dqTeams.isNotEmpty) ...[
          const SizedBox(height: 24),
          Row(
            children: [
              const Icon(Icons.block, color: AppTheme.errorRed, size: 18),
              const SizedBox(width: 8),
              Text(
                'Disqualified (${dqTeams.length})',
                style: AppTheme.titleText.copyWith(
                  color: AppTheme.errorRed,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...dqTeams.map(
            (team) =>
                _DisqualifiedTeamCard(team: team, onTap: () => onTeamTap(team)),
          ),
        ],
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withAlpha(20),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withAlpha(50)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TeamCard extends StatelessWidget {
  final Team team;
  final TeamTournamentState tournament;
  final VoidCallback onTap;
  final VoidCallback? onSwap;
  final VoidCallback? onDisqualify;

  const _TeamCard({
    required this.team,
    required this.tournament,
    required this.onTap,
    this.onSwap,
    this.onDisqualify,
  });

  @override
  Widget build(BuildContext context) {
    final hasPlayed = TournamentEditService.hasTeamPlayed(tournament, team);
    final canSwap = !hasPlayed && onSwap != null;

    return Card(
      color: AppTheme.cardDark,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Seed rank badge
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppTheme.primaryTeal.withAlpha(50),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    '#${team.seedRank ?? 0}',
                    style: const TextStyle(
                      color: AppTheme.primaryTeal,
                      fontSize: 12,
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
                      style: AppTheme.bodyText.copyWith(
                        color: AppTheme.textLight,
                        fontWeight: FontWeight.w500,
                      ),
                    ),

                    // Show group assignment
                    if (_findTeamGroup(tournament, team) != null)
                      Row(
                        children: [
                          const Icon(
                            Icons.group_work_outlined,
                            size: 12,
                            color: AppTheme.primaryTeal,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _findTeamGroup(tournament, team)!,
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.primaryTeal,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    // Show first match schedule
                    Builder(
                      builder: (context) {
                        final schedule = _getTeamSchedule(tournament, team);
                        if (schedule != null) {
                          return Row(
                            children: [
                              const Icon(
                                Icons.schedule,
                                size: 11,
                                color: AppTheme.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                schedule,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ],
                ),
              ),
              // Status badge
              if (hasPlayed)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.successGreen.withAlpha(20),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'Played',
                    style: TextStyle(
                      color: AppTheme.successGreen,
                      fontSize: 10,
                    ),
                  ),
                ),
              // Action buttons
              if (onDisqualify != null || canSwap)
                PopupMenuButton<String>(
                  icon: Icon(
                    Icons.arrow_drop_down,
                    color: AppTheme.getTextSecondary(context),
                    size: 20,
                  ),
                  color: AppTheme.getSurface(context),
                  onSelected: (value) {
                    if (value == 'swap' && canSwap) {
                      onSwap!();
                    } else if (value == 'dq') {
                      onDisqualify!();
                    }
                  },
                  itemBuilder:
                      (context) => [
                        if (canSwap)
                          const PopupMenuItem(
                            value: 'swap',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.swap_horiz,
                                  color: AppTheme.primaryTeal,
                                  size: 18,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Swap',
                                  style: TextStyle(color: AppTheme.textLight),
                                ),
                              ],
                            ),
                          ),
                        if (onDisqualify != null)
                          const PopupMenuItem(
                            value: 'dq',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.block,
                                  color: AppTheme.errorRed,
                                  size: 18,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Disqualify',
                                  style: TextStyle(color: AppTheme.textLight),
                                ),
                              ],
                            ),
                          ),
                      ],
                )
              else
                const Icon(
                  Icons.arrow_forward_ios,
                  color: AppTheme.textSecondary,
                  size: 16,
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Find which group a team belongs to
  String? _findTeamGroup(TeamTournamentState tournament, Team team) {
    if (tournament.groups == null || tournament.groups!.isEmpty) return null;

    for (final group in tournament.groups!) {
      for (final groupTeam in group.teams) {
        if (groupTeam.teamName == team.teamName) {
          return group.groupName;
        }
      }
    }
    return null;
  }

  /// Get player names, filtering out duplicates of team name
  String _getPlayerNames(Team team) {
    final players =
        [
          team.player1DisplayName,
          team.player2DisplayName,
        ].where((p) => p.isNotEmpty && p != team.teamName).toList();
    return players.join(' & ');
  }

  /// Get schedule info for a team's first match
  String? _getTeamSchedule(TeamTournamentState tournament, Team team) {
    // Find first match for team
    TeamMatch? firstMatch;

    // Search in rounds
    for (final round in tournament.rounds ?? []) {
      for (final match in round.matches) {
        if (match.teamHome.teamName == team.teamName ||
            match.teamAway?.teamName == team.teamName) {
          firstMatch = match;
          break;
        }
      }
      if (firstMatch != null) break;
    }

    // Search in groups
    if (firstMatch == null) {
      for (final group in tournament.groups ?? []) {
        for (final round in group.rounds) {
          for (final match in round.matches) {
            if (match.teamHome.teamName == team.teamName ||
                match.teamAway?.teamName == team.teamName) {
              firstMatch = match;
              break;
            }
          }
          if (firstMatch != null) break;
        }
        if (firstMatch != null) break;
      }
    }

    // Search in stages
    if (firstMatch == null) {
      for (final stage in tournament.stages ?? []) {
        for (final match in stage.matches) {
          if (match.teamHome.teamName == team.teamName ||
              match.teamAway?.teamName == team.teamName) {
            firstMatch = match;
            break;
          }
        }
        if (firstMatch != null) break;
      }
    }

    if (firstMatch == null) return null;
    if (firstMatch.scheduledDate == null && firstMatch.scheduledTime == null)
      return null;

    final parts = <String>[];
    if (firstMatch.scheduledDate != null) {
      parts.add(
        '${firstMatch.scheduledDate!.day}/${firstMatch.scheduledDate!.month}',
      );
    }
    if (firstMatch.scheduledTime != null) {
      parts.add(firstMatch.scheduledTime!);
    }

    return parts.isEmpty ? null : parts.join(' • ');
  }
}

class _DisqualifiedTeamCard extends StatelessWidget {
  final Team team;
  final VoidCallback onTap;

  const _DisqualifiedTeamCard({required this.team, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppTheme.cardDark.withAlpha(150),
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // DQ badge
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppTheme.errorRed.withAlpha(50),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.block,
                  color: AppTheme.errorRed,
                  size: 18,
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
                      style: AppTheme.bodyText.copyWith(
                        color: AppTheme.textSecondary,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  ],
                ),
              ),
              // DQ label
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.errorRed.withAlpha(20),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'DISQUALIFIED',
                  style: TextStyle(
                    color: AppTheme.errorRed,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
