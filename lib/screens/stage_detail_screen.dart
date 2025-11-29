import 'package:flutter/material.dart';
import '../models/team_tournament_models.dart';
import '../app_theme.dart';
import '../widgets/match_edit_dialog.dart';
import '../widgets/match_results_dialog.dart';
import '../widgets/stage_edit_dialog.dart';

/// Screen to display all matches in a knockout stage
class StageDetailScreen extends StatefulWidget {
  final Stage stage;
  final int setsPerMatch;
  final GamesFormat gamesFormat;
  final Function(Stage) onStageUpdated;
  final bool canEdit;

  const StageDetailScreen({
    Key? key,
    required this.stage,
    required this.setsPerMatch,
    required this.gamesFormat,
    required this.onStageUpdated,
    this.canEdit = false,
  }) : super(key: key);

  @override
  State<StageDetailScreen> createState() => _StageDetailScreenState();
}

class _StageDetailScreenState extends State<StageDetailScreen> {
  late Stage _stage;

  @override
  void initState() {
    super.initState();
    _stage = widget.stage;
  }

  @override
  void didUpdateWidget(StageDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Update local state when widget receives new stage data from parent
    // Use hasSameData for efficient comparison to prevent unnecessary rebuilds
    if (!widget.stage.hasSameData(oldWidget.stage)) {
      setState(() {
        _stage = widget.stage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final completedMatches =
        _stage.matches.where((m) => m.status.isDone).length;
    final totalMatches = _stage.matches.length;

    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        backgroundColor: AppTheme.surfaceDark,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _stage.stageName,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            Text(
              '$completedMatches/$totalMatches completed',
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (widget.canEdit)
            IconButton(
              icon: const Icon(Icons.edit, color: AppTheme.primaryTeal),
              onPressed: _editStage,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.spacingMedium),
        children: [
          // Stage header with status
          _buildStageHeader(),

          const SizedBox(height: AppTheme.spacingLarge),

          // Matches list
          ..._stage.matches.asMap().entries.map((entry) {
            final index = entry.key;
            final match = entry.value;
            return _buildMatchCard(match, index);
          }).toList(),
        ],
      ),
    );
  }

  /// Build stage header with status and progress
  Widget _buildStageHeader() {
    final completedMatches =
        _stage.matches.where((m) => m.status.isDone).length;
    final totalMatches = _stage.matches.length;
    final progress = totalMatches > 0 ? completedMatches / totalMatches : 0;

    return Card(
      color: AppTheme.cardDark,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMedium),
        child: Column(
          children: [
            // Stage icon and name
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(_getStageIcon(), color: AppTheme.primaryTeal, size: 32),
                const SizedBox(width: 12),
                Text(
                  _stage.stageName,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppTheme.spacingMedium),

            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress.toDouble(),
                backgroundColor: AppTheme.borderGray,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppTheme.primaryTeal,
                ),
                minHeight: 8,
              ),
            ),

            const SizedBox(height: 8),

            // Progress text
            Text(
              '$completedMatches of $totalMatches matches completed',
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Get stage icon based on stage name
  IconData _getStageIcon() {
    final stageName = _stage.stageName.toLowerCase();
    if (stageName.contains('final') && !stageName.contains('semi')) {
      return Icons.emoji_events;
    } else if (stageName.contains('semi')) {
      return Icons.stars;
    } else if (stageName.contains('quarter')) {
      return Icons.filter_4;
    } else if (stageName.contains('16')) {
      return Icons.filter_8;
    } else if (stageName.contains('32')) {
      return Icons.filter_9_plus;
    }
    return Icons.account_tree;
  }

  /// Build match card
  Widget _buildMatchCard(TeamMatch match, int index) {
    // Determine match label
    String matchLabel;
    if (match.isThirdPlaceMatch) {
      matchLabel = '3rd Place Match';
    } else if (_stage.stageName.toLowerCase().contains('final') &&
        !match.isThirdPlaceMatch) {
      matchLabel = '1st Place Match';
    } else {
      matchLabel = 'Match ${index + 1}';
    }

    // Special handling for BYE matches
    if (match.isBye) {
      return Card(
        margin: const EdgeInsets.only(bottom: 16),
        color: AppTheme.cardDark,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Match header with BYE status
              Row(
                children: [
                  // Match label
                  Expanded(
                    child: Text(
                      match.matchLabel ?? 'Match ${match.matchId}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),

                  // BYE status badge (lighter green)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.withOpacity(AppTheme.statusFinished, 0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppTheme.statusFinished,
                        width: 1.5,
                      ),
                    ),
                    child: const Text(
                      'BYE',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.statusFinished,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Centered team info
              Center(
                child: Column(
                  children: [
                    Text(
                      match.teamHome.teamName,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      match.teamHome.player1,
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppTheme.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      match.teamHome.player2,
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppTheme.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Regular match display
    final isFinished = match.status.isDone;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: AppTheme.cardDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: InkWell(
        onTap: () => _showMatchDetails(match),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Match header
              Row(
                children: [
                  // Match label
                  Expanded(
                    child: Text(
                      matchLabel,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),

                  // Status badge
                  _buildMatchStatusBadge(match.status),
                ],
              ),

              // Date and time
              if (match.scheduledDate != null || match.scheduledTime != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 8),
                  child: Row(
                    children: [
                      if (match.scheduledDate != null) ...[
                        const Icon(
                          Icons.calendar_today,
                          size: 12,
                          color: AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatDate(match.scheduledDate!),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                      if (match.scheduledDate != null &&
                          match.scheduledTime != null)
                        const SizedBox(width: 12),
                      if (match.scheduledTime != null) ...[
                        const Icon(
                          Icons.access_time,
                          size: 12,
                          color: AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          match.scheduledTime!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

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

                  // VS or Score
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        if (isFinished && match.result != null)
                          Text(
                            '${match.result!.setsWonHome} - ${match.result!.setsWonAway}',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryTeal,
                            ),
                          )
                        else
                          const Text(
                            'V.S',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                      ],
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

              // Set scores
              if (isFinished &&
                  match.result != null &&
                  match.result!.sets.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children:
                        match.result!.sets.map((set) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceDark,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '${set.gamesHome}-${set.gamesAway}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                  ),
                ),

              // Dependency info (which matches feed into this)
              if (match.dependsOn != null && match.dependsOn!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.arrow_upward,
                        size: 12,
                        color: AppTheme.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Winners from matches ${match.dependsOn!.join(", ")}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build match status badge
  Widget _buildMatchStatusBadge(MatchStatus status) {
    return AppTheme.buildMatchStatusBadge(status);
  }

  /// Format date
  String _formatDate(DateTime date) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]}';
  }

  /// Edit stage details (status, date, time)
  void _editStage() async {
    final result = await showDialog<Stage>(
      context: context,
      builder:
          (context) => StageEditDialog(
            stage: _stage,
            setsPerMatch: widget.setsPerMatch,
            gamesFormat: widget.gamesFormat,
          ),
    );

    if (result != null) {
      setState(() {
        _stage = result;
      });
      widget.onStageUpdated(result);
    }
  }

  /// Edit match schedule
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
              _updateMatch(updatedMatch);
            },
          ),
    );
  }

  /// Show match details - viewers can see, editors can edit
  void _showMatchDetails(TeamMatch match) {
    if (widget.canEdit) {
      // Editors can edit the match
      _editMatch(match);
    } else {
      // Viewers can only see match details in a read-only dialog
      _showMatchDetailsDialog(match);
    }
  }

  /// Show read-only match details dialog for viewers
  void _showMatchDetailsDialog(TeamMatch match) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.cardDark,
            title: Row(
              children: [
                const Icon(Icons.sports_tennis, color: AppTheme.primaryTeal),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Match ${match.matchId}',
                    style: const TextStyle(color: AppTheme.textPrimary),
                  ),
                ),
                AppTheme.buildMatchStatusBadge(match.status),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Teams
                  _buildTeamInfoRow(match.teamHome, 'Home'),
                  const SizedBox(height: 12),
                  const Center(
                    child: Text(
                      'VS',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildTeamInfoRow(match.teamAway, 'Away'),

                  // Results if available
                  if (match.result != null &&
                      match.result!.sets.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const Divider(color: AppTheme.borderGray),
                    const SizedBox(height: 12),
                    const Text(
                      'Match Result',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Text(
                        '${match.result!.setsWonHome} - ${match.result!.setsWonAway}',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryTeal,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Set scores
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      children:
                          match.result!.sets.map((set) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceDark,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${set.gamesHome}-${set.gamesAway}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            );
                          }).toList(),
                    ),
                  ],

                  // Schedule info
                  if (match.scheduledDate != null ||
                      match.scheduledTime != null) ...[
                    const SizedBox(height: 20),
                    const Divider(color: AppTheme.borderGray),
                    const SizedBox(height: 12),
                    if (match.scheduledDate != null)
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_today,
                            size: 16,
                            color: AppTheme.textSecondary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _formatDate(match.scheduledDate!),
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    if (match.scheduledTime != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.access_time,
                              size: 16,
                              color: AppTheme.textSecondary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              match.scheduledTime!,
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'Close',
                  style: TextStyle(color: AppTheme.primaryTeal),
                ),
              ),
            ],
          ),
    );
  }

  /// Build team info row for details dialog
  Widget _buildTeamInfoRow(Team? team, String label) {
    if (team == null) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.surfaceDark,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Center(
          child: Text('TBD', style: TextStyle(color: AppTheme.textSecondary)),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            team.teamName,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: AppTheme.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            '${team.player1} & ${team.player2}',
            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// Update match in stage
  void _updateMatch(TeamMatch updatedMatch) {
    final updatedMatches =
        _stage.matches.map((m) {
          return m.matchId == updatedMatch.matchId ? updatedMatch : m;
        }).toList();

    // Auto-calculate stage status based on matches
    final updatedStage = _stage.copyWith(matches: updatedMatches);
    final calculatedStatus = _calculateStageStatus(updatedStage);
    final finalStage = updatedStage.copyWith(status: calculatedStatus);

    setState(() {
      _stage = finalStage;
    });

    widget.onStageUpdated(finalStage);
  }

  /// Calculate stage status based on match statuses
  /// Logic: If matches are mixed (scheduled, playing, finished), stage is Playing Now
  RoundStatus _calculateStageStatus(Stage stage) {
    if (stage.matches.isEmpty) return RoundStatus.tbd;

    // Count matches by status
    int scheduledCount = 0;
    int playingCount = 0;
    int finishedCount = 0;

    for (var match in stage.matches) {
      if (match.status.isPlaying) {
        playingCount++;
      } else if (match.status.isDone || match.status == MatchStatus.cancelled) {
        finishedCount++;
      } else if (match.status == MatchStatus.scheduled) {
        scheduledCount++;
      }
    }

    // If any match is playing now, stage is Playing Now
    if (playingCount > 0) return RoundStatus.playingNow;

    // If all matches are finished, stage is Finished
    if (finishedCount == stage.matches.length) return RoundStatus.finished;

    // If matches are mixed (some scheduled, some finished), stage is Playing Now
    if (scheduledCount > 0 && finishedCount > 0) return RoundStatus.playingNow;

    // If all matches are scheduled, stage is Scheduled
    if (scheduledCount == stage.matches.length) return RoundStatus.scheduled;

    // If any match is scheduled (rest are TBD), stage is Scheduled
    if (scheduledCount > 0) return RoundStatus.scheduled;

    return RoundStatus.tbd;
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
