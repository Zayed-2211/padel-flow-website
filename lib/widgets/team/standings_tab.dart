import 'package:flutter/material.dart';
import '../../models/team_tournament_models.dart';
import '../../app_theme.dart';
import '../../services/standings_calculator.dart';
import '../empty_state.dart';

class TeamTournamentStandingsTab extends StatelessWidget {
  final TeamTournamentState tournament;
  final Future<void> Function() onRefresh;

  const TeamTournamentStandingsTab({
    Key? key,
    required this.tournament,
    required this.onRefresh,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppTheme.primaryTeal,
      child: _buildStandingsContent(),
    );
  }

  Widget _buildStandingsContent() {
    if (tournament.tournamentType == TeamTournamentType.roundRobin) {
      // Single standings table
      return _buildSingleStandingsTable();
    } else if (tournament.tournamentType == TeamTournamentType.knockout) {
      // Knockout statistics table (no match points)
      return _buildKnockoutStandingsTable();
    } else if (tournament.tournamentType == TeamTournamentType.groupKnockout) {
      // Group+Knockout statistics table (like knockout - no match points)
      return _buildKnockoutStandingsTable();
    }

    return const EmptyState(
      icon: Icons.bar_chart,
      title: 'No Standings',
      message: 'Standings not available for this tournament type',
    );
  }

  Widget _buildSingleStandingsTable() {
    // Calculate standings
    List<TeamMatch> allMatches = [];
    if (tournament.rounds != null) {
      for (var round in tournament.rounds!) {
        allMatches.addAll(round.matches);
      }
    }

    final standings = StandingsCalculator.calculateStandings(
      tournament.teams,
      allMatches,
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [_buildStandingsTable(standings, 'Overall Standings')],
    );
  }

