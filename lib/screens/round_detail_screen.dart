import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/team_tournament_models.dart';
import '../app_theme.dart';
import '../services/status_calculation_service.dart';
import '../widgets/round_edit_dialog.dart';
import '../widgets/match_edit_dialog.dart';
import '../widgets/match_results_dialog.dart';

/// Screen showing all matches in a specific round
class RoundDetailScreen extends StatefulWidget {
  final Round round;
  final int setsPerMatch;
  final GamesFormat gamesFormat;
  final Function(Round) onRoundUpdated;

  /// Can edit schedule (date, time, status) - true for editors in draft mode
  final bool canEditSchedule;

  /// Can edit results - true for editors when tournament is started
  final bool canEditResults;

  /// Is tournament in draft mode
  final bool isDraft;

  const RoundDetailScreen({
    Key? key,
    required this.round,
    required this.setsPerMatch,
    required this.gamesFormat,
    required this.onRoundUpdated,
    this.canEditSchedule = false,
    this.canEditResults = false,
    this.isDraft = false,
  }) : super(key: key);

  /// Effective schedule edit permission (viewers get false)
  bool get effectiveCanEditSchedule => canEditSchedule;

  /// Effective results edit permission (viewers get false)
  bool get effectiveCanEditResults => canEditResults;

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
    // Use hasSameData for efficient comparison to prevent unnecessary rebuilds
    if (!widget.round.hasSameData(oldWidget.round)) {
      setState(() {
        _round = widget.round;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.getBackground(context),
      appBar: AppBar(
        backgroundColor: AppTheme.getSurface(context),
        title: Text(
          _round.roundName,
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
                    ? Center(
                      child: Text(
                        'No matches in this round',
                        style: TextStyle(
                          color: AppTheme.getTextSecondary(context),
                        ),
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
      decoration: BoxDecoration(
        color: AppTheme.getSurface(context),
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
                style: TextStyle(
                  fontSize: 16,
                  color: AppTheme.getTextPrimary(context),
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
                style: TextStyle(
                  fontSize: 16,
                  color: AppTheme.getTextPrimary(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Status and Progress
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              widget.effectiveCanEditSchedule
                  ? _buildStatusBadgeButton()
                  : _buildStatusBadge(),
              Text(
                _round.progress,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.getTextPrimary(context),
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
    return AppTheme.buildRoundStatusBadge(_round.status);
  }

  /// Build status badge button (clickable with dropdown)
  Widget _buildStatusBadgeButton() {
    final color = AppTheme.getRoundStatusColor(_round.status);

    return InkWell(
      onTap: _showStatusDropdown,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: AppTheme.statusBadgeDecoration(color),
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

  /// Show status dropdown
  void _showStatusDropdown() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.getSurface(context),
            title: Text(
              'Change Round Status',
              style: TextStyle(color: AppTheme.getTextPrimary(context)),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children:
                  RoundStatus.values.map((status) {
                    final color = AppTheme.getRoundStatusColor(status);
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
    final isFinished = match.status.isDone;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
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
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status, Date, Time
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildMatchStatusBadge(match.status),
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
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.getTextPrimary(context),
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
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.getTextPrimary(context),
                          ),
                        ),
                      ],
                    ),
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
                        match.teamHome.player1DisplayName,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.getTextSecondary(context),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      Text(
                        match.teamHome.player2,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.getTextSecondary(context),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

                // VS
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'V.S',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.getTextSecondary(context),
                    ),
                  ),
                ),

                // Team 2
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        match.teamAway?.teamName ?? 'Waiting...',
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
                        match.teamAway?.player1DisplayName ?? '',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.getTextSecondary(context),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      Text(
                        match.teamAway?.player2 ?? '',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.getTextSecondary(context),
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
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.getTextPrimary(context),
                          ),
                        ),
                      );
                    }).toList(),
              ),
            ],

            const SizedBox(height: 16),
            const Divider(color: AppTheme.borderGray),

            // Action buttons - Edit uses schedule permission, Results uses results permission
            if (widget.effectiveCanEditSchedule ||
                widget.effectiveCanEditResults)
              Row(
                children: [
                  if (widget.effectiveCanEditSchedule)
                    Expanded(
                      child: TextButton(
                        onPressed: () => _editMatch(match),
                        child: Text(
                          'EDIT',
                          style: TextStyle(
                            color: AppTheme.primaryTeal,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  if (widget.effectiveCanEditSchedule &&
                      widget.effectiveCanEditResults)
                    Container(width: 1, height: 24, color: AppTheme.borderGray),
                  if (widget.effectiveCanEditResults)
                    Expanded(
                      child: TextButton(
                        onPressed: () => _addResults(match),
                        child: Text(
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
    return AppTheme.buildMatchStatusBadge(status);
  }

  /// Format date
  String _formatDate() {
    if (_round.scheduledDate == null) {
      return '—';
    }
    return DateFormat('d MMM').format(_round.scheduledDate!);
  }

  /// Format time
  String _formatTime() {
    return _round.scheduledTime ?? '—';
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
            isDraft: widget.isDraft,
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

    // Use centralized service for status calculation
    final updatedRound = _round.copyWith(matches: updatedMatches);
    final finalRound = StatusCalculationService.updateRoundWithStatus(
      updatedRound,
    );

    setState(() {
      _round = finalRound;
    });

    widget.onRoundUpdated(finalRound);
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
}
