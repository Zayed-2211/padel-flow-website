import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/team_tournament_models.dart';
import '../app_theme.dart';
import '../services/team_tournament_storage.dart';
import '../services/group_knockout_updater_v2.dart';
import '../services/winner_advancement_service.dart';
import '../services/tie_breaker_service.dart';
import '../services/tournament_completion_service.dart';
import '../services/status_calculation_service.dart';

import '../widgets/match_card_widget.dart';
import '../widgets/tournament_completion_dialog.dart';
import '../services/report_service.dart';
import '../widgets/round_card_widget.dart';
import '../widgets/stage_card_widget.dart';
import '../widgets/group_card_widget.dart';
import 'team_match_detail_screen.dart';
import 'round_detail_screen.dart';
import 'stage_detail_screen.dart';
import 'group_detail_screen.dart';
import 'team_detail_screen.dart';
import 'tournament_settings_screen.dart';
import '../widgets/team/matches_tab.dart';
import '../widgets/team/standings_tab.dart';
import '../widgets/team/teams_tab.dart';
import '../widgets/team/rounds_tab.dart';
import '../widgets/empty_state.dart';
import '../widgets/dialogs/team_swap_dialog.dart';
import '../widgets/dialogs/disqualify_team_dialog.dart';
import '../services/tournament_edit_service.dart';
import '../widgets/tournament/draft_mode_bottom_bar.dart';
import '../widgets/preview/reorderable_team_list.dart';
import '../services/round_robin_generator.dart';
import '../services/knockout_generator.dart';
import '../services/group_knockout_generator.dart';
import '../services/group_distribution_service.dart';
import '../widgets/tournament/tournament_settings_tab.dart';
import '../widgets/dialogs/add_team_dialog.dart';

/// Main screen for viewing and managing a team tournament
/// Shows tabs for Matches, Standings, Bracket (if applicable), and Teams
class TeamTournamentScreen extends StatefulWidget {
  final TeamTournamentState tournament;
  final bool isOffline;
  final String? userRole; // 'Admin', 'Editor', 'Viewer'
  final Function(TeamTournamentState)? onTournamentUpdate;

  const TeamTournamentScreen({
    Key? key,
    required this.tournament,
    this.isOffline = true,
    this.userRole,
    this.onTournamentUpdate,
  }) : super(key: key);

  @override
  State<TeamTournamentScreen> createState() => _TeamTournamentScreenState();
}