  Widget _buildGroupStandingsTabs() {
    if (tournament.groups == null || tournament.groups!.isEmpty) {
      return const EmptyState(
        icon: Icons.group,
        title: 'No Groups',
        message: 'No group standings available',
      );
    }

    return DefaultTabController(
      length: tournament.groups!.length,
      child: Column(
        children: [
          TabBar(
            isScrollable: true,
            indicatorColor: AppTheme.primaryTeal,
            labelColor: AppTheme.primaryTeal,
            unselectedLabelColor: AppTheme.textSecondary,
            tabs:
                tournament.groups!.map((group) {
                  return Tab(text: group.groupName);
                }).toList(),
          ),
          Expanded(
            child: TabBarView(
              children:
                  tournament.groups!.map((group) {
                    return _buildGroupStandingsView(group);
                  }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupStandingsView(Group group) {
    // Calculate standings for this group
    List<TeamMatch> groupMatches = [];
    if (group.rounds != null) {
      for (var round in group.rounds!) {
        groupMatches.addAll(round.matches);
      }
    }

    final standings = StandingsCalculator.calculateStandings(
      group.teams,
      groupMatches,
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [_buildStandingsTable(standings, group.groupName)],
    );
  }

  Widget _buildKnockoutStandingsTable() {
    // Calculate statistics from all matches across all stages and groups
    List<TeamMatch> allMatches = [];

    // Add matches from knockout stages
    if (tournament.stages != null) {
      for (var stage in tournament.stages!) {
        allMatches.addAll(stage.matches.where((m) => !m.isBye));
      }
    }

    // Add matches from groups (for group+knockout tournaments)
    if (tournament.groups != null) {
      for (var group in tournament.groups!) {
        if (group.rounds != null) {
          for (var round in group.rounds!) {
            allMatches.addAll(round.matches.where((m) => !m.isBye));
          }
        }
      }
    }

    // Check if we have any matches
    if (allMatches.isEmpty) {
      return const EmptyState(
        icon: Icons.sports_tennis,
        title: 'No Matches',
        message: 'No matches available yet',
      );
    }

    final standings = StandingsCalculator.calculateStandings(
      tournament.teams,
      allMatches,
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [_buildKnockoutStatsTable(standings, 'Team Statistics')],
    );
  }

  Widget _buildKnockoutStatsTable(List<Standing> standings, String title) {
    // Check if any team has cancelled matches
    final hasCancelledMatches = standings.any((s) => s.matchesCancelled > 0);

    // Build columns for knockout (no rank, no match points)
    final columns = <DataColumn>[
      const DataColumn(
        label: Text(
          'Team',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const DataColumn(
        label: Text(
          'W',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const DataColumn(
        label: Text(
          'D',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const DataColumn(
        label: Text(
          'L',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      if (hasCancelledMatches)
        const DataColumn(
          label: Text(
            'C',
            style: TextStyle(
              color: AppTheme.textLight,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      const DataColumn(
        label: Text(
          'SW',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const DataColumn(
        label: Text(
          'SL',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const DataColumn(
        label: Text(
          'SD',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const DataColumn(
        label: Text(
          'GW',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const DataColumn(
        label: Text(
          'GL',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const DataColumn(
        label: Text(
          'GD',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    ];

    return Card(
      color: AppTheme.cardDark,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTheme.titleText.copyWith(
                color: AppTheme.textLight,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(
                  AppTheme.withOpacity(AppTheme.primaryTeal, 0.2),
                ),
                dataRowColor: WidgetStateProperty.all(AppTheme.surfaceDark),
                columns: columns,
                rows:
                    standings.map((standing) {
                      final cells = <DataCell>[
                        DataCell(
                          Text(
                            standing.teamName,
                            style: const TextStyle(color: AppTheme.textLight),
                          ),
                        ),
                        DataCell(
                          Text(
                            '${standing.matchesWon}',
                            style: const TextStyle(
                              color: AppTheme.successGreen,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            '${standing.matchesDrawn}',
                            style: const TextStyle(color: AppTheme.textLight),
                          ),
                        ),
                        DataCell(
                          Text(
                            '${standing.matchesLost}',
                            style: const TextStyle(color: AppTheme.errorRed),
                          ),
                        ),
                        if (hasCancelledMatches)
                          DataCell(
                            Text(
                              '${standing.matchesCancelled}',
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ),
                        DataCell(
                          Text(
                            '${standing.setsWon}',
                            style: const TextStyle(color: AppTheme.textLight),
                          ),
                        ),
                        DataCell(
                          Text(
                            '${standing.setsLost}',
                            style: const TextStyle(color: AppTheme.textLight),
                          ),
                        ),
                        DataCell(
                          Text(
                            '${standing.setsWon - standing.setsLost}',
                            style: TextStyle(
                              color:
                                  (standing.setsWon - standing.setsLost) >= 0
                                      ? AppTheme.successGreen
                                      : AppTheme.errorRed,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            '${standing.gamesWon}',
                            style: const TextStyle(color: AppTheme.textLight),
                          ),
                        ),
                        DataCell(
                          Text(
                            '${standing.gamesLost}',
                            style: const TextStyle(color: AppTheme.textLight),
                          ),
                        ),
                        DataCell(
                          Text(
                            '${standing.goalDifference}',
                            style: TextStyle(
                              color:
                                  standing.goalDifference >= 0
                                      ? AppTheme.successGreen
                                      : AppTheme.errorRed,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ];

                      return DataRow(cells: cells);
                    }).toList(),
              ),
            ),
            const SizedBox(height: 16),
            // Legend
            Text(
              'W: Wins, D: Draws, L: Losses${hasCancelledMatches ? ', C: Cancelled' : ''}\nSW: Sets Won, SL: Sets Lost, SD: Set Difference\nGW: Games Won, GL: Games Lost, GD: Game Difference',
              style: AppTheme.smallText.copyWith(
                color: AppTheme.textSecondary,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStandingsTable(List<Standing> standings, String title) {
    // Check if any team has cancelled matches
    final hasCancelledMatches = standings.any((s) => s.matchesCancelled > 0);

    // Build columns dynamically
    final columns = <DataColumn>[
      const DataColumn(
        label: Text(
          '#',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const DataColumn(
        label: Text(
          'Team',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const DataColumn(
        label: Text(
          'Pts',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const DataColumn(
        label: Text(
          'MP',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const DataColumn(
        label: Text(
          'W',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const DataColumn(
        label: Text(
          'D',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const DataColumn(
        label: Text(
          'L',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      if (hasCancelledMatches)
        const DataColumn(
          label: Text(
            'C',
            style: TextStyle(
              color: AppTheme.textLight,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      const DataColumn(
        label: Text(
          'GW',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const DataColumn(
        label: Text(
          'GL',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const DataColumn(
        label: Text(
          'GD',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    ];

    return Card(
      color: AppTheme.cardDark,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTheme.titleText.copyWith(
                color: AppTheme.textLight,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(
                  AppTheme.withOpacity(AppTheme.primaryTeal, 0.2),
                ),
                dataRowColor: WidgetStateProperty.all(AppTheme.surfaceDark),
                columns: columns,
                rows:
                    standings.map((standing) {
                      final cells = <DataCell>[
                        DataCell(
                          Text(
                            '${standing.rank}',
                            style: const TextStyle(color: AppTheme.textLight),
                          ),
                        ),
                        DataCell(
                          Text(
                            standing.teamName,
                            style: const TextStyle(color: AppTheme.textLight),
                          ),
                        ),
                        DataCell(
                          Text(
                            '${standing.points}',
                            style: const TextStyle(
                              color: AppTheme.primaryTeal,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            '${standing.matchesPlayed}',
                            style: const TextStyle(color: AppTheme.textLight),
                          ),
                        ),
                        DataCell(
                          Text(
                            '${standing.matchesWon}',
                            style: const TextStyle(
                              color: AppTheme.successGreen,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            '${standing.matchesDrawn}',
                            style: const TextStyle(color: AppTheme.drawColor),
                          ),
                        ),
                        DataCell(
                          Text(
                            '${standing.matchesLost}',
                            style: const TextStyle(color: AppTheme.errorRed),
                          ),
                        ),
                        if (hasCancelledMatches)
                          DataCell(
                            Text(
                              '${standing.matchesCancelled}',
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ),
                        DataCell(
                          Text(
                            '${standing.gamesWon}',
                            style: const TextStyle(color: AppTheme.textLight),
                          ),
                        ),
                        DataCell(
                          Text(
                            '${standing.gamesLost}',
                            style: const TextStyle(color: AppTheme.textLight),
                          ),
                        ),
                        DataCell(
                          Text(
                            '${standing.goalDifference}',
                            style: const TextStyle(color: AppTheme.textLight),
                          ),
                        ),
                      ];

                      return DataRow(cells: cells);
                    }).toList(),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Pts: Points, MP: Matches Played, W: Wins, D: Draws, L: Losses${hasCancelledMatches ? ', C: Cancelled' : ''}\nGW: Games Won, GL: Games Lost, GD: Goal Difference',
              style: AppTheme.smallText.copyWith(
                color: AppTheme.textSecondary,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
