import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/team_tournament_models.dart';
import '../app_theme.dart';
import '../widgets/match_edit_dialog.dart';
import '../widgets/match_results_dialog.dart';
import '../widgets/group_edit_dialog.dart';
import '../services/standings_calculator.dart';
import '../services/status_calculation_service.dart';

/// Screen to display all matches in a group
class GroupDetailScreen extends StatefulWidget {
  final Group group;
  final TeamTournamentState tournament;
  final int setsPerMatch;
  final GamesFormat gamesFormat;
  final Function(Group, TeamTournamentState) onGroupUpdated;

  /// Can edit schedule (date, time, status) - true for editors
  final bool canEditSchedule;

  /// Can edit results - true for editors when tournament started
  final bool canEditResults;

  /// Is tournament in draft mode
  final bool isDraft;

  const GroupDetailScreen({
    Key? key,
    required this.group,
    required this.tournament,
    required this.setsPerMatch,
    required this.gamesFormat,
    required this.onGroupUpdated,
    this.canEditSchedule = false,
    this.canEditResults = false,
    this.isDraft = false,
  }) : super(key: key);

  /// Effective schedule edit permission (viewers get false)
  bool get effectiveCanEditSchedule => canEditSchedule;

  /// Effective results edit permission (viewers get false)
  bool get effectiveCanEditResults => canEditResults;

