import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/team_tournament_models.dart';
import '../app_theme.dart';
import '../widgets/round_edit_dialog.dart';
import '../widgets/match_edit_dialog.dart';
import '../widgets/match_results_dialog.dart';

/// Screen showing all matches in a specific round
class RoundDetailScreen extends StatefulWidget {
  final Round round;
  final int setsPerMatch;
  final GamesFormat gamesFormat;
  final Function(Round) onRoundUpdated;
  final bool canEdit;

  const RoundDetailScreen({
    Key? key,
    required this.round,
    required this.setsPerMatch,
    required this.gamesFormat,
    required this.onRoundUpdated,
    this.canEdit = true,
  }) : super(key: key);

  @override
  State<RoundDetailScreen> createState() => _RoundDetailScreenState();
}

class _RoundDetailScreenState extends State<RoundDetailScreen> {
  late Round _round;

  @override
  void initState() {
    super.initState();
    _round = widget.round;
  }

  @override
  void didUpdateWidget(RoundDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Update local state when widget receives new round data from parent
    if (widget.round != oldWidget.round) {
      setState(() {
        _round = widget.round;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        backgroundColor: AppTheme.surfaceDark,
        title: Text(
          _round.roundName,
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
              onPressed: _editRound,
            ),
        ],
      ),
      body: Column(
        children: [
          // Round header
          _buildRoundHeader(),

          // Matches list
          Expanded(
            child:
                _round.matches.isEmpty
                    ? const Center(
                      child: Text(
                        'No matches in this round',
                        style: TextStyle(color: AppTheme.textSecondary),
                      ),
                    )
                    : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _round.matches.length,
                      itemBuilder: (context, index) {
                        return _buildMatchCard(_round.matches[index], index);
                      },
                    ),
          ),
        ],
      ),
    );
  }

  /// Build round header with date, time, status, progress
  Widget _buildRoundHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: AppTheme.surfaceDark,
        border: Border(
          bottom: BorderSide(color: AppTheme.borderGray, width: 1),
        ),
      ),
      child: Column(
        children: [
          // Date and Time
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.calendar_today,
                color: AppTheme.primaryTeal,
                size: 16,
              ),
              const SizedBox(width: 8),
              Text(
                _formatDate(),
                style: const TextStyle(
                  fontSize: 16,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(width: 16),
              const Icon(
                Icons.access_time,
                color: AppTheme.primaryTeal,
                size: 16,
              ),
              const SizedBox(width: 8),
              Text(
                _formatTime(),
                style: const TextStyle(
                  fontSize: 16,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Status and Progress
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              widget.canEdit ? _buildStatusBadgeButton() : _buildStatusBadge(),
              Text(
                _round.progress,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Build status badge (non-clickable)
  Widget _buildStatusBadge() {
    Color color = _getStatusColor(_round.status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Text(
        _round.status.displayName,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  /// Build status badge button (clickable with dropdown)
  Widget _buildStatusBadgeButton() {
    Color color = _getStatusColor(_round.status);

    return InkWell(
      onTap: _showStatusDropdown,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.2),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color, width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _round.status.displayName,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.arrow_drop_down, color: color, size: 20),
          ],
        ),
      ),
    );
  }

  /// Get color for round status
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

  /// Show status dropdown
  void _showStatusDropdown() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.surfaceDark,
            title: const Text(
              'Change Round Status',
              style: TextStyle(color: AppTheme.textPrimary),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children:
                  RoundStatus.values.map((status) {
                    final color = _getStatusColor(status);
                    final isSelected = status == _round.status;

                    return ListTile(
                      leading: Icon(
                        isSelected ? Icons.check_circle : Icons.circle_outlined,
                        color: color,
                      ),
                      title: Text(
                        status.displayName,
                        style: TextStyle(
                          color: isSelected ? color : AppTheme.textPrimary,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        _changeRoundStatus(status);
                      },
                    );
                  }).toList(),
            ),
          ),
    );
  }

  /// Change round status
  void _changeRoundStatus(RoundStatus newStatus) {
    final updatedRound = _round.copyWith(status: newStatus);
    setState(() {
      _round = updatedRound;
    });
    widget.onRoundUpdated(updatedRound);
  }

  /// Build match card
  Widget _buildMatchCard(TeamMatch match, int index) {
    final isFinished =
        match.status == MatchStatus.finished ||
        match.status == MatchStatus.completed;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color:
          isFinished
              ? AppTheme.successGreen.withOpacity(0.1)
              : AppTheme.cardDark,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: isFinished ? AppTheme.successGreen : AppTheme.borderGray,
          width: isFinished ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status, Date, Time
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildMatchStatusBadge(match.status),
                Row(
                  children: [
                    Text(
                      match.scheduledDate != null
                          ? DateFormat('d MMM').format(match.scheduledDate!)
                          : 'TBD',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      match.scheduledTime ?? 'TBD',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Teams (with color coding for winners/losers)
            Row(
              children: [
                // Team 1
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        match.teamHome.teamName,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: _getTeamColor(match, true),
                        ),
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        match.teamHome.player1,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      Text(
                        match.teamHome.player2,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

                // VS
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'V.S',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),

                // Team 2
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        match.teamAway?.teamName ?? 'TBD',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: _getTeamColor(match, false),
                        ),
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        match.teamAway?.player1 ?? '',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      Text(
                        match.teamAway?.player2 ?? '',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Show scores if match is completed
            if (match.result != null) ...[
              const SizedBox(height: 16),
              const Divider(color: AppTheme.borderGray),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children:
                    match.result!.sets.map((set) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          '${set.gamesHome}-${set.gamesAway}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      );
                    }).toList(),
              ),
            ],

            const SizedBox(height: 16),
            const Divider(color: AppTheme.borderGray),

            // Action buttons
            if (widget.canEdit)
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => _editMatch(match),
                      child: const Text(
                        'EDIT',
                        style: TextStyle(
                          color: AppTheme.primaryTeal,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  Container(width: 1, height: 24, color: AppTheme.borderGray),
                  Expanded(
                    child: TextButton(
                      onPressed: () => _addResults(match),
                      child: const Text(
                        'Add Results',
                        style: TextStyle(
                          color: AppTheme.primaryTeal,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  /// Build match status badge
  Widget _buildMatchStatusBadge(MatchStatus status) {
    Color color;
    switch (status) {
      case MatchStatus.tbd:
        color = Colors.grey;
        break;
      case MatchStatus.scheduled:
        color = Colors.blue;
        break;
      case MatchStatus.playingNow:
        color = Colors.orange;
        break;
      case MatchStatus.finished:
        color = Colors.green;
        break;
      case MatchStatus.cancelled:
        color = Colors.red;
        break;
      default:
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color),
      ),
      child: Text(
        status.displayName,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  /// Format date
  String _formatDate() {
    if (_round.scheduledDate == null) {
      return 'TBD';
    }
    return DateFormat('d MMM').format(_round.scheduledDate!);
  }

  /// Format time
  String _formatTime() {
    return _round.scheduledTime ?? 'TBD';
  }

  /// Edit round
  void _editRound() {
    showDialog(
      context: context,
      builder:
          (context) => RoundEditDialog(
            round: _round,
            onSave: (updatedRound) {
              setState(() {
                _round = updatedRound;
              });
              widget.onRoundUpdated(updatedRound);
            },
          ),
    );
  }

  /// Edit match
  void _editMatch(TeamMatch match) {
    showDialog(
      context: context,
      builder:
          (context) => MatchEditDialog(
            match: match,
            onSave: (updatedMatch) {
              _updateMatch(updatedMatch);
            },
          ),
    );
  }

  /// Add results
  void _addResults(TeamMatch match) {
    showDialog(
      context: context,
      builder:
          (context) => MatchResultsDialog(
            match: match,
            setsPerMatch: widget.setsPerMatch,
            gamesFormat: widget.gamesFormat,
            onSave: (updatedMatch) {
              _updateMatch(updatedMatch);
            },
          ),
    );
  }

  /// Update match in round
  void _updateMatch(TeamMatch updatedMatch) {
    final updatedMatches =
        _round.matches.map((m) {
          return m.matchId == updatedMatch.matchId ? updatedMatch : m;
        }).toList();

    // Auto-update round status based on match statuses
    RoundStatus roundStatus = _round.status;

    // Check if any match is playing now
    final anyPlayingNow = updatedMatches.any(
      (m) =>
          m.status == MatchStatus.playingNow ||
          m.status == MatchStatus.inProgress,
    );

    // Check if all matches are finished
    final allFinished = updatedMatches.every(
      (m) =>
          m.status == MatchStatus.finished ||
          m.status == MatchStatus.completed ||
          m.status == MatchStatus.cancelled,
    );

    if (anyPlayingNow) {
      roundStatus = RoundStatus.playingNow;
    } else if (allFinished && updatedMatches.isNotEmpty) {
      roundStatus = RoundStatus.finished;
    }

    final updatedRound = _round.copyWith(
      matches: updatedMatches,
      status: roundStatus,
    );

    setState(() {
      _round = updatedRound;
    });

    widget.onRoundUpdated(updatedRound);
  }

  /// Get team color based on match result (green for winner, red for loser)
  Color _getTeamColor(TeamMatch match, bool isHomeTeam) {
    final isFinished =
        match.status == MatchStatus.finished ||
        match.status == MatchStatus.completed;

    if (match.result == null || !isFinished) {
      return AppTheme.textPrimary;
    }

    final winner = match.result!.winner;
    if (winner == 'draw') {
      return AppTheme.textPrimary;
    }

    final isWinner =
        (isHomeTeam && winner == 'home') || (!isHomeTeam && winner == 'away');
    return isWinner ? Colors.green : Colors.red;
  }
}
