import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_theme.dart';
import 'models/team_tournament_models.dart';

/// Tournament Settings Screen
class TeamTournamentSettingsScreen extends StatefulWidget {
  final String tournamentId;
  final String accessLevel;

  const TeamTournamentSettingsScreen({
    super.key,
    required this.tournamentId,
    required this.accessLevel,
  });

  @override
  State<TeamTournamentSettingsScreen> createState() =>
      _TeamTournamentSettingsScreenState();
}

class _TeamTournamentSettingsScreenState
    extends State<TeamTournamentSettingsScreen> {
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('team_tournaments')
            .doc(widget.tournamentId)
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
                // Tournament Info
                _buildTournamentInfoCard(tournament),
                const SizedBox(height: AppTheme.spacingMedium),

                // Scoring Settings
                _buildScoringSettingsCard(tournament),
                const SizedBox(height: AppTheme.spacingMedium),

                // Access Settings
                _buildAccessSettingsCard(tournament),
                const SizedBox(height: AppTheme.spacingMedium),

                // Danger Zone
                _buildDangerZoneCard(tournament),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTournamentInfoCard(TeamTournament tournament) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Tournament Information', style: AppTheme.titleText),
            const SizedBox(height: AppTheme.spacingMedium),
            _buildInfoRow('Name', tournament.tournamentName),
            if (tournament.description.isNotEmpty) ...[
              const SizedBox(height: AppTheme.spacingSmall),
              _buildInfoRow('Description', tournament.description),
            ],
            const SizedBox(height: AppTheme.spacingSmall),
            _buildInfoRow('Tournament ID', tournament.tournamentId),
            const SizedBox(height: AppTheme.spacingSmall),
            _buildInfoRow('Teams', tournament.teams.length.toString()),
            const SizedBox(height: AppTheme.spacingSmall),
            _buildInfoRow(
              'Format',
              tournament.settings.matchMode == 'double' ? 'Home & Away' : 'Single Round',
            ),
            const SizedBox(height: AppTheme.spacingSmall),
            _buildInfoRow(
              'Created',
              _formatDate(tournament.createdAt),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            '$label:',
            style: AppTheme.labelText,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: AppTheme.bodyText.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Widget _buildScoringSettingsCard(TeamTournament tournament) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Scoring Settings', style: AppTheme.titleText),
            const SizedBox(height: AppTheme.spacingMedium),
            _buildInfoRow('Points for Win', tournament.settings.pointsForWin.toString()),
            const SizedBox(height: AppTheme.spacingSmall),
            _buildInfoRow('Points for Draw', tournament.settings.pointsForDraw.toString()),
            const SizedBox(height: AppTheme.spacingSmall),
            _buildInfoRow('Points for Loss', tournament.settings.pointsForLoss.toString()),
            const SizedBox(height: AppTheme.spacingMedium),
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingMedium),
              decoration: BoxDecoration(
                color: AppTheme.infoBlue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
                border: Border.all(color: AppTheme.infoBlue.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: AppTheme.infoBlue, size: 20),
                  const SizedBox(width: AppTheme.spacingSmall),
                  Expanded(
                    child: Text(
                      'Scoring settings cannot be changed after tournament creation',
                      style: AppTheme.labelText.copyWith(color: AppTheme.infoBlue),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAccessSettingsCard(TeamTournament tournament) {
    final access = tournament.access;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Access Settings', style: AppTheme.titleText),
            const SizedBox(height: AppTheme.spacingMedium),
            _buildInfoRow('Mode', access.isOnline ? 'Online' : 'Offline'),
            if (access.isOnline) ...[
              const SizedBox(height: AppTheme.spacingSmall),
              _buildInfoRow(
                'Editor Access',
                access.allowEditors ? 'Enabled' : 'Disabled',
              ),
            ],
            const SizedBox(height: AppTheme.spacingMedium),
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingMedium),
              decoration: BoxDecoration(
                color: AppTheme.warningAmber.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
                border: Border.all(color: AppTheme.warningAmber.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber, color: AppTheme.warningAmber, size: 20),
                  const SizedBox(width: AppTheme.spacingSmall),
                  Expanded(
                    child: Text(
                      'Access settings cannot be changed after tournament creation',
                      style: AppTheme.labelText.copyWith(color: AppTheme.warningAmber),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDangerZoneCard(TeamTournament tournament) {
    return Card(
      color: AppTheme.errorRed.withOpacity(0.05),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.warning, color: AppTheme.errorRed),
                const SizedBox(width: AppTheme.spacingSmall),
                const Text('Danger Zone', style: AppTheme.titleText),
              ],
            ),
            const SizedBox(height: AppTheme.spacingMedium),
            const Text(
              'These actions are irreversible. Please be careful.',
              style: AppTheme.bodyTextSecondary,
            ),
            const SizedBox(height: AppTheme.spacingLarge),

            // Reset All Matches
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isLoading ? null : () => _showResetMatchesDialog(tournament),
                icon: const Icon(Icons.restart_alt),
                label: const Text('Reset All Match Results'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.warningAmber,
                  side: const BorderSide(color: AppTheme.warningAmber),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacingSmall),

            // Delete Tournament
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isLoading ? null : () => _showDeleteTournamentDialog(tournament),
                icon: const Icon(Icons.delete_forever),
                label: const Text('Delete Tournament'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.errorRed,
                  side: const BorderSide(color: AppTheme.errorRed),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showResetMatchesDialog(TeamTournament tournament) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset All Match Results?'),
        content: const Text(
          'This will reset all match results to scheduled status. '
          'Standings will be recalculated. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _resetAllMatches(tournament);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.warningAmber,
            ),
            child: const Text('Reset All Matches'),
          ),
        ],
      ),
    );
  }

  Future<void> _resetAllMatches(TeamTournament tournament) async {
    setState(() => _isLoading = true);

    try {
      // Reset all matches
      final resetMatches = tournament.matches.map((match) {
        return TeamTournamentMatch(
          matchId: match.matchId,
          matchNumber: match.matchNumber,
          roundNumber: match.roundNumber,
          homeTeamId: match.homeTeamId,
          awayTeamId: match.awayTeamId,
          matchType: match.matchType,
          locationId: match.locationId,
          matchDate: match.matchDate,
          matchTime: match.matchTime,
          status: 'scheduled',
          notes: match.notes,
        );
      }).toList();

      // Reset standings
      final resetStandings = tournament.teams.map((team) {
        return TeamStanding(
          teamId: team.teamId,
          position: 0,
          matchesPlayed: 0,
          matchesWon: 0,
          matchesLost: 0,
          setsWon: 0,
          setsLost: 0,
          gamesWon: 0,
          gamesLost: 0,
          points: 0,
        );
      }).toList();

      // Reset stats
      final resetStats = TournamentStats(
        totalMatches: tournament.stats.totalMatches,
        completedMatches: 0,
        totalRounds: tournament.stats.totalRounds,
        currentRound: 1,
        completionPercentage: 0,
      );

      // Update Firestore
      await FirebaseFirestore.instance
          .collection('team_tournaments')
          .doc(widget.tournamentId)
          .update({
        'matches': resetMatches.map((m) => m.toJson()).toList(),
        'standings': resetStandings.map((s) => s.toJson()).toList(),
        'stats': resetStats.toJson(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All match results have been reset'),
            backgroundColor: AppTheme.successGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error resetting matches: $e'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showDeleteTournamentDialog(TeamTournament tournament) {
    final nameController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Tournament?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This will permanently delete the tournament and all its data. '
              'This action cannot be undone.',
            ),
            const SizedBox(height: AppTheme.spacingMedium),
            const Text(
              'Type the tournament name to confirm:',
              style: AppTheme.labelText,
            ),
            const SizedBox(height: AppTheme.spacingSmall),
            TextField(
              controller: nameController,
              decoration: AppTheme.inputDecoration(
                hint: tournament.tournamentName,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameController.text.trim() == tournament.tournamentName) {
                Navigator.pop(context);
                _deleteTournament();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Tournament name does not match'),
                    backgroundColor: AppTheme.errorRed,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorRed,
            ),
            child: const Text('Delete Forever'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteTournament() async {
    setState(() => _isLoading = true);

    try {
      await FirebaseFirestore.instance
          .collection('team_tournaments')
          .doc(widget.tournamentId)
          .delete();

      if (mounted) {
        Navigator.pop(context); // Pop settings screen
        Navigator.pop(context); // Pop dashboard
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tournament deleted successfully'),
            backgroundColor: AppTheme.successGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting tournament: $e'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
