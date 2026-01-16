import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../app_theme.dart';
import '../../models/unified_tournament.dart';
import '../../models/mixer_tournament_models.dart';
import '../../models/team_tournament_models.dart';

class TournamentHistoryCard extends StatelessWidget {
  final UnifiedTournament unified;
  final bool isActive;
  final bool isFavorite;
  final VoidCallback? onToggleFavorite;
  final VoidCallback onLongPress;
  final VoidCallback onTap;

  const TournamentHistoryCard({
    Key? key,
    required this.unified,
    required this.isActive,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onLongPress,
    required this.onTap,
  }) : super(key: key);

  Color _getRoleColor(String role) {
    switch (role.toLowerCase()) {
      case 'owner':
        return AppTheme.primaryTeal;
      case 'editor':
        return AppTheme.warningAmber;
      case 'viewer':
        return AppTheme.infoBlue;
      default:
        return AppTheme.textSecondary;
    }
  }

  IconData _getRoleIcon(String role) {
    switch (role.toLowerCase()) {
      case 'owner':
        return Icons.admin_panel_settings;
      case 'editor':
        return Icons.edit;
      case 'viewer':
        return Icons.visibility;
      default:
        return Icons.person;
    }
  }

  /// Get status label based on tournament state
  String _getStatusLabel() {
    if (isActive) return 'ACTIVE';
    if (unified.isFinished) return 'FINISHED';
    if (unified.completedMatches == 0) return 'NOT STARTED';
    return 'IN PROGRESS';
  }

  /// Get status badge color based on tournament state
  Color _getStatusColor() {
    if (isActive) return AppTheme.successGreen;
    if (unified.isFinished) return AppTheme.textSecondary;
    if (unified.completedMatches == 0) return AppTheme.warningAmber;
    return AppTheme.infoBlue; // In progress
  }

