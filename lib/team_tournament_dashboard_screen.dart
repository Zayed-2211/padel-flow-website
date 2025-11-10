import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_theme.dart';
import 'models/team_tournament_models.dart';
import 'team_tournament_standings_screen.dart';
import 'team_tournament_rounds_screen.dart';
import 'team_tournament_teams_list_screen.dart';
import 'team_tournament_summary_matrix_screen.dart';
import 'team_tournament_all_matches_screen.dart';
import 'team_tournament_settings_screen.dart';

/// Team Tournament Dashboard with real-time updates
class TeamTournamentDashboardScreen extends StatefulWidget {
  final String tournamentId;
  final String accessLevel; // 'admin', 'editor', 'viewer'

  const TeamTournamentDashboardScreen({
    super.key,
    required this.tournamentId,
    required this.accessLevel,
  });

  @override
  State<TeamTournamentDashboardScreen> createState() =>
      _TeamTournamentDashboardScreenState();
}

class _TeamTournamentDashboardScreenState
    extends State<TeamTournamentDashboardScreen> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('team_tournaments')
          .doc(widget.tournamentId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Tournament')),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline,
                      size: 64, color: AppTheme.errorRed),
                  const SizedBox(height: AppTheme.spacingMedium),
                  Text('Error: ${snapshot.error}'),
                ],
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          return Scaffold(
            appBar: AppBar(title: const Text('Tournament')),
            body: const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.search_off,
                      size: 64, color: AppTheme.textSecondary),
                  SizedBox(height: AppTheme.spacingMedium),
                  Text('Tournament not found'),
                ],
              ),
            ),
          );
        }

        // Parse tournament data
        final data = snapshot.data!.data()!;
        final tournament = TeamTournament.fromJson(data);

        return Scaffold(
          appBar: AppBar(
            title: Text(tournament.tournamentName),
            actions: [
              // Copy code button
              IconButton(
                icon: const Icon(Icons.copy),
                tooltip: 'Copy Tournament Code',
                onPressed: () {
                  Clipboard.setData(
                      ClipboardData(text: widget.tournamentId));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Tournament code copied!'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Tournament Header
                _buildTournamentHeader(tournament),
                const SizedBox(height: AppTheme.spacingLarge),

                // Navigation Cards
                _buildNavigationCard(
                  'Standings',
                  'View team rankings and points',
                  Icons.leaderboard,
                  () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => TeamTournamentStandingsScreen(
                          tournamentId: widget.tournamentId,
                        ),
                      ),
                    );
                  },
                ),
                _buildNavigationCard(
                  'Matches by Round',
                  'View and edit matches by round',
                  Icons.sports,
                  () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => TeamTournamentRoundsScreen(
                          tournamentId: widget.tournamentId,
                          accessLevel: widget.accessLevel,
                        ),
                      ),
                    );
                  },
                ),
                _buildNavigationCard(
                  'All Matches',
                  'View and filter all matches',
                  Icons.list,
                  () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => TeamTournamentAllMatchesScreen(
                          tournamentId: widget.tournamentId,
                          accessLevel: widget.accessLevel,
                        ),
                      ),
                    );
                  },
                ),
                _buildNavigationCard(
                  'Team Details',
                  'View individual team statistics',
                  Icons.groups,
                  () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => TeamTournamentTeamsListScreen(
                          tournamentId: widget.tournamentId,
                        ),
                      ),
                    );
                  },
                ),
                _buildNavigationCard(
                  'Summary Matrix',
                  'View match grid between teams',
                  Icons.grid_on,
                  () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => TeamTournamentSummaryMatrixScreen(
                          tournamentId: widget.tournamentId,
                        ),
                      ),
                    );
                  },
                ),
                if (widget.accessLevel == 'admin' ||
                    widget.accessLevel == 'editor')
                  _buildNavigationCard(
                    'Settings',
                    'Manage tournament settings',
                    Icons.settings,
                    () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => TeamTournamentSettingsScreen(
                            tournamentId: widget.tournamentId,
                            accessLevel: widget.accessLevel,
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTournamentHeader(TeamTournament tournament) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tournament.tournamentName,
                        style: AppTheme.heroText,
                      ),
                      if (tournament.description.isNotEmpty) ...[
                        const SizedBox(height: AppTheme.spacingSmall),
                        Text(
                          tournament.description,
                          style: AppTheme.bodyTextSecondary,
                        ),
                      ],
                    ],
                  ),
                ),
                _buildAccessBadge(),
              ],
            ),
            const SizedBox(height: AppTheme.spacingMedium),
            const Divider(),
            const SizedBox(height: AppTheme.spacingMedium),
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    'Teams',
                    '${tournament.teams.length}',
                    Icons.groups,
                  ),
                ),
                Expanded(
                  child: _buildStatItem(
                    'Matches',
                    '${tournament.stats.completedMatches}/${tournament.stats.totalMatches}',
                    Icons.sports,
                  ),
                ),
                Expanded(
                  child: _buildStatItem(
                    'Progress',
                    '${tournament.stats.completionPercentage.toStringAsFixed(0)}%',
                    Icons.pie_chart,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingMedium),
            LinearProgressIndicator(
              value: tournament.stats.completionPercentage / 100,
              backgroundColor: AppTheme.surfaceDark,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppTheme.primaryTeal),
              minHeight: 8,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAccessBadge() {
    Color color;
    IconData icon;
    String label;

    switch (widget.accessLevel) {
      case 'admin':
        color = AppTheme.successGreen;
        icon = Icons.admin_panel_settings;
        label = 'Admin';
        break;
      case 'editor':
        color = AppTheme.warningAmber;
        icon = Icons.edit;
        label = 'Editor';
        break;
      default:
        color = AppTheme.textSecondary;
        icon = Icons.visibility;
        label = 'Viewer';
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spacingSmall,
        vertical: AppTheme.spacingXSmall,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: AppTheme.spacingXSmall),
          Text(
            label,
            style: AppTheme.labelText.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: AppTheme.primaryTeal, size: 32),
        const SizedBox(height: AppTheme.spacingXSmall),
        Text(
          value,
          style: AppTheme.titleText.copyWith(
            color: AppTheme.primaryTeal,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: AppTheme.labelText,
        ),
      ],
    );
  }

  Widget _buildNavigationCard(
    String title,
    String subtitle,
    IconData icon,
    VoidCallback onTap,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMedium),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(AppTheme.spacingSmall),
          decoration: BoxDecoration(
            color: AppTheme.primaryTeal.withOpacity(0.2),
            borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
          ),
          child: Icon(icon, color: AppTheme.primaryTeal),
        ),
        title: Text(title, style: AppTheme.titleText),
        subtitle: Text(subtitle, style: AppTheme.bodyTextSecondary),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}
