import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/team_tournament_models.dart';
import '../app_theme.dart';
import '../widgets/round_card_widget.dart';
import '../widgets/group_edit_dialog.dart';
import '../services/standings_calculator.dart';
import 'round_detail_screen.dart';

/// Screen to display all rounds in a group
class GroupDetailScreen extends StatefulWidget {
  final Group group;
  final int setsPerMatch;
  final GamesFormat gamesFormat;
  final Function(Group) onGroupUpdated;
  final bool canEdit;

  const GroupDetailScreen({
    Key? key,
    required this.group,
    required this.setsPerMatch,
    required this.gamesFormat,
    required this.onGroupUpdated,
    required this.canEdit,
  }) : super(key: key);

  @override
  State<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<GroupDetailScreen> {
  late Group _group;

  @override
  void initState() {
    super.initState();
    _group = widget.group;
  }

  @override
  void didUpdateWidget(GroupDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.group != widget.group) {
      setState(() {
        _group = widget.group;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundDark,
        elevation: 0,
        title: Text(
          _group.groupName,
          style: const TextStyle(color: AppTheme.textPrimary),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (widget.canEdit)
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
                  const TabBar(
                    indicatorColor: AppTheme.primaryTeal,
                    labelColor: AppTheme.primaryTeal,
                    unselectedLabelColor: AppTheme.textSecondary,
                    tabs: [
                      Tab(icon: Icon(Icons.view_list), text: 'Rounds'),
                      Tab(icon: Icon(Icons.leaderboard), text: 'Standings'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [_buildRoundsTab(), _buildStandingsTab()],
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
        color: AppTheme.cardDark,
        border: Border(
          bottom: BorderSide(color: AppTheme.borderGray.withOpacity(0.3)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status badge (clickable for admins/editors)
          Row(
            children: [
              widget.canEdit
                  ? InkWell(
                    onTap: _showStatusDropdown,
                    child: _buildStatusBadge(_group.status),
                  )
                  : _buildStatusBadge(_group.status),
              const Spacer(),
              Text(
                '${_group.rounds.length} rounds • ${_group.teams.length} teams',
                style: const TextStyle(
                  color: AppTheme.textSecondary,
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
                const Icon(
                  Icons.calendar_today,
                  size: 16,
                  color: AppTheme.textSecondary,
                ),
                const SizedBox(width: 6),
                Text(
                  DateFormat('d MMMM yyyy').format(_group.scheduledDate!),
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ] else ...[
                const Icon(
                  Icons.calendar_today,
                  size: 16,
                  color: AppTheme.textSecondary,
                ),
                const SizedBox(width: 6),
                const Text(
                  'Date TBD',
                  style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
                ),
              ],
              const SizedBox(width: 16),
              if (_group.scheduledTime != null) ...[
                const Icon(
                  Icons.access_time,
                  size: 16,
                  color: AppTheme.textSecondary,
                ),
                const SizedBox(width: 6),
                Text(
                  _group.scheduledTime!,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ] else if (_group.scheduledDate != null) ...[
                const Icon(
                  Icons.access_time,
                  size: 16,
                  color: AppTheme.textSecondary,
                ),
                const SizedBox(width: 6),
                const Text(
                  'Time TBD',
                  style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(RoundStatus status) {
    Color color;
    String text;

    switch (status) {
      case RoundStatus.tbd:
        color = Colors.grey;
        text = 'TBD';
        break;
      case RoundStatus.scheduled:
        color = Colors.blue;
        text = 'Scheduled';
        break;
      case RoundStatus.playingNow:
        color = Colors.orange;
        text = 'Playing Now';
        break;
      case RoundStatus.finished:
        color = Colors.green;
        text = 'Finished';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Widget _buildRoundsTab() {
    if (_group.rounds.isEmpty) {
      return _buildEmptyState('No rounds in this group');
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _group.rounds.length,
      itemBuilder: (context, index) {
        final round = _group.rounds[index];
        return RoundCardWidget(
          round: round,
          onTap: () => _openRoundDetail(round),
        );
      },
    );
  }

  Widget _buildStandingsTab() {
    // Calculate standings for this group
    List<TeamMatch> allMatches = [];
    for (var round in _group.rounds) {
      allMatches.addAll(round.matches);
    }

    final standings = StandingsCalculator.calculateStandings(
      _group.teams,
      allMatches,
    );

    // Sort standings
    standings.sort((a, b) {
      if (a.points != b.points) return b.points.compareTo(a.points);
      if (a.goalDifference != b.goalDifference) {
        return b.goalDifference.compareTo(a.goalDifference);
      }
      return b.gamesWon.compareTo(a.gamesWon);
    });

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: AppTheme.cardDark,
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
                    headingRowColor: MaterialStateProperty.all(
                      AppTheme.primaryTeal.withOpacity(0.1),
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
                                  style: const TextStyle(color: Colors.green),
                                ),
                              ),
                              DataCell(
                                Text(
                                  '${standing.matchesDrawn}',
                                  style: const TextStyle(
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ),
                              DataCell(
                                Text(
                                  '${standing.matchesLost}',
                                  style: const TextStyle(color: Colors.red),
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
                                  style: const TextStyle(
                                    color: AppTheme.textSecondary,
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
                                  style: const TextStyle(
                                    color: AppTheme.textSecondary,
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
                                            ? Colors.green
                                            : Colors.red,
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
            color: AppTheme.textSecondary.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              color: AppTheme.textSecondary.withOpacity(0.7),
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
              // Auto-calculate status based on rounds
              final calculatedStatus = _calculateGroupStatus(updatedGroup);
              final finalGroup = updatedGroup.copyWith(
                status: calculatedStatus,
              );

              setState(() {
                _group = finalGroup;
              });
              widget.onGroupUpdated(finalGroup);
            },
          ),
    );
  }

  void _showStatusDropdown() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: AppTheme.backgroundDark,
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
                      style: const TextStyle(color: AppTheme.textPrimary),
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
        return 'TBD';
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
    switch (status) {
      case RoundStatus.tbd:
        return Colors.grey;
      case RoundStatus.scheduled:
        return Colors.blue;
      case RoundStatus.playingNow:
        return Colors.orange;
      case RoundStatus.finished:
        return Colors.green;
    }
  }

  void _updateGroupStatus(RoundStatus newStatus) {
    final updatedGroup = _group.copyWith(status: newStatus);
    setState(() {
      _group = updatedGroup;
    });
    widget.onGroupUpdated(updatedGroup);
  }

  RoundStatus _calculateGroupStatus(Group group) {
    if (group.rounds.isEmpty) return RoundStatus.tbd;

    // If any round is playing now, group is playing now
    if (group.rounds.any((r) => r.status == RoundStatus.playingNow)) {
      return RoundStatus.playingNow;
    }

    // If all rounds are finished, group is finished
    if (group.rounds.every((r) => r.status == RoundStatus.finished)) {
      return RoundStatus.finished;
    }

    // If any round is scheduled, group is scheduled
    if (group.rounds.any((r) => r.status == RoundStatus.scheduled)) {
      return RoundStatus.scheduled;
    }

    return RoundStatus.tbd;
  }

  void _openRoundDetail(Round round) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => RoundDetailScreen(
              round: round,
              setsPerMatch: widget.setsPerMatch,
              gamesFormat: widget.gamesFormat,
              onRoundUpdated: (updatedRound) {
                _updateRound(updatedRound);
              },
              canEdit: widget.canEdit,
            ),
      ),
    );
  }

  void _updateRound(Round updatedRound) {
    final updatedRounds =
        _group.rounds.map((r) {
          return r.roundNumber == updatedRound.roundNumber ? updatedRound : r;
        }).toList();

    // Auto-calculate group status
    final updatedGroup = _group.copyWith(rounds: updatedRounds);
    final calculatedStatus = _calculateGroupStatus(updatedGroup);
    final finalGroup = updatedGroup.copyWith(status: calculatedStatus);

    setState(() {
      _group = finalGroup;
    });

    widget.onGroupUpdated(finalGroup);
  }
}
