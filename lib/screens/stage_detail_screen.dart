import 'package:flutter/material.dart';
import '../models/team_tournament_models.dart';
import '../app_theme.dart';
import '../widgets/match_edit_dialog.dart';
import '../widgets/match_results_dialog.dart';
import '../widgets/stage_edit_dialog.dart';
import '../services/status_calculation_service.dart';

/// Screen to display all matches in a knockout stage
class StageDetailScreen extends StatefulWidget {
  final Stage stage;
  final int setsPerMatch;
  final GamesFormat gamesFormat;
  final Function(Stage) onStageUpdated;

  /// Can edit schedule (date, time, status) - true for editors
  final bool canEditSchedule;

  /// Can edit results - true for editors when tournament started
  final bool canEditResults;

  /// Is tournament in draft mode
  final bool isDraft;

  const StageDetailScreen({
    Key? key,
    required this.stage,
    required this.setsPerMatch,
    required this.gamesFormat,
    required this.onStageUpdated,
    this.canEditSchedule = false,
    this.canEditResults = false,
    this.isDraft = false,
  }) : super(key: key);

  /// Effective schedule edit permission (viewers get false)
  bool get effectiveCanEditSchedule => canEditSchedule;

  /// Effective results edit permission (viewers get false)
  bool get effectiveCanEditResults => canEditResults;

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
      backgroundColor: AppTheme.getBackground(context),
      appBar: AppBar(
        backgroundColor: AppTheme.getSurface(context),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _stage.stageName,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.getTextPrimary(context),
              ),
            ),
            Text(
              '$completedMatches/$totalMatches completed',
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.getTextSecondary(context),
              ),
            ),
          ],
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
      color: AppTheme.getCard(context),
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
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.getTextPrimary(context),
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
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.getTextSecondary(context),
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
    // Short match label (Match 1, Match 2, etc.)
    String matchLabel;
    if (match.isThirdPlaceMatch) {
      matchLabel = '3rd Place';
    } else if (_stage.stageName == 'Final') {
      matchLabel = 'Final';
    } else {
      matchLabel = 'Match ${index + 1}';
    }

    // Get pairing info from matchLabel if available (A1 vs B2 format)
    String? pairingInfo;
    if (match.matchLabel != null && match.matchLabel!.contains(' vs ')) {
      pairingInfo = match.matchLabel;
    }

    // Check if teams are placeholders
    final isHomePlaceholder = match.teamHome.teamId < 0;
    final isAwayPlaceholder =
        match.teamAway == null || match.teamAway!.teamId < 0;
    final bothPlaceholders = isHomePlaceholder && isAwayPlaceholder;

    // Special handling for BYE matches
    if (match.isBye) {
      return _buildByeCard(match, matchLabel);
    }

    // Regular match display
    final isFinished = match.status.isDone;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: AppTheme.getCard(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => _showMatchDetails(match),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Match header: Label + Pairing + Status
              Row(
                children: [
                  // Match number
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryTeal.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      matchLabel,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryTeal,
                      ),
                    ),
                  ),

                  // Pairing info (A1 vs B2)
                  if (pairingInfo != null) ...[
                    const SizedBox(width: 8),
                    Text(
                      pairingInfo,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.getTextSecondary(context),
                      ),
                    ),
                  ],

                  const Spacer(),

                  // Status badge
                  _buildMatchStatusBadge(match.status),
                ],
              ),

              // Date and time (compact)
              if (match.scheduledDate != null || match.scheduledTime != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Icon(
                        Icons.schedule,
                        size: 14,
                        color: AppTheme.textSecondary.withOpacity(0.7),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        [
                          if (match.scheduledDate != null)
                            _formatDate(match.scheduledDate!),
                          if (match.scheduledTime != null) match.scheduledTime!,
                        ].join(' • '),
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 16),

              // Teams display
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.withOpacity(AppTheme.borderGray, 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    // Team 1
                    Expanded(
                      child: _buildTeamColumn(
                        match.teamHome,
                        isPlaceholder: isHomePlaceholder,
                        isWinner: isFinished && match.result?.winner == 'home',
                        isLoser: isFinished && match.result?.winner == 'away',
                        dependsOnMatch: _getDependsOnMatchNumber(match, 0),
                      ),
                    ),

                    // VS or Score
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child:
                          isFinished && match.result != null
                              ? Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryTeal.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${match.result!.setsWonHome} - ${match.result!.setsWonAway}',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.primaryTeal,
                                  ),
                                ),
                              )
                              : Text(
                                'vs',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: AppTheme.getTextSecondary(context),
                                ),
                              ),
                    ),

                    // Team 2
                    Expanded(
                      child: _buildTeamColumn(
                        match.teamAway,
                        isPlaceholder: isAwayPlaceholder,
                        isWinner: isFinished && match.result?.winner == 'away',
                        isLoser: isFinished && match.result?.winner == 'home',
                        dependsOnMatch: _getDependsOnMatchNumber(match, 1),
                        alignRight: true,
                      ),
                    ),
                  ],
                ),
              ),

              // Dependency info for placeholder matches
              if (bothPlaceholders &&
                  match.dependsOn != null &&
                  match.dependsOn!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Icon(
                        Icons.arrow_upward,
                        size: 14,
                        color: AppTheme.textSecondary.withOpacity(0.6),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Winners from matches ${match.dependsOn!.join(", ")}',
                        style: TextStyle(
                          fontSize: 11,
                          fontStyle: FontStyle.italic,
                          color: AppTheme.textSecondary.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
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
                                color: AppTheme.getSurface(context),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '${set.gamesHome}-${set.gamesAway}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.getTextPrimary(context),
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
                      Icon(
                        Icons.arrow_upward,
                        size: 12,
                        color: AppTheme.getTextSecondary(context),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Winners from matches ${match.dependsOn!.join(", ")}',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.getTextSecondary(context),
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),

              // Action buttons - Edit uses schedule permission, Results uses results permission
              if ((widget.effectiveCanEditSchedule ||
                      widget.effectiveCanEditResults) &&
                  !isHomePlaceholder &&
                  !isAwayPlaceholder) ...[
                const SizedBox(height: 12),
                const Divider(color: AppTheme.borderGray),
                Row(
                  children: [
                    if (widget.effectiveCanEditSchedule)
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
                    if (widget.effectiveCanEditSchedule &&
                        widget.effectiveCanEditResults)
                      Container(
                        width: 1,
                        height: 24,
                        color: AppTheme.borderGray,
                      ),
                    if (widget.effectiveCanEditResults)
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
            isDraft: widget.isDraft,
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
    if (widget.effectiveCanEditSchedule) {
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
            backgroundColor: AppTheme.getCard(context),
            title: Row(
              children: [
                const Icon(Icons.sports_tennis, color: AppTheme.primaryTeal),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Match ${match.matchId}',
                    style: TextStyle(color: AppTheme.textPrimary),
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
                    Text(
                      'Match Result',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.getTextSecondary(context),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Text(
                        '${match.result!.setsWonHome} - ${match.result!.setsWonAway}',
                        style: TextStyle(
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
                                color: AppTheme.getSurface(context),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${set.gamesHome}-${set.gamesAway}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.getTextPrimary(context),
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
                          Icon(
                            Icons.calendar_today,
                            size: 16,
                            color: AppTheme.getTextSecondary(context),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _formatDate(match.scheduledDate!),
                            style: TextStyle(
                              color: AppTheme.getTextSecondary(context),
                            ),
                          ),
                        ],
                      ),
                    if (match.scheduledTime != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          children: [
                            Icon(
                              Icons.access_time,
                              size: 16,
                              color: AppTheme.getTextSecondary(context),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              match.scheduledTime!,
                              style: TextStyle(
                                color: AppTheme.getTextSecondary(context),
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
          color: AppTheme.getSurface(context),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Center(
          child: Text(
            'Waiting...',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.getSurface(context),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            team.teamName,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: AppTheme.getTextPrimary(context),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            '${team.player1DisplayName} & ${team.player2DisplayName}',
            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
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

    // Use centralized service for status calculation
    final updatedStage = _stage.copyWith(matches: updatedMatches);
    final finalStage = StatusCalculationService.updateStageWithStatus(
      updatedStage,
    );

    setState(() {
      _stage = finalStage;
    });

    widget.onStageUpdated(finalStage);
  }

  /// Build a column for team display
  Widget _buildTeamColumn(
    Team? team, {
    required bool isPlaceholder,
    required bool isWinner,
    required bool isLoser,
    int? dependsOnMatch,
    bool alignRight = false,
  }) {
    if (team == null || isPlaceholder) {
      // Placeholder team
      return Column(
        crossAxisAlignment:
            alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Text(
            dependsOnMatch != null ? 'Winner M$dependsOnMatch' : 'Waiting',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppTheme.getTextSecondary(context),
            ),
            textAlign: alignRight ? TextAlign.right : TextAlign.left,
          ),
        ],
      );
    }

    // Real team
    Color teamColor = AppTheme.textPrimary;
    if (isWinner) teamColor = AppTheme.winnerColor;
    if (isLoser) teamColor = AppTheme.loserColor;

    return Column(
      crossAxisAlignment:
          alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          team.teamName,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: teamColor,
          ),
          textAlign: alignRight ? TextAlign.right : TextAlign.left,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          team.player1DisplayName,
          style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
          textAlign: alignRight ? TextAlign.right : TextAlign.left,
        ),
        Text(
          team.player2,
          style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
          textAlign: alignRight ? TextAlign.right : TextAlign.left,
        ),
      ],
    );
  }

  /// Build BYE card
  Widget _buildByeCard(TeamMatch match, String matchLabel) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: AppTheme.getCard(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.successGreen.withOpacity(0.3)),
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Match label
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.successGreen.withOpacity(0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                matchLabel,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.successGreen,
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Team name
            Expanded(
              child: Text(
                match.teamHome.teamName,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.getTextPrimary(context),
                ),
              ),
            ),
            // Advances badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.successGreen,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'Advances',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Get match number from dependsOn array
  int? _getDependsOnMatchNumber(TeamMatch match, int index) {
    if (match.dependsOn == null || match.dependsOn!.length <= index) {
      return null;
    }
    return match.dependsOn![index];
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
