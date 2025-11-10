import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_theme.dart';
import 'models/team_tournament_models.dart';

/// Tournament Statistics Screen
class TeamTournamentStatisticsScreen extends StatelessWidget {
  final String tournamentId;

  const TeamTournamentStatisticsScreen({
    super.key,
    required this.tournamentId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistics'),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('team_tournaments')
            .doc(tournamentId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline,
                      size: 64, color: AppTheme.errorRed),
                  const SizedBox(height: AppTheme.spacingMedium),
                  Text('Error: ${snapshot.error}'),
                ],
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('Tournament not found'));
          }

          final data = snapshot.data!.data()!;
          final tournament = TeamTournament.fromJson(data);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Tournament Progress
                _buildProgressCard(tournament),
                const SizedBox(height: AppTheme.spacingMedium),

                // Top Performers
                _buildTopPerformersCard(tournament),
                const SizedBox(height: AppTheme.spacingMedium),

                // Match Statistics
                _buildMatchStatsCard(tournament),
                const SizedBox(height: AppTheme.spacingMedium),

                // Set Statistics
                _buildSetStatsCard(tournament),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildProgressCard(TeamTournament tournament) {
    final stats = tournament.stats;
    final completionPercentage = stats.completionPercentage;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Tournament Progress', style: AppTheme.titleText),
            const SizedBox(height: AppTheme.spacingMedium),
            
            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
              child: LinearProgressIndicator(
                value: completionPercentage / 100,
                minHeight: 20,
                backgroundColor: AppTheme.surfaceDark,
                valueColor: AlwaysStoppedAnimation<Color>(
                  completionPercentage < 50
                      ? AppTheme.errorRed
                      : completionPercentage < 80
                          ? AppTheme.warningAmber
                          : AppTheme.successGreen,
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacingSmall),
            Center(
              child: Text(
                '${completionPercentage.toStringAsFixed(1)}% Complete',
                style: AppTheme.bodyText.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: AppTheme.spacingLarge),

            // Stats grid
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    'Total Matches',
                    stats.totalMatches.toString(),
                    Icons.sports,
                    AppTheme.primaryTeal,
                  ),
                ),
                Expanded(
                  child: _buildStatItem(
                    'Completed',
                    stats.completedMatches.toString(),
                    Icons.check_circle,
                    AppTheme.successGreen,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingMedium),
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    'Remaining',
                    (stats.totalMatches - stats.completedMatches).toString(),
                    Icons.pending,
                    AppTheme.warningAmber,
                  ),
                ),
                Expanded(
                  child: _buildStatItem(
                    'Total Rounds',
                    stats.totalRounds.toString(),
                    Icons.replay,
                    AppTheme.infoBlue,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingMedium),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: AppTheme.spacingSmall),
          Text(
            value,
            style: AppTheme.heroText.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppTheme.spacingXSmall),
          Text(
            label,
            style: AppTheme.labelText,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildTopPerformersCard(TeamTournament tournament) {
    // Sort teams by points
    final sortedTeams = List<TeamStanding>.from(tournament.standings)
      ..sort((a, b) => b.points.compareTo(a.points));

    final top3 = sortedTeams.take(3).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Top Performers', style: AppTheme.titleText),
            const SizedBox(height: AppTheme.spacingMedium),
            ...top3.asMap().entries.map((entry) {
              final index = entry.key;
              final standing = entry.value;
              final team = tournament.teams.firstWhere(
                (t) => t.teamId == standing.teamId,
                orElse: () => TeamTournamentTeam(
                  teamId: '',
                  teamName: 'Unknown',
                  player1Name: '',
                  player2Name: '',
                  teamNumber: 0,
                ),
              );

              return _buildTopPerformerItem(index + 1, team, standing);
            }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopPerformerItem(
    int position,
    TeamTournamentTeam team,
    TeamStanding standing,
  ) {
    Color medalColor;
    IconData medalIcon;

    switch (position) {
      case 1:
        medalColor = const Color(0xFFFFD700); // Gold
        medalIcon = Icons.emoji_events;
        break;
      case 2:
        medalColor = const Color(0xFFC0C0C0); // Silver
        medalIcon = Icons.emoji_events;
        break;
      case 3:
        medalColor = const Color(0xFFCD7F32); // Bronze
        medalIcon = Icons.emoji_events;
        break;
      default:
        medalColor = AppTheme.textSecondary;
        medalIcon = Icons.emoji_events;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMedium),
      padding: const EdgeInsets.all(AppTheme.spacingMedium),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            medalColor.withOpacity(0.1),
            medalColor.withOpacity(0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        border: Border.all(color: medalColor.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(medalIcon, color: medalColor, size: 40),
          const SizedBox(width: AppTheme.spacingMedium),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  team.teamName,
                  style: AppTheme.bodyText.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                if (team.player1Name.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${team.player1Name}, ${team.player2Name}',
                    style: AppTheme.labelText,
                  ),
                ],
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${standing.points} pts',
                style: AppTheme.titleText.copyWith(
                  color: medalColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${standing.matchesWon}-${standing.matchesLost}',
                style: AppTheme.labelText,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMatchStatsCard(TeamTournament tournament) {
    final completedMatches = tournament.matches.where((m) => m.status == 'completed').toList();
    
    if (completedMatches.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingLarge),
          child: Column(
            children: [
              const Text('Match Statistics', style: AppTheme.titleText),
              const SizedBox(height: AppTheme.spacingMedium),
              const Icon(Icons.sports, size: 64, color: AppTheme.textSecondary),
              const SizedBox(height: AppTheme.spacingSmall),
              const Text(
                'No completed matches yet',
                style: AppTheme.bodyTextSecondary,
              ),
            ],
          ),
        ),
      );
    }

    // Calculate statistics
    int homeWins = 0;
    int awayWins = 0;
    int twoSetMatches = 0;
    int threeSetMatches = 0;

    for (var match in completedMatches) {
      // Home/Away wins
      if (match.winnerTeamId == match.homeTeamId) {
        homeWins++;
      } else {
        awayWins++;
      }

      // Set count
      if (match.set3 != null) {
        threeSetMatches++;
      } else {
        twoSetMatches++;
      }
    }

    final homeWinPercentage = (homeWins / completedMatches.length) * 100;
    final awayWinPercentage = (awayWins / completedMatches.length) * 100;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Match Statistics', style: AppTheme.titleText),
            const SizedBox(height: AppTheme.spacingLarge),

            // Home vs Away
            const Text('Home vs Away Performance', style: AppTheme.bodyText),
            const SizedBox(height: AppTheme.spacingSmall),
            Row(
              children: [
                Expanded(
                  flex: homeWins,
                  child: Container(
                    height: 30,
                    decoration: BoxDecoration(
                      color: AppTheme.successGreen,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(AppTheme.borderRadiusSmall),
                        bottomLeft: Radius.circular(AppTheme.borderRadiusSmall),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        'Home: $homeWins (${homeWinPercentage.toStringAsFixed(0)}%)',
                        style: AppTheme.labelText.copyWith(
                          color: AppTheme.textLight,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: awayWins,
                  child: Container(
                    height: 30,
                    decoration: BoxDecoration(
                      color: AppTheme.infoBlue,
                      borderRadius: const BorderRadius.only(
                        topRight: Radius.circular(AppTheme.borderRadiusSmall),
                        bottomRight: Radius.circular(AppTheme.borderRadiusSmall),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        'Away: $awayWins (${awayWinPercentage.toStringAsFixed(0)}%)',
                        style: AppTheme.labelText.copyWith(
                          color: AppTheme.textLight,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingLarge),

            // Match Duration
            const Text('Match Duration', style: AppTheme.bodyText),
            const SizedBox(height: AppTheme.spacingSmall),
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    '2 Sets',
                    twoSetMatches.toString(),
                    Icons.looks_two,
                    AppTheme.successGreen,
                  ),
                ),
                const SizedBox(width: AppTheme.spacingMedium),
                Expanded(
                  child: _buildStatItem(
                    '3 Sets',
                    threeSetMatches.toString(),
                    Icons.looks_3,
                    AppTheme.warningAmber,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSetStatsCard(TeamTournament tournament) {
    final completedMatches = tournament.matches.where((m) => m.status == 'completed').toList();
    
    if (completedMatches.isEmpty) {
      return const SizedBox.shrink();
    }

    // Calculate set statistics
    int totalSets = 0;
    int closeSets = 0; // Sets decided by 2 points or less
    int dominantSets = 0; // Sets won by 4+ points

    for (var match in completedMatches) {
      final sets = [match.set1, match.set2, match.set3].whereType<SetScore>().toList();
      
      for (var set in sets) {
        totalSets++;
        final difference = (set.home - set.away).abs();
        
        if (difference <= 2) {
          closeSets++;
        } else if (difference >= 4) {
          dominantSets++;
        }
      }
    }

    final closePercentage = totalSets > 0 ? (closeSets / totalSets) * 100 : 0;
    final dominantPercentage = totalSets > 0 ? (dominantSets / totalSets) * 100 : 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Set Statistics', style: AppTheme.titleText),
            const SizedBox(height: AppTheme.spacingLarge),

            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    'Total Sets',
                    totalSets.toString(),
                    Icons.sports_tennis,
                    AppTheme.primaryTeal,
                  ),
                ),
                const SizedBox(width: AppTheme.spacingMedium),
                Expanded(
                  child: _buildStatItem(
                    'Close Sets',
                    '$closeSets (${closePercentage.toStringAsFixed(0)}%)',
                    Icons.trending_flat,
                    AppTheme.warningAmber,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingMedium),
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    'Dominant Sets',
                    '$dominantSets (${dominantPercentage.toStringAsFixed(0)}%)',
                    Icons.trending_up,
                    AppTheme.successGreen,
                  ),
                ),
                const SizedBox(width: AppTheme.spacingMedium),
                Expanded(
                  child: _buildStatItem(
                    'Avg per Match',
                    (totalSets / completedMatches.length).toStringAsFixed(1),
                    Icons.calculate,
                    AppTheme.infoBlue,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