  @override
  Widget build(BuildContext context) {
    // Use unified tournament data
    final completedMatches = unified.completedMatches;
    final totalMatches = unified.totalMatches;
    final progress =
        totalMatches > 0 ? (completedMatches / totalMatches * 100) : 0;

    // Format date
    final date = unified.createdAt ?? DateTime.now();
    final formattedDate = DateFormat('MMM d, yyyy').format(date);
    final formattedTime = DateFormat('h:mm a').format(date);

    return GestureDetector(
      onLongPress: onLongPress,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppTheme.spacingMedium),
        decoration: AppTheme.cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with date/time and status badge
            Padding(
              padding: const EdgeInsets.all(AppTheme.spacingMedium),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            // Type badge
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    unified.type == 'mixer'
                                        ? AppTheme.primaryTeal
                                        : AppTheme.infoBlue,
                                borderRadius: BorderRadius.circular(
                                  AppTheme.borderRadiusSmall,
                                ),
                              ),
                              child: Text(
                                unified.type == 'mixer' ? 'MIXER' : 'TEAM',
                                style: const TextStyle(
                                  color: AppTheme.textLight,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                formattedDate,
                                style: AppTheme.bodyText.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color:
                                      isActive
                                          ? AppTheme.successGreen
                                          : AppTheme.primaryTeal,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: _getStatusColor(),
                                borderRadius: BorderRadius.circular(
                                  AppTheme.borderRadiusSmall,
                                ),
                              ),
                              child: Text(
                                _getStatusLabel(),
                                style: const TextStyle(
                                  color: AppTheme.textLight,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        // Winner display for completed tournaments
                        if (unified.isFinished &&
                            unified.winnerName != null) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  AppTheme.withOpacity(AppTheme.finalGold, 0.2),
                                  AppTheme.withOpacity(
                                    AppTheme.finalGold,
                                    0.05,
                                  ),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(
                                AppTheme.borderRadiusSmall,
                              ),
                              border: Border.all(
                                color: AppTheme.withOpacity(
                                  AppTheme.finalGold,
                                  0.5,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  '🏆',
                                  style: TextStyle(fontSize: 12),
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    unified.winnerName!,
                                    style: const TextStyle(
                                      color: AppTheme.finalGold,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 2),
                        Text(
                          formattedTime,
                          style: AppTheme.smallText.copyWith(
                            color: AppTheme.getTextSecondary(context),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        if (unified.gameCode != null) ...[
                          Text(
                            'Code: ${unified.gameCode}',
                            style: AppTheme.bodyTextSecondary.copyWith(
                              color: AppTheme.primaryTeal,
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(
                                unified.type == 'mixer' &&
                                        (unified.tournament as TournamentState)
                                                .allowEditsByJoiners ==
                                            true
                                    ? Icons.edit
                                    : Icons.visibility,
                                size: 12,
                                color: AppTheme.getTextSecondary(context),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  unified.type == 'mixer' &&
                                          (unified.tournament
                                                      as TournamentState)
                                                  .allowEditsByJoiners ==
                                              true
                                      ? 'Open Edit Access'
                                      : 'View Only',
                                  style: AppTheme.smallText.copyWith(
                                    color: AppTheme.getTextSecondary(context),
                                    fontSize: 10,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ] else ...[
                          Row(
                            children: [
                              Icon(
                                Icons.cloud_off,
                                size: 12,
                                color: AppTheme.getTextSecondary(context),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Offline Tournament',
                                  style: AppTheme.smallText.copyWith(
                                    color: AppTheme.getTextSecondary(context),
                                    fontSize: 10,
                                    fontStyle: FontStyle.italic,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  // Right side - Star and info
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Favorite button with minimal padding
                      GestureDetector(
                        onTap: onToggleFavorite,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            isFavorite ? Icons.star : Icons.star_border,
                            color:
                                isFavorite
                                    ? AppTheme.warningAmber
                                    : AppTheme.textSecondary,
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.getCard(context),
                          borderRadius: BorderRadius.circular(
                            AppTheme.borderRadiusSmall,
                          ),
                        ),
                        child: Text(
                          unified.type == 'mixer'
                              ? '${unified.playerCount} Players'
                              : '${unified.playerCount ~/ 2} Teams',
                          style: AppTheme.smallText.copyWith(fontSize: 11),
                        ),
                      ),
                      if (unified.userRole != null) ...[
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _getRoleColor(unified.userRole!),
                            borderRadius: BorderRadius.circular(
                              AppTheme.borderRadiusSmall,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _getRoleIcon(unified.userRole!),
                                size: 10,
                                color: AppTheme.textLight,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                unified.userRole!,
                                style: AppTheme.smallText.copyWith(
                                  color: AppTheme.textLight,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            // Progress bar
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingMedium,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          'Progress: $completedMatches/$totalMatches matches',
                          style: AppTheme.smallText.copyWith(fontSize: 11),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${progress.toStringAsFixed(0)}%',
                        style: AppTheme.smallText.copyWith(
                          color: AppTheme.primaryTeal,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.spacingXSmall),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(
                      AppTheme.borderRadiusSmall,
                    ),
                    child: LinearProgressIndicator(
                      value: progress / 100,
                      backgroundColor: AppTheme.getCard(context),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        progress == 100
                            ? AppTheme.successGreen
                            : AppTheme.primaryTeal,
                      ),
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppTheme.spacingMedium),

            // Top 3 players
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingMedium,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Current Rankings:',
                    style: AppTheme.labelText.copyWith(fontSize: 12),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppTheme.spacingSmall),
                  ...(() {
                    if (unified.type == 'mixer') {
                      // Show player rankings for mixer tournaments
                      final tournament = unified.tournament as TournamentState;
                      // Sort players by wins (descending)
                      final sortedPlayers = List<Player>.from(
                        tournament.players,
                      )..sort((a, b) => b.wins.compareTo(a.wins));
                      return sortedPlayers.take(3).toList().asMap().entries.map(
                        (entry) {
                          final index = entry.key;
                          final player = entry.value;

                          IconData? medalIcon;
                          Color medalColor = AppTheme.textSecondary;

                          if (index == 0) {
                            medalIcon = Icons.emoji_events;
                            medalColor = AppTheme.finalGold; // Gold
                          } else if (index == 1) {
                            medalIcon = Icons.emoji_events;
                            medalColor = AppTheme.semiSilver; // Silver
                          } else if (index == 2) {
                            medalIcon = Icons.emoji_events;
                            medalColor = AppTheme.thirdPlaceBronze; // Bronze
                          }

                          return Container(
                            margin: const EdgeInsets.only(
                              bottom: AppTheme.spacingXSmall,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppTheme.spacingSmall,
                              vertical: AppTheme.spacingXSmall,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.getCard(context),
                              borderRadius: BorderRadius.circular(
                                AppTheme.borderRadiusSmall,
                              ),
                            ),
                            child: Row(
                              children: [
                                if (medalIcon != null)
                                  Icon(medalIcon, color: medalColor, size: 16)
                                else
                                  SizedBox(
                                    width: 18,
                                    child: Text(
                                      '${index + 1}.',
                                      style: AppTheme.smallText.copyWith(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    player.name,
                                    style: AppTheme.smallText.copyWith(
                                      fontSize: 11,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${player.wins} wins',
                                  style: AppTheme.smallText.copyWith(
                                    color: AppTheme.primaryTeal,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    } else {
                      // Show team rankings for team tournaments
                      final tournament =
                          unified.tournament as TeamTournamentState;

                      // If tournament has final standings, use those
                      // Otherwise, just show first 3 teams (draft order)
                      List<Team> rankedTeams;
                      if (tournament.finalStandings != null &&
                          tournament.finalStandings!.isNotEmpty) {
                        rankedTeams =
                            tournament.finalStandings!
                                .take(3)
                                .map((s) => s.team)
                                .toList();
                      } else {
                        rankedTeams = tournament.teams.take(3).toList();
                      }

                      return rankedTeams.asMap().entries.map((entry) {
                        final index = entry.key;
                        final team = entry.value;

                        IconData? medalIcon;
                        Color medalColor = AppTheme.textSecondary;

                        if (index == 0) {
                          medalIcon = Icons.emoji_events;
                          medalColor = AppTheme.finalGold; // Gold
                        } else if (index == 1) {
                          medalIcon = Icons.emoji_events;
                          medalColor = AppTheme.semiSilver; // Silver
                        } else if (index == 2) {
                          medalIcon = Icons.emoji_events;
                          medalColor = AppTheme.thirdPlaceBronze; // Bronze
                        }

                        return Container(
                          margin: const EdgeInsets.only(
                            bottom: AppTheme.spacingXSmall,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTheme.spacingSmall,
                            vertical: AppTheme.spacingXSmall,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.getCard(context),
                            borderRadius: BorderRadius.circular(
                              AppTheme.borderRadiusSmall,
                            ),
                          ),
                          child: Row(
                            children: [
                              if (medalIcon != null)
                                Icon(medalIcon, color: medalColor, size: 16)
                              else
                                SizedBox(
                                  width: 18,
                                  child: Text(
                                    '${index + 1}.',
                                    style: AppTheme.smallText.copyWith(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  team.teamName,
                                  style: AppTheme.smallText.copyWith(
                                    fontSize: 11,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              ),
                            ],
                          ),
                        );
                      });
                    }
                  })().toList(),
                ],
              ),
            ),

            const SizedBox(height: AppTheme.spacingMedium),

            // Continue button
            Padding(
              padding: const EdgeInsets.all(AppTheme.spacingMedium),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onTap,
                  style: AppTheme.primaryButton(),
                  icon: const Icon(Icons.play_arrow),
                  label: Text(
                    progress == 100
                        ? 'View Tournament'
                        : (isActive ? 'Continue' : 'View'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
