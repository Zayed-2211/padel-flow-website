import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_theme.dart';
import 'models/team_tournament_models.dart';

/// All Matches Screen with Filters
class TeamTournamentAllMatchesScreen extends StatefulWidget {
  final String tournamentId;
  final String accessLevel;

  const TeamTournamentAllMatchesScreen({
    super.key,
    required this.tournamentId,
    required this.accessLevel,
  });

  @override
  State<TeamTournamentAllMatchesScreen> createState() =>
      _TeamTournamentAllMatchesScreenState();
}

class _TeamTournamentAllMatchesScreenState
    extends State<TeamTournamentAllMatchesScreen> {
  String _statusFilter = 'all'; // all, scheduled, completed
  String? _teamFilter; // null = all teams
  String? _courtFilter; // null = all courts
  int? _roundFilter; // null = all rounds

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('All Matches'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
          ),
        ],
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

          // Apply filters
          var filteredMatches = tournament.matches.where((match) {
            // Status filter
            if (_statusFilter == 'scheduled' && match.status != 'scheduled') {
              return false;
            }
            if (_statusFilter == 'completed' && match.status != 'completed') {
              return false;
            }

            // Team filter
            if (_teamFilter != null &&
                match.homeTeamId != _teamFilter &&
                match.awayTeamId != _teamFilter) {
              return false;
            }

            // Court filter
            if (_courtFilter != null && match.locationId != _courtFilter) {
              return false;
            }

            // Round filter
            if (_roundFilter != null && match.roundNumber != _roundFilter) {
              return false;
            }

            return true;
          }).toList();

          // Sort by match number
          filteredMatches.sort((a, b) => a.matchNumber.compareTo(b.matchNumber));

          return Column(
            children: [
              // Active filters display
              if (_hasActiveFilters()) _buildActiveFilters(tournament),

              // Match count
              Padding(
                padding: const EdgeInsets.all(AppTheme.spacingMedium),
                child: Text(
                  '${filteredMatches.length} match${filteredMatches.length != 1 ? 'es' : ''}',
                  style: AppTheme.bodyTextSecondary,
                ),
              ),

              // Matches list
              Expanded(
                child: filteredMatches.isEmpty
                    ? const Center(
                        child: Text(
                          'No matches found',
                          style: AppTheme.bodyTextSecondary,
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(AppTheme.spacingMedium),
                        itemCount: filteredMatches.length,
                        itemBuilder: (context, index) {
                          final match = filteredMatches[index];
                          return _buildMatchCard(tournament, match);
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  bool _hasActiveFilters() {
    return _statusFilter != 'all' ||
        _teamFilter != null ||
        _courtFilter != null ||
        _roundFilter != null;
  }

  Widget _buildActiveFilters(TeamTournament tournament) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingMedium),
      color: AppTheme.surfaceDark,
      child: Wrap(
        spacing: AppTheme.spacingSmall,
        runSpacing: AppTheme.spacingSmall,
        children: [
          if (_statusFilter != 'all')
            _buildFilterChip(
              'Status: ${_statusFilter[0].toUpperCase()}${_statusFilter.substring(1)}',
              () => setState(() => _statusFilter = 'all'),
            ),
          if (_teamFilter != null)
            _buildFilterChip(
              'Team: ${tournament.teams.firstWhere((t) => t.teamId == _teamFilter, orElse: () => TeamTournamentTeam(teamId: '', teamName: 'Unknown', player1Name: '', player2Name: '', teamNumber: 0)).teamName}',
              () => setState(() => _teamFilter = null),
            ),
          if (_courtFilter != null)
            _buildFilterChip(
              'Court: ${tournament.locations.firstWhere((l) => l.locationId == _courtFilter, orElse: () => TournamentLocation(locationId: '', locationName: 'Unknown')).locationName}',
              () => setState(() => _courtFilter = null),
            ),
          if (_roundFilter != null)
            _buildFilterChip(
              'Round: $_roundFilter',
              () => setState(() => _roundFilter = null),
            ),
          TextButton.icon(
            onPressed: () {
              setState(() {
                _statusFilter = 'all';
                _teamFilter = null;
                _courtFilter = null;
                _roundFilter = null;
              });
            },
            icon: const Icon(Icons.clear_all, size: 16),
            label: const Text('Clear All'),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingSmall,
                vertical: 4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, VoidCallback onDelete) {
    return Chip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      deleteIcon: const Icon(Icons.close, size: 16),
      onDeleted: onDelete,
      backgroundColor: AppTheme.primaryTeal.withOpacity(0.2),
      deleteIconColor: AppTheme.primaryTeal,
    );
  }

  Widget _buildMatchCard(TeamTournament tournament, TeamTournamentMatch match) {
    final homeTeam = tournament.teams.firstWhere(
      (t) => t.teamId == match.homeTeamId,
      orElse: () => TeamTournamentTeam(
        teamId: match.homeTeamId,
        teamName: 'Unknown',
        player1Name: '',
        player2Name: '',
        teamNumber: 0,
      ),
    );

    final awayTeam = tournament.teams.firstWhere(
      (t) => t.teamId == match.awayTeamId,
      orElse: () => TeamTournamentTeam(
        teamId: match.awayTeamId,
        teamName: 'Unknown',
        player1Name: '',
        player2Name: '',
        teamNumber: 0,
      ),
    );

    final location = tournament.locations.firstWhere(
      (l) => l.locationId == match.locationId,
      orElse: () => TournamentLocation(
        locationId: match.locationId,
        locationName: 'Unknown Court',
      ),
    );

    final isCompleted = match.status == 'completed';
    final homeWon = match.winnerTeamId == homeTeam.teamId;

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMedium),
      child: InkWell(
        onTap: widget.accessLevel != 'viewer'
            ? () => _editMatch(tournament, match)
            : null,
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingMedium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Match header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Match ${match.matchNumber}',
                    style: AppTheme.labelText,
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spacingSmall,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: isCompleted
                          ? AppTheme.successGreen.withOpacity(0.2)
                          : AppTheme.warningAmber.withOpacity(0.2),
                      borderRadius:
                          BorderRadius.circular(AppTheme.borderRadiusSmall),
                    ),
                    child: Text(
                      isCompleted ? 'Completed' : 'Scheduled',
                      style: AppTheme.labelText.copyWith(
                        color: isCompleted
                            ? AppTheme.successGreen
                            : AppTheme.warningAmber,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingSmall),

              // Round and court info
              Row(
                children: [
                  Icon(Icons.sports, size: 14, color: AppTheme.textSecondary),
                  const SizedBox(width: 4),
                  Text(
                    'Round ${match.roundNumber}',
                    style: AppTheme.labelText,
                  ),
                  const SizedBox(width: AppTheme.spacingMedium),
                  Icon(Icons.place, size: 14, color: AppTheme.textSecondary),
                  const SizedBox(width: 4),
                  Text(
                    location.locationName,
                    style: AppTheme.labelText,
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingMedium),

              // Teams
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          homeTeam.teamName,
                          style: AppTheme.bodyText.copyWith(
                            fontWeight: FontWeight.bold,
                            color: isCompleted && homeWon
                                ? AppTheme.successGreen
                                : null,
                          ),
                        ),
                        if (homeTeam.player1Name.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            '${homeTeam.player1Name}, ${homeTeam.player2Name}',
                            style: AppTheme.labelText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacingMedium),
                  if (isCompleted && match.setsWon != null) ...[
                    Text(
                      match.setsWon!['home'].toString(),
                      style: AppTheme.heroText.copyWith(
                        color: homeWon
                            ? AppTheme.successGreen
                            : AppTheme.textSecondary,
                        fontSize: 24,
                      ),
                    ),
                    const SizedBox(width: AppTheme.spacingSmall),
                    const Text('-', style: AppTheme.titleText),
                    const SizedBox(width: AppTheme.spacingSmall),
                    Text(
                      match.setsWon!['away'].toString(),
                      style: AppTheme.heroText.copyWith(
                        color: !homeWon
                            ? AppTheme.successGreen
                            : AppTheme.textSecondary,
                        fontSize: 24,
                      ),
                    ),
                  ] else ...[
                    const Text('vs', style: AppTheme.titleText),
                  ],
                  const SizedBox(width: AppTheme.spacingMedium),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          awayTeam.teamName,
                          style: AppTheme.bodyText.copyWith(
                            fontWeight: FontWeight.bold,
                            color: isCompleted && !homeWon
                                ? AppTheme.successGreen
                                : null,
                          ),
                          textAlign: TextAlign.end,
                        ),
                        if (awayTeam.player1Name.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            '${awayTeam.player1Name}, ${awayTeam.player2Name}',
                            style: AppTheme.labelText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),

              // Sets detail (if completed)
              if (isCompleted) ...[
                const SizedBox(height: AppTheme.spacingSmall),
                const Divider(),
                const SizedBox(height: AppTheme.spacingSmall),
                Wrap(
                  spacing: AppTheme.spacingSmall,
                  runSpacing: AppTheme.spacingXSmall,
                  children: [
                    if (match.set1 != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.spacingSmall,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceDark,
                          borderRadius:
                              BorderRadius.circular(AppTheme.borderRadiusSmall),
                        ),
                        child: Text(
                          '${match.set1!.home}-${match.set1!.away}',
                          style: AppTheme.labelText,
                        ),
                      ),
                    if (match.set2 != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.spacingSmall,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceDark,
                          borderRadius:
                              BorderRadius.circular(AppTheme.borderRadiusSmall),
                        ),
                        child: Text(
                          '${match.set2!.home}-${match.set2!.away}',
                          style: AppTheme.labelText,
                        ),
                      ),
                    if (match.set3 != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.spacingSmall,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceDark,
                          borderRadius:
                              BorderRadius.circular(AppTheme.borderRadiusSmall),
                        ),
                        child: Text(
                          '${match.set3!.home}-${match.set3!.away}',
                          style: AppTheme.labelText,
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => _FilterDialog(
        statusFilter: _statusFilter,
        teamFilter: _teamFilter,
        courtFilter: _courtFilter,
        roundFilter: _roundFilter,
        tournamentId: widget.tournamentId,
        onApply: (status, team, court, round) {
          setState(() {
            _statusFilter = status;
            _teamFilter = team;
            _courtFilter = court;
            _roundFilter = round;
          });
        },
      ),
    );
  }

  void _editMatch(TeamTournament tournament, TeamTournamentMatch match) {
    // Navigate to rounds screen with this match's round selected
    Navigator.pop(context);
    // The rounds screen will be opened from dashboard
  }
}

/// Filter Dialog
class _FilterDialog extends StatefulWidget {
  final String statusFilter;
  final String? teamFilter;
  final String? courtFilter;
  final int? roundFilter;
  final String tournamentId;
  final Function(String, String?, String?, int?) onApply;

  const _FilterDialog({
    required this.statusFilter,
    required this.teamFilter,
    required this.courtFilter,
    required this.roundFilter,
    required this.tournamentId,
    required this.onApply,
  });

  @override
  State<_FilterDialog> createState() => _FilterDialogState();
}

class _FilterDialogState extends State<_FilterDialog> {
  late String _statusFilter;
  String? _teamFilter;
  String? _courtFilter;
  int? _roundFilter;

  @override
  void initState() {
    super.initState();
    _statusFilter = widget.statusFilter;
    _teamFilter = widget.teamFilter;
    _courtFilter = widget.courtFilter;
    _roundFilter = widget.roundFilter;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('team_tournaments')
          .doc(widget.tournamentId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const AlertDialog(
            title: Text('Error'),
            content: Text('Tournament not found'),
          );
        }

        final data = snapshot.data!.data()!;
        final tournament = TeamTournament.fromJson(data);

        // Get unique rounds
        final rounds = tournament.matches
            .map((m) => m.roundNumber)
            .toSet()
            .toList()
          ..sort();

        return AlertDialog(
          title: const Text('Filter Matches'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status filter
                const Text('Status:', style: AppTheme.titleText),
                const SizedBox(height: AppTheme.spacingSmall),
                Wrap(
                  spacing: AppTheme.spacingSmall,
                  children: [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: _statusFilter == 'all',
                      onSelected: (selected) {
                        if (selected) setState(() => _statusFilter = 'all');
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Scheduled'),
                      selected: _statusFilter == 'scheduled',
                      onSelected: (selected) {
                        if (selected) {
                          setState(() => _statusFilter = 'scheduled');
                        }
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Completed'),
                      selected: _statusFilter == 'completed',
                      onSelected: (selected) {
                        if (selected) {
                          setState(() => _statusFilter = 'completed');
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.spacingMedium),

                // Team filter
                const Text('Team:', style: AppTheme.titleText),
                const SizedBox(height: AppTheme.spacingSmall),
                DropdownButton<String?>(
                  value: _teamFilter,
                  isExpanded: true,
                  hint: const Text('All Teams'),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('All Teams'),
                    ),
                    ...tournament.teams.map((team) {
                      return DropdownMenuItem<String?>(
                        value: team.teamId,
                        child: Text(team.teamName),
                      );
                    }),
                  ],
                  onChanged: (value) => setState(() => _teamFilter = value),
                ),
                const SizedBox(height: AppTheme.spacingMedium),

                // Court filter
                const Text('Court:', style: AppTheme.titleText),
                const SizedBox(height: AppTheme.spacingSmall),
                DropdownButton<String?>(
                  value: _courtFilter,
                  isExpanded: true,
                  hint: const Text('All Courts'),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('All Courts'),
                    ),
                    ...tournament.locations.map((location) {
                      return DropdownMenuItem<String?>(
                        value: location.locationId,
                        child: Text(location.locationName),
                      );
                    }),
                  ],
                  onChanged: (value) => setState(() => _courtFilter = value),
                ),
                const SizedBox(height: AppTheme.spacingMedium),

                // Round filter
                const Text('Round:', style: AppTheme.titleText),
                const SizedBox(height: AppTheme.spacingSmall),
                DropdownButton<int?>(
                  value: _roundFilter,
                  isExpanded: true,
                  hint: const Text('All Rounds'),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('All Rounds'),
                    ),
                    ...rounds.map((round) {
                      return DropdownMenuItem<int?>(
                        value: round,
                        child: Text('Round $round'),
                      );
                    }),
                  ],
                  onChanged: (value) => setState(() => _roundFilter = value),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                widget.onApply(
                  _statusFilter,
                  _teamFilter,
                  _courtFilter,
                  _roundFilter,
                );
                Navigator.pop(context);
              },
              style: AppTheme.primaryButton(),
              child: const Text('Apply'),
            ),
          ],
        );
      },
    );
  }
}