class _TeamTournamentScreenState extends State<TeamTournamentScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late TeamTournamentState _tournament;
  final TeamTournamentStorage _storage = TeamTournamentStorage();

  /// Check if user can edit (has role AND tournament is not completed)
  bool get _canEdit =>
      (widget.userRole == 'Admin' || widget.userRole == 'Editor') &&
      !_tournament.tournamentStatus.isCompleted;

  /// Check if tournament is in DRAFT mode
  bool get _isDraft => _tournament.tournamentStatus.isDraft;

  /// Track if starting tournament is in progress
  bool _isStarting = false;

  /// Track if regenerating matches after team reorder
  bool _isRegenerating = false;

  @override
  void initState() {
    super.initState();
    _tournament = widget.tournament;

    // Determine number of tabs based on tournament type
    int tabCount = _getTabCount();
    _tabController = TabController(length: tabCount, vsync: this);
  }

  @override
  void didUpdateWidget(TeamTournamentScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Update local state when widget receives new tournament data from StreamBuilder
    // Use dataHash comparison to avoid unnecessary rebuilds when data hasn't actually changed
    if (!widget.tournament.hasSameData(oldWidget.tournament)) {
      setState(() {
        _tournament = widget.tournament;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    // Save to history if tournament is completed
    if (_isTournamentCompleted() && widget.isOffline) {
      _storage.saveToHistory(_tournament);
    }
    super.dispose();
  }

  /// Check if tournament is completed
  bool _isTournamentCompleted() {
    if (_tournament.tournamentType == TeamTournamentType.roundRobin) {
      // All matches in all rounds must be completed
      return _tournament.rounds?.every(
            (round) => round.matches.every(
              (match) => match.status == MatchStatus.completed,
            ),
          ) ??
          false;
    } else if (_tournament.tournamentType == TeamTournamentType.knockout) {
      // Final match must be completed
      final finalStage = _tournament.stages?.lastOrNull;
      return finalStage?.matches.every(
            (match) => match.status == MatchStatus.completed,
          ) ??
          false;
    } else {
      // Group+Knockout: all knockout matches must be completed
      final knockoutStages = _tournament.stages;
      return knockoutStages?.every(
            (stage) => stage.matches.every(
              (match) => match.status == MatchStatus.completed,
            ),
          ) ??
          false;
    }
  }

  int _getTabCount() {
    // All tournament types: Rounds/Matches, Standings, Teams, Settings
    return 4;
  }

  List<Widget> _getTabs() {
    return [
      // All tournament types use "Rounds" tab
      const Tab(icon: Icon(Icons.view_list), text: 'Rounds'),
      // Standings tab for all tournament types
      const Tab(icon: Icon(Icons.leaderboard), text: 'Standings'),
      // Teams tab for all tournament types
      const Tab(icon: Icon(Icons.groups), text: 'Teams'),
      // Settings tab
      const Tab(icon: Icon(Icons.settings), text: 'Settings'),
    ];
  }

  List<Widget> _getTabViews() {
    List<Widget> views = [];

    // Rounds tab for all tournament types
    if (_tournament.tournamentType == TeamTournamentType.roundRobin) {
      views.add(_buildRoundsTab());
    } else {
      views.add(_buildMatchesTab()); // Shows stages for knockout
    }

    // Standings tab for all tournament types
    views.add(_buildStandingsTab());

    // Teams tab for all tournament types
    views.add(_buildTeamsTab());

    // Settings tab for all tournament types
    views.add(_buildSettingsTab());

    return views;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.getBackground(context),
      appBar: AppBar(
        backgroundColor: AppTheme.getBackground(context),
        elevation: 0,
        title: Text(
          _tournament.tournamentName,
          style: AppTheme.titleText.copyWith(color: Colors.white, fontSize: 20),
        ),
        actions: [
          // Trophy button for completed tournament - opens standings
          if (_tournament.tournamentStatus.isCompleted)
            IconButton(
              icon: const Icon(Icons.emoji_events, color: AppTheme.finalGold),
              onPressed: () => _showCompletedStandings(),
              tooltip: 'Final Standings',
            ),
          if (!widget.isOffline)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: Colors.white),
              onSelected: (value) {
                if (value == 'share') {
                  _shareTournament();
                } else if (value == 'report') {
                  final userId = FirebaseAuth.instance.currentUser?.uid;
                  // Use tournament code if available, otherwise ID
                  final targetId =
                      _tournament.tournamentCode ??
                      _tournament.tournamentId.toString();
                  ReportService.showReportDialog(
                    context,
                    targetId: targetId,
                    type: 'tournament_team',
                    reportedByUserId: userId,
                  );
                }
              },
              itemBuilder:
                  (context) => [
                    const PopupMenuItem(
                      value: 'share',
                      child: Row(
                        children: [
                          Icon(Icons.share, size: 20),
                          SizedBox(width: 8),
                          Text('Share Code'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'report',
                      child: Row(
                        children: [
                          Icon(Icons.flag, size: 20, color: AppTheme.errorRed),
                          SizedBox(width: 8),
                          Text(
                            'Report Tournament',
                            style: TextStyle(color: AppTheme.errorRed),
                          ),
                        ],
                      ),
                    ),
                  ],
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primaryTeal,
          labelColor: AppTheme.primaryTeal,
          unselectedLabelColor: AppTheme.textSecondary,
          tabs: _getTabs(),
        ),
      ),
      body: Column(
        children: [
          // Main content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: _getTabViews(),
            ),
          ),

          // Show finalize button at bottom if all matches complete and not yet finalized
          if (!_tournament.tournamentStatus.isCompleted &&
              !_isDraft &&
              (_canEdit) &&
              TournamentCompletionService.areAllMatchesCompleted(_tournament))
            FinalizeTournamentButton(onPressed: _showFinalizeDialog),

          // Show start button at bottom if in DRAFT mode
          if (_isDraft && _canEdit)
            DraftModeBottomBar(
              tournament: _tournament,
              onStartTournament: _showStartConfirmation,
              isLoading: _isStarting,
            ),
        ],
      ),
    );
  }

  /// Show finalize tournament dialog
  void _showFinalizeDialog() {
    showDialog(
      context: context,
      builder:
          (context) => TournamentCompletionDialog(
            tournament: _tournament,
            onConfirm: _finalizeTournament,
          ),
    );
  }

  /// Show completed tournament standings (from trophy icon)
  void _showCompletedStandings() {
    showDialog(
      context: context,
      builder:
          (context) => TournamentResultsDialog(
            tournament: _tournament,
            canUndo: widget.userRole == 'Admin',
            onUndo: widget.userRole == 'Admin' ? _undoFinalization : null,
          ),
    );
  }

  /// Finalize the tournament
  void _finalizeTournament() async {
    final finalized = TournamentCompletionService.finalizeTournament(
      _tournament,
    );

    setState(() {
      _tournament = finalized;
    });

    // Save locally
    _storage.saveActiveTournament(_tournament);

    // Also save to history for completed tournaments
    await _storage.saveToHistory(_tournament);

    // Notify parent for Firebase sync
    widget.onTournamentUpdate?.call(_tournament);

    // Show success message
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.emoji_events, color: Colors.white),
            const SizedBox(width: 12),
            const Text('Tournament finalized! 🎉'),
          ],
        ),
        backgroundColor: AppTheme.successGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  /// Undo tournament finalization (Admin only)
  void _undoFinalization() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.getCard(context),
            title: Text(
              'Undo Finalization?',
              style: TextStyle(color: AppTheme.getTextPrimary(context)),
            ),
            content: Text(
              'This will revert the tournament to active status. You can finalize it again later.',
              style: TextStyle(color: AppTheme.getTextSecondary(context)),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _performUndoFinalization();
                },
                child: const Text(
                  'Undo',
                  style: TextStyle(color: AppTheme.warningAmber),
                ),
              ),
            ],
          ),
    );
  }

  void _performUndoFinalization() {
    final reverted = TournamentCompletionService.undoFinalization(_tournament);

    setState(() {
      _tournament = reverted;
    });

    // Save locally
    _storage.saveActiveTournament(_tournament);

    // Notify parent for Firebase sync
    widget.onTournamentUpdate?.call(_tournament);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tournament reverted to active status'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ==================== DRAFT MODE - START TOURNAMENT ====================

  /// Show confirmation dialog before starting tournament
  void _showStartConfirmation() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.surfaceDark,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Icon(Icons.play_circle_outline, color: AppTheme.primaryTeal),
                const SizedBox(width: 12),
                const Text(
                  'Start Tournament?',
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Once started, you won\'t be able to:',
                  style: TextStyle(color: AppTheme.getTextSecondary(context)),
                ),
                const SizedBox(height: 12),
                _buildWarningRow(Icons.group_remove, 'Add or remove teams'),
                _buildWarningRow(
                  Icons.swap_vert,
                  'Change team order (seeding)',
                ),
                _buildWarningRow(Icons.settings, 'Change tournament settings'),
                const SizedBox(height: 16),
                Text(
                  'You can still swap teams for unplayed matches and disqualify teams during the tournament.',
                  style: TextStyle(
                    color: AppTheme.getTextSecondary(context),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Cancel',
                  style: TextStyle(color: AppTheme.getTextSecondary(context)),
                ),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _startTournament();
                },
                icon: const Icon(Icons.play_arrow),
                label: const Text('Start'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryTeal,
                  foregroundColor: AppTheme.getBackground(context),
                ),
              ),
            ],
          ),
    );
  }

  Widget _buildWarningRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.warningAmber, size: 16),
          const SizedBox(width: 8),
          Text(text, style: TextStyle(color: Colors.white, fontSize: 13)),
        ],
      ),
    );
  }

  /// Start the tournament (change from DRAFT to ACTIVE)
  Future<void> _startTournament() async {
    setState(() => _isStarting = true);

    try {
      // Update tournament status
      final startedTournament = TournamentEditService.startTournament(
        _tournament,
      );

      // Save updated tournament
      await _storage.saveActiveTournament(startedTournament);
      await _storage.saveToHistory(startedTournament);

      if (!mounted) return;

      setState(() {
        _tournament = startedTournament;
        _isStarting = false;
      });

      // Notify parent for Firebase sync
      widget.onTournamentUpdate?.call(_tournament);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Tournament started! Good luck!',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
          backgroundColor: AppTheme.successGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      setState(() => _isStarting = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error starting tournament: $e'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    }
  }

  // ==================== ROUNDS TAB ====================
  Widget _buildRoundsTab() {
    return TeamTournamentRoundsTab(
      tournament: _tournament,
      onRoundTap: _openRoundDetail,
      onRefresh: _refreshTournament,
    );
  }

  /// Open round detail screen
  void _openRoundDetail(Round round) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => RoundDetailScreen(
              round: round,
              setsPerMatch: _tournament.setsPerMatch,
              gamesFormat: _tournament.gamesFormat,
              // Schedule editing always allowed for editors (even in draft)
              canEditSchedule: _canEdit,
              // Result entry only allowed when tournament is started (not draft)
              canEditResults: _canEdit && !_isDraft,
              isDraft: _isDraft, // Pass draft status for status filtering
              onRoundUpdated: (updatedRound) {
                _updateRound(updatedRound);
              },
            ),
      ),
    );
  }

  /// Update round in tournament
  void _updateRound(Round updatedRound) {
    // Use centralized service for status calculation
    final roundWithStatus = StatusCalculationService.updateRoundWithStatus(
      updatedRound,
    );

    final updatedRounds =
        _tournament.rounds!.map((r) {
          return r.roundNumber == roundWithStatus.roundNumber
              ? roundWithStatus
              : r;
        }).toList();

    final updatedTournament = _tournament.copyWith(rounds: updatedRounds);

    setState(() {
      _tournament = updatedTournament;
    });

    // Notify parent if online tournament
    if (widget.onTournamentUpdate != null) {
      widget.onTournamentUpdate!(updatedTournament);
    }

    // Auto-save to local storage if offline
    if (widget.isOffline) {
      _storage.saveActiveTournament(updatedTournament);
    }
  }

  // ==================== MATCHES TAB ====================
  Widget _buildMatchesTab() {
    return TeamTournamentMatchesTab(
      tournament: _tournament,
      // Disable result editing in Draft mode
      canEdit: _canEdit && !_isDraft,
      isOffline: widget.isOffline,
      onRoundTap: _openRoundDetail,
      onStageTap: _openStageDetail,
      onGroupTap: _openGroupDetail,
      onMatchTap: _openMatchDetail,
      onRefresh: _refreshTournament,
    );
  }

  void _openMatchDetail(TeamMatch match) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => TeamMatchDetailScreen(
              match: match,
              tournament: _tournament,
              // Disable result editing in Draft mode
              canEdit: _canEdit && !_isDraft,
              onMatchUpdated: (updatedMatch, updatedTournament) {
                setState(() {
                  _tournament = updatedTournament;
                });
                // Notify parent if online tournament
                if (widget.onTournamentUpdate != null) {
                  widget.onTournamentUpdate!(updatedTournament);
                }
                // Auto-save to local storage if offline
                if (widget.isOffline) {
                  _storage.saveActiveTournament(updatedTournament);
                }
              },
            ),
      ),
    );
  }

  // ==================== STANDINGS TAB ====================
  // ==================== STANDINGS TAB ====================
  Widget _buildStandingsTab() {
    return TeamTournamentStandingsTab(
      tournament: _tournament,
      onRefresh: _refreshTournament,
    );
  }

  /// Open stage detail screen
  void _openStageDetail(Stage stage) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => StageDetailScreen(
              stage: stage,
              setsPerMatch: _tournament.setsPerMatch,
              gamesFormat: _tournament.gamesFormat,
              // Schedule editing always allowed for editors (even in draft)
              canEditSchedule: _canEdit,
              // Result entry only allowed when tournament is started (not draft)
              canEditResults: _canEdit && !_isDraft,
              isDraft: _isDraft, // Pass draft status for status filtering
              onStageUpdated: (updatedStage) {
                _updateStage(updatedStage);
              },
            ),
      ),
    );
  }

  /// Update stage in tournament
  void _updateStage(Stage updatedStage) {
    // First, update the stage in the list
    List<Stage> updatedStages =
        _tournament.stages!.map((s) {
          return s.stageNumber == updatedStage.stageNumber ? updatedStage : s;
        }).toList();

    // Check if any matches in the updated stage are newly completed
    final originalStage = _tournament.stages!.firstWhere(
      (s) => s.stageNumber == updatedStage.stageNumber,
    );

    for (var updatedMatch in updatedStage.matches) {
      final originalMatch = originalStage.matches.firstWhere(
        (m) => m.matchId == updatedMatch.matchId,
        orElse: () => updatedMatch,
      );

      // Check if match was just completed
      final wasNotCompleted =
          originalMatch.status != MatchStatus.finished &&
          originalMatch.status != MatchStatus.completed;
      final isNowCompleted =
          updatedMatch.status == MatchStatus.finished ||
          updatedMatch.status == MatchStatus.completed;

      if (wasNotCompleted && isNowCompleted) {
        // Advance winner to next stage
        updatedStages = WinnerAdvancementService.advanceWinner(
          updatedStages,
          updatedMatch,
        );

        // If semi-final, also advance loser to third place
        // Use robust detection with all stages for position-based fallback
        if (WinnerAdvancementService.isSemiFinal(
          updatedStage,
          allStages: updatedStages,
        )) {
          updatedStages = WinnerAdvancementService.advanceLoserToThirdPlace(
            updatedStages,
            updatedMatch,
          );
        }
      }
    }

    // Recalculate status for all stages using centralized service
    updatedStages = StatusCalculationService.updateAllStagesWithStatus(
      updatedStages,
    );

    final updatedTournament = _tournament.copyWith(stages: updatedStages);

    setState(() {
      _tournament = updatedTournament;
    });

    // Sync to Firebase if online
    if (widget.onTournamentUpdate != null) {
      widget.onTournamentUpdate!(updatedTournament);
    }

    // Save to local storage if offline
    if (widget.isOffline) {
      _storage.saveActiveTournament(updatedTournament);
    }
  }

  /// Open group detail screen
  void _openGroupDetail(Group group) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => GroupDetailScreen(
              group: group,
              tournament: _tournament,
              setsPerMatch: _tournament.setsPerMatch,
              gamesFormat: _tournament.gamesFormat,
              // Schedule editing always allowed for editors (even in draft)
              canEditSchedule: _canEdit,
              // Result entry only allowed when tournament is started (not draft)
              canEditResults: _canEdit && !_isDraft,
              isDraft: _isDraft, // Pass draft status for status filtering
              onGroupUpdated: (updatedGroup, updatedTournament) {
                _updateGroupFromDetail(updatedGroup, updatedTournament);
              },
            ),
      ),
    );
  }

  /// Update group from GroupDetailScreen (receives full updated tournament)
  void _updateGroupFromDetail(
    Group updatedGroup,
    TeamTournamentState updatedTournament,
  ) {
    setState(() {
      _tournament = updatedTournament;
    });

    // Sync to Firebase if online
    if (widget.onTournamentUpdate != null) {
      widget.onTournamentUpdate!(updatedTournament);
    }

    // Save to local storage if offline
    if (widget.isOffline) {
      _storage.saveActiveTournament(updatedTournament);
    }

    // Check if all groups are now finished and auto-qualify teams
    _autoQualifyIfReady();
  }

  /// Update group in tournament (legacy method for other callers)
  void _updateGroup(Group updatedGroup) {
    // Use centralized service for status calculation (updates both rounds and group status)
    final groupWithStatus = StatusCalculationService.updateGroupWithStatus(
      updatedGroup,
    );

    final updatedGroups =
        _tournament.groups!.map((g) {
          return g.groupLetter == groupWithStatus.groupLetter
              ? groupWithStatus
              : g;
        }).toList();

    final updatedTournament = _tournament.copyWith(groups: updatedGroups);

    setState(() {
      _tournament = updatedTournament;
    });

    // Sync to Firebase if online
    if (widget.onTournamentUpdate != null) {
      widget.onTournamentUpdate!(updatedTournament);
    }

    // Save to local storage if offline
    if (widget.isOffline) {
      _storage.saveActiveTournament(updatedTournament);
    }

    // Check if all groups are now finished and auto-qualify teams
    _autoQualifyIfReady();
  }

  /// Auto-qualify teams from groups to knockout stages when all groups are finished
  void _autoQualifyIfReady() {
    if (_tournament.groups == null || _tournament.stages == null) return;

    // Check if all groups are completed
    final allCompleted = GroupKnockoutUpdaterV2.areAllGroupsCompleted(
      _tournament.groups!,
    );

    if (!allCompleted) return; // Not ready yet

    // Check if already qualified (avoid re-qualifying)
    final firstStage = _tournament.stages!.first;
    final alreadyQualified = firstStage.matches.any(
      (m) =>
          m.teamHome.teamId > 0 && !m.teamHome.teamName.contains('Waiting...'),
    );

    if (alreadyQualified) return; // Already qualified

    final teamsAdvancePerGroup = _tournament.teamsAdvancePerGroup;

    // CRITICAL: Check for ties before qualifying
    final tieAnalysis = GroupKnockoutUpdaterV2.checkForTies(
      _tournament.groups!,
      teamsAdvancePerGroup,
    );

    if (tieAnalysis.isNotEmpty) {
      // There are unresolved ties - show warning dialog
      _showTieBreakerWarning(tieAnalysis);
      return; // Block qualification until ties are resolved
    }

    // Perform qualification
    final updatedStages = GroupKnockoutUpdaterV2.updateKnockoutWithQualifiers(
      _tournament.groups!,
      _tournament.stages!,
      teamsAdvancePerGroup,
    );

    final updatedTournament = _tournament.copyWith(stages: updatedStages);

    setState(() {
      _tournament = updatedTournament;
    });

    // Sync to Firebase
    if (widget.onTournamentUpdate != null) {
      widget.onTournamentUpdate!(updatedTournament);
    }

    // Save to local storage if offline
    if (widget.isOffline) {
      _storage.saveActiveTournament(updatedTournament);
    }

    // Show success message
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('✅ Teams automatically qualified to knockout stage!'),
        backgroundColor: AppTheme.successGreen,
        duration: Duration(seconds: 4),
      ),
    );
  }

  /// Show warning dialog when tie-breakers are needed
  void _showTieBreakerWarning(Map<String, TieBreakerAnalysis> tieAnalysis) {
    final groupsWithTies = tieAnalysis.keys.toList();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.getBackground(context),
            title: Row(
              children: [
                Icon(Icons.warning, color: Colors.orange, size: 28),
                const SizedBox(width: 12),
                Text(
                  'Tie-Breakers Required',
                  style: TextStyle(
                    color: AppTheme.getTextPrimary(context),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cannot qualify teams to knockout stage yet.',
                  style: TextStyle(
                    color: AppTheme.getTextSecondary(context),
                    fontSize: 16,
                  ),
                ),
                SizedBox(height: 16),
                Text(
                  'The following groups have ties that affect qualification:',
                  style: TextStyle(
                    color: AppTheme.getTextSecondary(context),
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 12),
                ...groupsWithTies.map((groupName) {
                  final analysis = tieAnalysis[groupName]!;
                  final tieType =
                      analysis.tieType == TieType.threeWay
                          ? '3-way tie'
                          : '2-way tie';
                  final teamCount = analysis.tiedTeams?.length ?? 0;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Icon(
                          Icons.group,
                          color: AppTheme.primaryTeal,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '$groupName: $tieType ($teamCount teams)',
                            style: TextStyle(
                              color: AppTheme.getTextPrimary(context),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.withOpacity(AppTheme.warningAmber, 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppTheme.withOpacity(AppTheme.warningAmber, 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: AppTheme.warningAmber,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Please add tie-breaker matches to resolve these ties before qualification.',
                          style: TextStyle(
                            color: AppTheme.withOpacity(
                              AppTheme.warningAmber,
                              0.8,
                            ),
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'OK',
                  style: TextStyle(
                    color: AppTheme.primaryTeal,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
    );
  }

  // ==================== TEAMS TAB ====================
  Widget _buildTeamsTab() {
    // In DRAFT mode, show reorderable team list with add/remove capabilities
    if (_isDraft) {
      return Stack(
        children: [
          ReorderableTeamList(
            teams: _tournament.teams,
            enabled: !_isRegenerating,
            onReorder: _onTeamsReordered,
            onDelete: _onTeamRemoved,
            onTeamTap: _openTeamDetail,
            tournament: _tournament,
          ),
          // Loading overlay when regenerating
          if (_isRegenerating)
            Container(
              color: Colors.black.withAlpha(100),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: AppTheme.primaryTeal),
                    SizedBox(height: 16),
                    Text(
                      'Regenerating matches...',
                      style: TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
          // FAB for adding new teams
          Positioned(
            right: AppTheme.spacingMedium,
            bottom: AppTheme.spacingMedium,
            child: FloatingActionButton.extended(
              onPressed: _isRegenerating ? null : _showAddTeamDialog,
              backgroundColor: AppTheme.primaryTeal,
              foregroundColor: AppTheme.getBackground(context),
              icon: const Icon(Icons.group_add),
              label: const Text('Add Team'),
            ),
          ),
        ],
      );
    }

    // In ACTIVE mode, show normal teams tab with swap/DQ actions
    return TeamTournamentTeamsTab(
      tournament: _tournament,
      onTeamTap: _openTeamDetail,
      canEdit: _canEdit,
      onSwapTeam: (team) => _showSwapDialog(),
      onDisqualifyTeam: (team) => _showDisqualifyDialogForTeam(team),
    );
  }

  /// Handle team reordering in DRAFT mode
  void _onTeamsReordered(int oldIndex, int newIndex) {
    // Adjust newIndex for ReorderableListView behavior
    if (newIndex > oldIndex) newIndex--;

    setState(() {
      // Reorder teams list
      final team = _tournament.teams[oldIndex];
      final newTeams = List<Team>.from(_tournament.teams);
      newTeams.removeAt(oldIndex);
      newTeams.insert(newIndex, team);

      // Update seed ranks
      for (int i = 0; i < newTeams.length; i++) {
        newTeams[i] = newTeams[i].copyWith(seedRank: i + 1);
      }

      _tournament = _tournament.copyWith(teams: newTeams);
    });

    // Regenerate matches with new team order
    _regenerateMatches();
  }

  /// Show dialog to add a new team
  void _showAddTeamDialog() {
    // Use teams.length + 1 for sequential numbering
    final nextTeamNumber = _tournament.teams.length + 1;

    showDialog(
      context: context,
      builder:
          (context) => AddTeamDialog(
            nextTeamNumber: nextTeamNumber,
            onAdd: _onTeamAdded,
          ),
    );
  }

  /// Handle adding a new team
  void _onTeamAdded(Team newTeam) {
    setState(() {
      final newTeams = [..._tournament.teams, newTeam];
      _tournament = _tournament.copyWith(teams: newTeams);
    });
    _regenerateMatches();
  }

  /// Handle removing a team
  void _onTeamRemoved(Team team) {
    // Show confirmation dialog
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.surfaceDark,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Icon(Icons.warning_amber, color: AppTheme.warningAmber),
                const SizedBox(width: 12),
                const Text(
                  'Remove Team?',
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
            content: Text(
              'Are you sure you want to remove "${team.teamName}" from the tournament?\n\nThis will regenerate all matches.',
              style: TextStyle(color: AppTheme.getTextSecondary(context)),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Cancel',
                  style: TextStyle(color: AppTheme.getTextSecondary(context)),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  _performTeamRemoval(team);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.errorRed,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Remove'),
              ),
            ],
          ),
    );
  }

  /// Perform the actual team removal
  void _performTeamRemoval(Team team) {
    setState(() {
      final newTeams =
          _tournament.teams.where((t) => t.teamId != team.teamId).toList();
      // Update seed ranks
      for (int i = 0; i < newTeams.length; i++) {
        newTeams[i] = newTeams[i].copyWith(seedRank: i + 1);
      }
      _tournament = _tournament.copyWith(teams: newTeams);
    });
    _regenerateMatches();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${team.teamName} removed'),
        backgroundColor: AppTheme.warningAmber,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Regenerate matches after team reordering
  /// Preserves existing schedules on groups/rounds and inherits them to new matches
  Future<void> _regenerateMatches() async {
    setState(() => _isRegenerating = true);

    try {
      TeamTournamentState regenerated;

      switch (_tournament.tournamentType) {
        case TeamTournamentType.roundRobin:
          final rounds = RoundRobinGenerator.generateRoundRobin(
            _tournament.teams,
            doubleRound: _tournament.matchesPerPairing == 2,
          );
          // Preserve schedules from old rounds
          final updatedRounds = _preserveRoundSchedules(
            rounds,
            _tournament.rounds,
          );
          regenerated = _tournament.copyWith(rounds: updatedRounds);
          break;

        case TeamTournamentType.knockout:
          final stages = KnockoutGenerator.generateKnockoutBracket(
            _tournament.teams,
            seeded: true,
          );
          // Preserve schedules from old stages
          final updatedStages = _preserveStageSchedules(
            stages,
            _tournament.stages,
          );
          regenerated = _tournament.copyWith(stages: updatedStages);
          break;

        case TeamTournamentType.groupKnockout:
          final groupSizes = GroupDistributionService.calculateGroupSizes(
            _tournament.teams.length,
            _tournament.groupSizePreference,
          );
          final result = GroupKnockoutGenerator.generateGroupKnockoutWithSizes(
            _tournament.teams,
            groupSizes: groupSizes,
            teamsAdvancePerGroup: _tournament.teamsAdvancePerGroup,
          );
          // Preserve schedules from old groups and stages
          final newGroups = result['groups'] as List<Group>;
          final newStages = result['knockout_stages'] as List<Stage>;
          final updatedGroups = _preserveGroupSchedules(
            newGroups,
            _tournament.groups,
          );
          final updatedStages = _preserveStageSchedules(
            newStages,
            _tournament.stages,
          );
          regenerated = _tournament.copyWith(
            groups: updatedGroups,
            stages: updatedStages,
          );
          break;
      }

      // Save updated tournament
      await _storage.saveActiveTournament(regenerated);
      await _storage.saveToHistory(regenerated);

      if (mounted) {
        setState(() {
          _tournament = regenerated;
          _isRegenerating = false;
        });

        // Notify parent for Firebase sync
        widget.onTournamentUpdate?.call(_tournament);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isRegenerating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error regenerating matches: $e'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    }
  }

  /// Preserve round schedules/status and apply to new matches
  List<Round>? _preserveRoundSchedules(
    List<Round>? newRounds,
    List<Round>? oldRounds,
  ) {
    if (newRounds == null) return null;
    if (oldRounds == null || oldRounds.isEmpty) return newRounds;

    return newRounds.asMap().entries.map((entry) {
      final index = entry.key;
      final newRound = entry.value;

      // Find matching old round by index
      if (index < oldRounds.length) {
        final oldRound = oldRounds[index];
        // Preserve round schedule AND status, apply to new matches
        final updatedMatches =
            newRound.matches.map((match) {
              // Determine match status based on old round status
              MatchStatus matchStatus = match.status;
              if (oldRound.scheduledDate != null &&
                  oldRound.scheduledTime != null) {
                if (oldRound.status == RoundStatus.scheduled) {
                  matchStatus = MatchStatus.scheduled;
                }
              }
              return match.copyWith(
                scheduledDate: oldRound.scheduledDate,
                scheduledTime: oldRound.scheduledTime,
                status: matchStatus,
              );
            }).toList();

        return newRound.copyWith(
          scheduledDate: oldRound.scheduledDate,
          scheduledTime: oldRound.scheduledTime,
          status: oldRound.status,
          matches: updatedMatches,
        );
      }
      return newRound;
    }).toList();
  }

  /// Preserve group schedules/status and apply to new rounds/matches
  List<Group>? _preserveGroupSchedules(
    List<Group>? newGroups,
    List<Group>? oldGroups,
  ) {
    if (newGroups == null) return null;
    if (oldGroups == null || oldGroups.isEmpty) return newGroups;

    return newGroups.asMap().entries.map((entry) {
      final index = entry.key;
      final newGroup = entry.value;

      // Find matching old group by index or name
      Group? oldGroup;
      if (index < oldGroups.length) {
        oldGroup = oldGroups[index];
      } else {
        oldGroup =
            oldGroups
                .where((g) => g.groupName == newGroup.groupName)
                .firstOrNull;
      }

      if (oldGroup != null) {
        // Preserve group schedule AND status
        final updatedRounds = _preserveRoundSchedules(
          newGroup.rounds,
          oldGroup.rounds,
        );

        return newGroup.copyWith(
          scheduledDate: oldGroup.scheduledDate,
          scheduledTime: oldGroup.scheduledTime,
          status: oldGroup.status,
          rounds: updatedRounds ?? newGroup.rounds,
        );
      }
      return newGroup;
    }).toList();
  }

  /// Preserve stage schedules/status and apply to new matches
  List<Stage>? _preserveStageSchedules(
    List<Stage>? newStages,
    List<Stage>? oldStages,
  ) {
    if (newStages == null) return null;
    if (oldStages == null || oldStages.isEmpty) return newStages;

    return newStages.asMap().entries.map((entry) {
      final index = entry.key;
      final newStage = entry.value;

      // Find matching old stage by index or name
      Stage? oldStage;
      if (index < oldStages.length) {
        oldStage = oldStages[index];
      } else {
        oldStage =
            oldStages
                .where((s) => s.stageName == newStage.stageName)
                .firstOrNull;
      }

      if (oldStage != null) {
        // Preserve stage schedule AND status, apply to new matches
        final updatedMatches =
            newStage.matches.map((match) {
              // Determine match status based on old stage status
              MatchStatus matchStatus = match.status;
              if (oldStage!.scheduledDate != null &&
                  oldStage.scheduledTime != null) {
                if (oldStage.status == RoundStatus.scheduled) {
                  matchStatus = MatchStatus.scheduled;
                }
              }
              return match.copyWith(
                scheduledDate: oldStage.scheduledDate,
                scheduledTime: oldStage.scheduledTime,
                status: matchStatus,
              );
            }).toList();

        return newStage.copyWith(
          scheduledDate: oldStage.scheduledDate,
          scheduledTime: oldStage.scheduledTime,
          status: oldStage.status,
          matches: updatedMatches,
        );
      }
      return newStage;
    }).toList();
  }

  // ==================== SETTINGS TAB ====================
  Widget _buildSettingsTab() {
    return TournamentSettingsTab(
      tournament: _tournament,
      canEdit: _canEdit,
      isDraft: _isDraft,
      onSave: (updatedTournament) async {
        final bool typeChanged =
            _tournament.tournamentType != updatedTournament.tournamentType;
        final bool groupConfigChanged =
            (updatedTournament.tournamentType ==
                TeamTournamentType.groupKnockout) &&
            ((_tournament.groupSizePreference !=
                    updatedTournament.groupSizePreference) ||
                (_tournament.teamsAdvancePerGroup !=
                    updatedTournament.teamsAdvancePerGroup));
        final bool roundsConfigChanged =
            (updatedTournament.tournamentType ==
                TeamTournamentType.roundRobin) &&
            (_tournament.matchesPerPairing !=
                updatedTournament.matchesPerPairing);

        setState(() => _tournament = updatedTournament);

        if (typeChanged || groupConfigChanged || roundsConfigChanged) {
          await _regenerateMatches();
        } else {
          // Save to storage
          await _storage.saveActiveTournament(updatedTournament);
          await _storage.saveToHistory(updatedTournament);

          // Notify parent for Firebase sync
          widget.onTournamentUpdate?.call(updatedTournament);
        }
      },
    );
  }

  /// Show disqualify dialog pre-selecting a specific team
  void _showDisqualifyDialogForTeam(Team team) {
    showDialog(
      context: context,
      builder:
          (context) => DisqualifyTeamDialog(
            tournament: _tournament,
            initialTeam: team,
            onDisqualify: (dqTeam) async {
              try {
                final updated = TournamentEditService.disqualifyTeam(
                  _tournament,
                  dqTeam,
                );

                // Save updated tournament
                await _storage.saveActiveTournament(updated);
                await _storage.saveToHistory(updated);

                if (mounted) {
                  setState(() => _tournament = updated);
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          const Icon(
                            Icons.warning,
                            color: Colors.white,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${dqTeam.teamName} has been disqualified',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                      backgroundColor: AppTheme.warningAmber,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );

                  // Notify parent for Firebase sync
                  widget.onTournamentUpdate?.call(updated);
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(
                      content: Text('Error disqualifying team: $e'),
                      backgroundColor: AppTheme.errorRed,
                    ),
                  );
                }
              }
            },
          ),
    );
  }

  /// Open team detail screen
  void _openTeamDetail(Team team) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => TeamDetailScreen(
              team: team,
              tournament: _tournament,
              userRole: widget.userRole,
              onTeamEdited: (updatedTeam) {
                // Helper function to update team in a match
                TeamMatch updateMatchTeams(TeamMatch match, Team updated) {
                  TeamMatch result = match;
                  if (match.teamHome.teamId == updated.teamId) {
                    result = result.copyWith(teamHome: updated);
                  }
                  if (match.teamAway?.teamId == updated.teamId) {
                    result = result.copyWith(teamAway: updated);
                  }
                  return result;
                }

                // Create new immutable teams list
                final newTeams =
                    _tournament.teams.map((t) {
                      return t.teamId == updatedTeam.teamId ? updatedTeam : t;
                    }).toList();

                // Create new immutable rounds list (for round robin)
                List<Round>? newRounds;
                if (_tournament.rounds != null) {
                  newRounds =
                      _tournament.rounds!.map((round) {
                        final newMatches =
                            round.matches.map((match) {
                              return updateMatchTeams(match, updatedTeam);
                            }).toList();
                        return round.copyWith(matches: newMatches);
                      }).toList();
                }

                // Create new immutable stages list (for knockout)
                List<Stage>? newStages;
                if (_tournament.stages != null) {
                  newStages =
                      _tournament.stages!.map((stage) {
                        final newMatches =
                            stage.matches.map((match) {
                              return updateMatchTeams(match, updatedTeam);
                            }).toList();
                        return stage.copyWith(matches: newMatches);
                      }).toList();
                }

                // Create new immutable groups list (for group+knockout)
                List<Group>? newGroups;
                if (_tournament.groups != null) {
                  newGroups =
                      _tournament.groups!.map((group) {
                        // Update team in group's teams list
                        final newGroupTeams =
                            group.teams.map((t) {
                              return t.teamId == updatedTeam.teamId
                                  ? updatedTeam
                                  : t;
                            }).toList();

                        // Update team in group's rounds/matches
                        final newGroupRounds =
                            group.rounds.map((round) {
                              final newMatches =
                                  round.matches.map((match) {
                                    return updateMatchTeams(match, updatedTeam);
                                  }).toList();
                              return round.copyWith(matches: newMatches);
                            }).toList();

                        return group.copyWith(
                          teams: newGroupTeams,
                          rounds: newGroupRounds,
                        );
                      }).toList();
                }

                // Create updated tournament with new immutable collections
                final updatedTournament = _tournament.copyWith(
                  teams: newTeams,
                  rounds: newRounds,
                  stages: newStages,
                  groups: newGroups,
                );

                setState(() {
                  _tournament = updatedTournament;
                });

                // Sync to Firebase if online
                if (widget.onTournamentUpdate != null) {
                  widget.onTournamentUpdate!(updatedTournament);
                }

                // Save to local storage if offline
                if (widget.isOffline) {
                  _storage.saveActiveTournament(updatedTournament);
                }
              },
            ),
      ),
    );
  }

  Future<void> _refreshTournament() async {
    // Refresh logic: Reload from local storage to ensure UI is in sync
    try {
      if (widget.isOffline) {
        final saved = await _storage.loadActiveTournament();
        if (saved != null && saved.tournamentId == _tournament.tournamentId) {
          // If we have a saved version of THIS tournament, load it
          setState(() {
            _tournament = saved;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Tournament refreshed'),
              backgroundColor: AppTheme.successGreen,
              duration: Duration(seconds: 1),
            ),
          );
          return;
        }
      }
      // If online or no local change, just show a quick feedback
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Up to date'),
          backgroundColor: AppTheme.primaryTeal,
          duration: Duration(seconds: 1),
        ),
      );
    } catch (e) {
      print('Error refreshing: $e');
    }
  }

  void _shareTournament() {
    if (_tournament.tournamentCode == null) return;

    showDialog(
      context: context,
      builder:
          (context) => _ShareTournamentDialog(
            tournamentCode: _tournament.tournamentCode!,
            isAdminOrEditor: _canEdit,
          ),
    );
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => TournamentSettingsScreen(
              tournament: _tournament,
              isOnline: !widget.isOffline,
              onSave: (updatedTournament) {
                setState(() {
                  _tournament = updatedTournament;
                });

                // Save locally
                _storage.saveActiveTournament(_tournament);

                // Notify parent for Firebase sync
                widget.onTournamentUpdate?.call(_tournament);
              },
            ),
      ),
    );
  }

  void _showSwapDialog() {
    showDialog(
      context: context,
      builder:
          (context) => TeamSwapDialog(
            tournament: _tournament,
            onSwap: (teamA, teamB) async {
              try {
                final updated = TournamentEditService.swapTeams(
                  _tournament,
                  teamA,
                  teamB,
                );

                // Save updated tournament
                await _storage.saveActiveTournament(updated);
                await _storage.saveToHistory(updated);

                if (mounted) {
                  setState(() => _tournament = updated);
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          const Icon(
                            Icons.check_circle,
                            color: Colors.white,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Swapped ${teamA.teamName} with ${teamB.teamName}',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                      backgroundColor: AppTheme.successGreen,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );

                  // Notify parent for Firebase sync
                  widget.onTournamentUpdate?.call(updated);
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(
                      content: Text('Error swapping teams: $e'),
                      backgroundColor: AppTheme.errorRed,
                    ),
                  );
                }
              }
            },
          ),
    );
  }

  void _showDisqualifyDialog() {
    showDialog(
      context: context,
      builder:
          (context) => DisqualifyTeamDialog(
            tournament: _tournament,
            onDisqualify: (team) async {
              try {
                final updated = TournamentEditService.disqualifyTeam(
                  _tournament,
                  team,
                );

                // Save updated tournament
                await _storage.saveActiveTournament(updated);
                await _storage.saveToHistory(updated);

                if (mounted) {
                  setState(() => _tournament = updated);
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          const Icon(
                            Icons.warning,
                            color: Colors.white,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${team.teamName} has been disqualified',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                      backgroundColor: AppTheme.warningAmber,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );

                  // Notify parent for Firebase sync
                  widget.onTournamentUpdate?.call(updated);
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(
                      content: Text('Error disqualifying team: $e'),
                      backgroundColor: AppTheme.errorRed,
                    ),
                  );
                }
              }
            },
          ),
    );
  }
}

/// Share tournament dialog
class _ShareTournamentDialog extends StatefulWidget {
  final String tournamentCode;
  final bool isAdminOrEditor;

  const _ShareTournamentDialog({
    required this.tournamentCode,
    required this.isAdminOrEditor,
  });

  @override
  State<_ShareTournamentDialog> createState() => _ShareTournamentDialogState();
}

class _ShareTournamentDialogState extends State<_ShareTournamentDialog> {
  bool _showPassword = false;
  String? _editorPassword;
  bool _isLoadingPassword = false;

  @override
  void initState() {
    super.initState();
    if (widget.isAdminOrEditor) {
      _fetchEditorPassword();
    }
  }

  /// Fetch editor password from Firebase (only for admin/editor)
  Future<void> _fetchEditorPassword() async {
    setState(() {
      _isLoadingPassword = true;
    });

    try {
      final doc =
          await FirebaseFirestore.instance
              .collection('team_tournaments')
              .doc(widget.tournamentCode)
              .get();

      if (doc.exists) {
        final data = doc.data();
        setState(() {
          _editorPassword = data?['editorPassword'] as String?;
          _isLoadingPassword = false;
        });
      } else {
        setState(() {
          _isLoadingPassword = false;
        });
      }
    } catch (e) {
      print('Error fetching password: $e');
      setState(() {
        _isLoadingPassword = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Container(
        padding: const EdgeInsets.all(24),
        constraints: const BoxConstraints(maxWidth: 400),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title
            Row(
              children: [
                const Icon(Icons.share, color: AppTheme.primaryTeal),
                const SizedBox(width: 12),
                Text(
                  'Share Tournament',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.getTextPrimary(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Tournament Code
            Text(
              'Tournament Code',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppTheme.getTextSecondary(context),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.getSurface(context),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.borderGray),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.tournamentCode,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryTeal,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.copy, color: AppTheme.primaryTeal),
                    onPressed: () {
                      Clipboard.setData(
                        ClipboardData(text: widget.tournamentCode),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Code copied to clipboard'),
                          backgroundColor: AppTheme.successGreen,
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                    tooltip: 'Copy code',
                  ),
                ],
              ),
            ),

            // Editor Password (only for admin/editor)
            if (widget.isAdminOrEditor) ...[
              const SizedBox(height: 24),
              Text(
                'Editor Password',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.getTextSecondary(context),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.getSurface(context),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.borderGray),
                ),
                child:
                    _isLoadingPassword
                        ? const Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppTheme.primaryTeal,
                            ),
                          ),
                        )
                        : _editorPassword == null || _editorPassword!.isEmpty
                        ? Text(
                          'No password set',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppTheme.getTextSecondary(context),
                            fontStyle: FontStyle.italic,
                          ),
                        )
                        : Row(
                          children: [
                            Expanded(
                              child: Text(
                                _showPassword
                                    ? _editorPassword!
                                    : '•' * _editorPassword!.length,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.getTextPrimary(context),
                                ),
                              ),
                            ),
                            IconButton(
                              icon: Icon(
                                _showPassword
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                                color: AppTheme.primaryTeal,
                              ),
                              onPressed: () {
                                setState(() {
                                  _showPassword = !_showPassword;
                                });
                              },
                              tooltip:
                                  _showPassword
                                      ? 'Hide password'
                                      : 'Show password',
                            ),
                          ],
                        ),
              ),
            ],

            const SizedBox(height: 24),

            // Close button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryTeal,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Close',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
