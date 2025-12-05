import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/team_tournament_models.dart';
import '../app_theme.dart';
import '../services/standings_calculator.dart';
import '../services/team_tournament_storage.dart';
import '../services/group_knockout_updater_v2.dart';
import '../services/winner_advancement_service.dart';
import '../services/tie_breaker_service.dart';
import '../services/tournament_completion_service.dart';
import '../widgets/match_card_widget.dart';
import '../widgets/tournament_completion_dialog.dart';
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
    switch (_tournament.tournamentType) {
      case TeamTournamentType.roundRobin:
        return 3; // Rounds, Standings, Teams
      case TeamTournamentType.knockout:
        return 3; // Matches, Standings, Teams
      case TeamTournamentType.groupKnockout:
        return 3; // Matches, Standings, Teams
    }
  }

  List<Widget> _getTabs() {
    List<Widget> tabs = [];

    // All tournament types use "Rounds" tab
    tabs.add(const Tab(icon: Icon(Icons.view_list), text: 'Rounds'));

    // Standings tab for all tournament types
    tabs.add(const Tab(icon: Icon(Icons.leaderboard), text: 'Standings'));

    // Teams tab for all tournament types
    tabs.add(const Tab(icon: Icon(Icons.groups), text: 'Teams'));

    return tabs;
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

    return views;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundDark,
        elevation: 0,
        title: Text(
          _tournament.tournamentName,
          style: AppTheme.titleText.copyWith(
            color: AppTheme.textLight,
            fontSize: 20,
          ),
        ),
        actions: [
          if (!widget.isOffline)
            IconButton(
              icon: const Icon(Icons.share, color: AppTheme.primaryTeal),
              onPressed: _shareTournament,
              tooltip: 'Share',
            ),
          if (_canEdit)
            IconButton(
              icon: const Icon(Icons.settings, color: AppTheme.textSecondary),
              onPressed: _openSettings,
              tooltip: 'Settings',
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
          // Show completed banner if tournament is finalized
          if (_tournament.tournamentStatus.isCompleted)
            TournamentCompletedBanner(
              tournament: _tournament,
              canUndo: widget.userRole == 'Admin',
              onUndo: widget.userRole == 'Admin' ? _undoFinalization : null,
            ),

          // Show finalize button if all matches are complete and not yet finalized
          if (!_tournament.tournamentStatus.isCompleted &&
              (_canEdit) &&
              TournamentCompletionService.areAllMatchesCompleted(_tournament))
            FinalizeTournamentButton(onPressed: _showFinalizeDialog),

          // Main content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: _getTabViews(),
            ),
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
            const Icon(Icons.emoji_events, color: AppTheme.textLight),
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
            backgroundColor: AppTheme.cardDark,
            title: const Text(
              'Undo Finalization?',
              style: TextStyle(color: AppTheme.textPrimary),
            ),
            content: const Text(
              'This will revert the tournament to active status. You can finalize it again later.',
              style: TextStyle(color: AppTheme.textSecondary),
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
              canEdit: _canEdit,
              onRoundUpdated: (updatedRound) {
                _updateRound(updatedRound);
              },
            ),
      ),
    );
  }

  /// Update round in tournament
  void _updateRound(Round updatedRound) {
    final updatedRounds =
        _tournament.rounds!.map((r) {
          return r.roundNumber == updatedRound.roundNumber ? updatedRound : r;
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
      canEdit: _canEdit,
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
              canEdit: _canEdit,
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
              canEdit: _canEdit,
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
        if (WinnerAdvancementService.isSemiFinal(updatedStage)) {
          updatedStages = WinnerAdvancementService.advanceLoserToThirdPlace(
            updatedStages,
            updatedMatch,
          );
        }
      }
    }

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
              setsPerMatch: _tournament.setsPerMatch,
              gamesFormat: _tournament.gamesFormat,
              canEdit: _canEdit,
              onGroupUpdated: (updatedGroup) {
                _updateGroup(updatedGroup);
              },
            ),
      ),
    );
  }

  /// Update group in tournament
  void _updateGroup(Group updatedGroup) {
    final updatedGroups =
        _tournament.groups!.map((g) {
          return g.groupLetter == updatedGroup.groupLetter ? updatedGroup : g;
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
      (m) => m.teamHome.teamId > 0 && !m.teamHome.teamName.contains('TBD'),
    );

    if (alreadyQualified) return; // Already qualified

    final teamsAdvancePerGroup = 2; // Default to 2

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
            backgroundColor: AppTheme.backgroundDark,
            title: Row(
              children: [
                Icon(Icons.warning, color: Colors.orange, size: 28),
                const SizedBox(width: 12),
                const Text(
                  'Tie-Breakers Required',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Cannot qualify teams to knockout stage yet.',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 16),
                ),
                const SizedBox(height: 16),
                const Text(
                  'The following groups have ties that affect qualification:',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                ),
                const SizedBox(height: 12),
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
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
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
    return TeamTournamentTeamsTab(
      teams: _tournament.teams,
      onTeamTap: _openTeamDetail,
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
                // Update team in teams list
                final teamIndex = _tournament.teams.indexWhere(
                  (t) => t.teamId == team.teamId,
                );
                if (teamIndex != -1) {
                  _tournament.teams[teamIndex] = updatedTeam;
                }

                // Update team in all matches (rounds for round robin)
                if (_tournament.rounds != null) {
                  for (var round in _tournament.rounds!) {
                    for (int i = 0; i < round.matches.length; i++) {
                      final match = round.matches[i];

                      // Update teamHome if it matches
                      if (match.teamHome.teamId == updatedTeam.teamId) {
                        round.matches[i] = match.copyWith(
                          teamHome: updatedTeam,
                        );
                      }

                      // Update teamAway if it matches
                      if (match.teamAway?.teamId == updatedTeam.teamId) {
                        round.matches[i] = round.matches[i].copyWith(
                          teamAway: updatedTeam,
                        );
                      }
                    }
                  }
                }

                // Update team in all matches (stages for knockout)
                if (_tournament.stages != null) {
                  for (var stage in _tournament.stages!) {
                    for (int i = 0; i < stage.matches.length; i++) {
                      final match = stage.matches[i];

                      // Update teamHome if it matches
                      if (match.teamHome.teamId == updatedTeam.teamId) {
                        stage.matches[i] = match.copyWith(
                          teamHome: updatedTeam,
                        );
                      }

                      // Update teamAway if it matches
                      if (match.teamAway?.teamId == updatedTeam.teamId) {
                        stage.matches[i] = stage.matches[i].copyWith(
                          teamAway: updatedTeam,
                        );
                      }
                    }
                  }
                }

                // Update team in all matches (groups for group+knockout)
                if (_tournament.groups != null) {
                  for (var group in _tournament.groups!) {
                    if (group.rounds != null) {
                      for (var round in group.rounds!) {
                        for (int i = 0; i < round.matches.length; i++) {
                          final match = round.matches[i];

                          // Update teamHome if it matches
                          if (match.teamHome.teamId == updatedTeam.teamId) {
                            round.matches[i] = match.copyWith(
                              teamHome: updatedTeam,
                            );
                          }

                          // Update teamAway if it matches
                          if (match.teamAway?.teamId == updatedTeam.teamId) {
                            round.matches[i] = round.matches[i].copyWith(
                              teamAway: updatedTeam,
                            );
                          }
                        }
                      }
                    }
                  }
                }

                // Create updated tournament
                final updatedTournament = _tournament.copyWith(
                  teams: List.from(_tournament.teams),
                  rounds:
                      _tournament.rounds != null
                          ? List.from(_tournament.rounds!)
                          : null,
                  stages:
                      _tournament.stages != null
                          ? List.from(_tournament.stages!)
                          : null,
                  groups:
                      _tournament.groups != null
                          ? List.from(_tournament.groups!)
                          : null,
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
    // TODO: Implement refresh logic
    await Future.delayed(const Duration(seconds: 1));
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
                const Text(
                  'Share Tournament',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Tournament Code
            const Text(
              'Tournament Code',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.surfaceDark,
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
              const Text(
                'Editor Password',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceDark,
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
                        ? const Text(
                          'No password set',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppTheme.textSecondary,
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
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textPrimary,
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
                    color: AppTheme.textLight,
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