  @override
  State<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<GroupDetailScreen> {
  late Group _group;
  late TeamTournamentState _tournament;

  @override
  void initState() {
    super.initState();
    _group = widget.group;
    _tournament = widget.tournament;
  }

  @override
  void didUpdateWidget(GroupDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Use hasSameData for efficient comparison to prevent unnecessary rebuilds
    if (!widget.group.hasSameData(oldWidget.group)) {
      setState(() {
        _group = widget.group;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.getBackground(context),
      appBar: AppBar(
        backgroundColor: AppTheme.getBackground(context),
        elevation: 0,
        title: Text(
          _group.groupName,
          style: TextStyle(color: AppTheme.getTextPrimary(context)),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.getTextPrimary(context)),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          // Edit button - uses schedule permission (works in draft)
          if (widget.effectiveCanEditSchedule)
            IconButton(
              icon: const Icon(Icons.edit, color: AppTheme.primaryTeal),
              onPressed: _editGroup,
            ),
        ],
      ),
      body: Column(
        children: [
          // Group header with status, date, time
          _buildGroupHeader(),

          // Tabs: Rounds and Standings
          Expanded(
            child: DefaultTabController(
              length: 2,
              child: Column(
                children: [
                  TabBar(
                    indicatorColor: AppTheme.primaryTeal,
                    labelColor: AppTheme.primaryTeal,
                    unselectedLabelColor: AppTheme.getTextSecondary(context),
                    tabs: [
                      Tab(icon: Icon(Icons.sports_tennis), text: 'Matches'),
                      Tab(icon: Icon(Icons.leaderboard), text: 'Standings'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [_buildMatchesTab(), _buildStandingsTab()],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.getCard(context),
        border: Border(
          bottom: BorderSide(
            color: AppTheme.withOpacity(AppTheme.borderGray, 0.3),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status badge (clickable for schedule editors)
          Row(
            children: [
              widget.effectiveCanEditSchedule
                  ? InkWell(
                    onTap: _showStatusDropdown,
                    child: _buildStatusBadge(_group.status),
                  )
                  : _buildStatusBadge(_group.status),
              const Spacer(),
              Text(
                '${_group.allMatches.length} matches • ${_group.teams.length} teams',
                style: TextStyle(
                  color: AppTheme.getTextSecondary(context),
                  fontSize: 13,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Date and time
          Row(
            children: [
              if (_group.scheduledDate != null) ...[
                Icon(
                  Icons.calendar_today,
                  size: 16,
                  color: AppTheme.getTextSecondary(context),
                ),
                const SizedBox(width: 6),
                Text(
                  DateFormat('d MMMM yyyy').format(_group.scheduledDate!),
                  style: TextStyle(
                    fontSize: 14,
                    color: AppTheme.getTextPrimary(context),
                  ),
                ),
              ] else ...[
                Icon(
                  Icons.calendar_today,
                  size: 16,
                  color: AppTheme.getTextSecondary(context),
                ),
                SizedBox(width: 6),
                Text(
                  'No date set',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppTheme.getTextSecondary(context),
                  ),
                ),
              ],
              SizedBox(width: 16),
              if (_group.scheduledTime != null) ...[
                Icon(
                  Icons.access_time,
                  size: 16,
                  color: AppTheme.getTextSecondary(context),
                ),
                SizedBox(width: 6),
                Text(
                  _group.scheduledTime!,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppTheme.getTextPrimary(context),
                  ),
                ),
              ] else if (_group.scheduledDate != null) ...[
                Icon(
                  Icons.access_time,
                  size: 16,
                  color: AppTheme.getTextSecondary(context),
                ),
                SizedBox(width: 6),
                Text(
                  'No time set',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppTheme.getTextSecondary(context),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(RoundStatus status) {
    return AppTheme.buildRoundStatusBadge(status);
  }

  Widget _buildMatchesTab() {
    final matches = _group.allMatches;

    if (matches.isEmpty) {
      return _buildEmptyState('No matches in this group');
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: matches.length,
      itemBuilder: (context, index) {
        return _buildMatchCard(matches[index], index);
      },
    );
  }

  /// Build match card (compact style - team names only)
  Widget _buildMatchCard(TeamMatch match, int index) {
    final isFinished = match.status.isDone;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color:
          isFinished
              ? AppTheme.withOpacity(AppTheme.successGreen, 0.1)
              : AppTheme.getCard(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: isFinished ? AppTheme.successGreen : AppTheme.borderGray,
          width: isFinished ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status, Date, Time
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AppTheme.buildMatchStatusBadge(match.status),
                // Date/Time in styled container
                if (match.scheduledDate != null || match.scheduledTime != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.withOpacity(AppTheme.primaryTeal, 0.1),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: AppTheme.withOpacity(AppTheme.primaryTeal, 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.schedule,
                          size: 12,
                          color: AppTheme.primaryTeal,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          match.scheduledDate != null
                              ? DateFormat('d MMM').format(match.scheduledDate!)
                              : '',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        if (match.scheduledDate != null &&
                            match.scheduledTime != null)
                          Text(
                            ' • ',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.getTextSecondary(context),
                            ),
                          ),
                        Text(
                          match.scheduledTime ?? '',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Teams (compact - names only)
            Row(
              children: [
                // Team 1
                Expanded(
                  child: Text(
                    match.teamHome.teamName,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: _getTeamColor(match, true),
                    ),
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),

                // Score or VS
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child:
                      match.result != null
                          ? Text(
                            '${match.result!.setsWonHome} - ${match.result!.setsWonAway}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryTeal,
                            ),
                          )
                          : Text(
                            'vs',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.getTextSecondary(context),
                            ),
                          ),
                ),

                // Team 2
                Expanded(
                  child: Text(
                    match.teamAway?.teamName ?? 'Waiting...',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: _getTeamColor(match, false),
                    ),
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),

            // Show set scores if match is completed
            if (match.result != null && match.result!.sets.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children:
                    match.result!.sets.map((set) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          '${set.gamesHome}-${set.gamesAway}',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.getTextSecondary(context),
                          ),
                        ),
                      );
                    }).toList(),
              ),
            ],

            // Action buttons (compact)
            if (widget.effectiveCanEditSchedule ||
                widget.effectiveCanEditResults) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (widget.effectiveCanEditSchedule)
                    TextButton(
                      onPressed: () => _editMatch(match),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      child: const Text(
                        'EDIT',
                        style: TextStyle(
                          color: AppTheme.primaryTeal,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  if (widget.effectiveCanEditResults)
                    TextButton(
                      onPressed: () => _addResults(match),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      child: const Text(
                        'RESULTS',
                        style: TextStyle(
                          color: AppTheme.primaryTeal,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Get team color based on match result (green for winner, red for loser)
  Color _getTeamColor(TeamMatch match, bool isHomeTeam) {
    if (match.result == null || !match.status.isDone) {
      return AppTheme.textPrimary;
    }

    final winner = match.result!.winner;
    if (winner == 'draw') {
      return AppTheme.textPrimary;
    }

    final isWinner =
        (isHomeTeam && winner == 'home') || (!isHomeTeam && winner == 'away');
    return isWinner ? AppTheme.winnerColor : AppTheme.loserColor;
  }

  /// Edit match schedule
  void _editMatch(TeamMatch match) {
    showDialog(
      context: context,
      builder:
          (context) => MatchEditDialog(
            match: match,
            isDraft: widget.isDraft,
            onSave: (updatedMatch) {
              _updateMatchInGroup(updatedMatch);
            },
          ),
    );
  }

  /// Add results to match
  void _addResults(TeamMatch match) {
    showDialog(
      context: context,
      builder:
          (context) => MatchResultsDialog(
            match: match,
            setsPerMatch: widget.setsPerMatch,
            gamesFormat: widget.gamesFormat,
            onSave: (updatedMatch) {
              _updateMatchInGroup(updatedMatch);
            },
          ),
    );
  }

  /// Update a match within the group's rounds
  void _updateMatchInGroup(TeamMatch updatedMatch) {
    final updatedRounds =
        _group.rounds.map((round) {
          final updatedMatches =
              round.matches.map((m) {
                return m.matchId == updatedMatch.matchId ? updatedMatch : m;
              }).toList();
          return round.copyWith(matches: updatedMatches);
        }).toList();

    // Use centralized service for status calculation
    final updatedGroup = _group.copyWith(rounds: updatedRounds);
    final finalGroup = StatusCalculationService.updateGroupWithStatus(
      updatedGroup,
    );

    // Update tournament state
    final updatedGroups =
        _tournament.groups?.map((g) {
          return g.groupLetter == finalGroup.groupLetter ? finalGroup : g;
        }).toList();
    final updatedTournament = _tournament.copyWith(groups: updatedGroups);

    setState(() {
      _group = finalGroup;
      _tournament = updatedTournament;
    });

    widget.onGroupUpdated(finalGroup, updatedTournament);
  }

  Widget _buildStandingsTab() {
    // Calculate standings for this group
    final allMatches = _group.allMatches;

    // StandingsCalculator returns standings already sorted by:
    // 1. Points (higher first)
    // 2. Games Won (higher first)
    // 3. Goal Difference (higher first)
    // 4. Team Name (alphabetical)
    final standings = StandingsCalculator.calculateStandings(
      _group.teams,
      allMatches,
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: AppTheme.getCard(context),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_group.groupName} Standings',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(
                      AppTheme.withOpacity(AppTheme.primaryTeal, 0.1),
                    ),
                    columns: const [
                      DataColumn(
                        label: Text(
                          '#',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'Team',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'Pts',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'W',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'D',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'L',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'SW',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'SL',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'GW',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'GL',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      DataColumn(
                        label: Text(
                          'GD',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                    rows:
                        standings.asMap().entries.map((entry) {
                          final index = entry.key;
                          final standing = entry.value;
                          return DataRow(
                            cells: [
                              DataCell(
                                Text(
                                  '${index + 1}',
                                  style: const TextStyle(
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ),
                              DataCell(
                                Text(
                                  standing.teamName,
                                  style: const TextStyle(
                                    color: AppTheme.textPrimary,
                                  ),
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
                                  '${standing.matchesWon}',
                                  style: const TextStyle(
                                    color: AppTheme.winnerColor,
                                  ),
                                ),
                              ),
                              DataCell(
                                Text(
                                  '${standing.matchesDrawn}',
                                  style: TextStyle(
                                    color: AppTheme.getTextSecondary(context),
                                  ),
                                ),
                              ),
                              DataCell(
                                Text(
                                  '${standing.matchesLost}',
                                  style: const TextStyle(
                                    color: AppTheme.loserColor,
                                  ),
                                ),
                              ),
                              DataCell(
                                Text(
                                  '${standing.setsWon}',
                                  style: const TextStyle(
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ),
                              DataCell(
                                Text(
                                  '${standing.setsLost}',
                                  style: TextStyle(
                                    color: AppTheme.getTextSecondary(context),
                                  ),
                                ),
                              ),
                              DataCell(
                                Text(
                                  '${standing.gamesWon}',
                                  style: const TextStyle(
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ),
                              DataCell(
                                Text(
                                  '${standing.gamesLost}',
                                  style: TextStyle(
                                    color: AppTheme.getTextSecondary(context),
                                  ),
                                ),
                              ),
                              DataCell(
                                Text(
                                  standing.goalDifference >= 0
                                      ? '+${standing.goalDifference}'
                                      : '${standing.goalDifference}',
                                  style: TextStyle(
                                    color:
                                        standing.goalDifference >= 0
                                            ? AppTheme.winnerColor
                                            : AppTheme.loserColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 64,
            color: AppTheme.withOpacity(AppTheme.textSecondary, 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              color: AppTheme.withOpacity(AppTheme.textSecondary, 0.7),
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  void _editGroup() {
    showDialog(
      context: context,
      builder:
          (context) => GroupEditDialog(
            group: _group,
            onSave: (updatedGroup) {
              // Use centralized service for status calculation
              final finalGroup = StatusCalculationService.updateGroupWithStatus(
                updatedGroup,
              );

              // Update the group in the tournament state
              final updatedGroups =
                  _tournament.groups?.map((g) {
                    return g.groupLetter == finalGroup.groupLetter
                        ? finalGroup
                        : g;
                  }).toList();
              final updatedTournament = _tournament.copyWith(
                groups: updatedGroups,
              );

              setState(() {
                _group = finalGroup;
                _tournament = updatedTournament;
              });

              widget.onGroupUpdated(finalGroup, updatedTournament);
            },
          ),
    );
  }

  void _showStatusDropdown() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: AppTheme.getSurface(context),
          title: const Text(
            'Change Group Status',
            style: TextStyle(color: AppTheme.textPrimary),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children:
                RoundStatus.values.map((status) {
                  return ListTile(
                    title: Text(
                      _getStatusText(status),
                      style: TextStyle(color: AppTheme.getTextPrimary(context)),
                    ),
                    leading: Icon(
                      _getStatusIcon(status),
                      color: _getStatusColor(status),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _updateGroupStatus(status);
                    },
                  );
                }).toList(),
          ),
        );
      },
    );
  }

  String _getStatusText(RoundStatus status) {
    switch (status) {
      case RoundStatus.tbd:
        return 'Pending';
      case RoundStatus.scheduled:
        return 'Scheduled';
      case RoundStatus.playingNow:
        return 'Playing Now';
      case RoundStatus.finished:
        return 'Finished';
    }
  }

  IconData _getStatusIcon(RoundStatus status) {
    switch (status) {
      case RoundStatus.tbd:
        return Icons.help_outline;
      case RoundStatus.scheduled:
        return Icons.schedule;
      case RoundStatus.playingNow:
        return Icons.play_circle_outline;
      case RoundStatus.finished:
        return Icons.check_circle_outline;
    }
  }

  Color _getStatusColor(RoundStatus status) {
    return AppTheme.getRoundStatusColor(status);
  }

  void _updateGroupStatus(RoundStatus newStatus) {
    final updatedGroup = _group.copyWith(status: newStatus);

    // Update the group in the tournament state
    final updatedGroups =
        _tournament.groups?.map((g) {
          return g.groupLetter == updatedGroup.groupLetter ? updatedGroup : g;
        }).toList();
    final updatedTournament = _tournament.copyWith(groups: updatedGroups);

    setState(() {
      _group = updatedGroup;
      _tournament = updatedTournament;
    });

    widget.onGroupUpdated(updatedGroup, updatedTournament);
  }
}
