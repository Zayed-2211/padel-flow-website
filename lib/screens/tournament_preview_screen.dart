import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../models/team_tournament_models.dart';
import '../services/tournament_edit_service.dart';
import '../services/team_tournament_storage.dart';
import '../services/round_robin_generator.dart';
import '../services/knockout_generator.dart';
import '../services/group_knockout_generator.dart';
import '../services/group_distribution_service.dart';
import '../widgets/preview/rounds_preview_widget.dart';
import '../widgets/preview/bracket_preview_widget.dart';
import '../widgets/preview/groups_preview_widget.dart';
import '../widgets/preview/reorderable_team_list.dart';
import 'team_tournament_screen.dart';
import 'live_team_tournament_screen.dart';

/// Preview screen for tournaments in DRAFT mode
/// Shows bracket/rounds preview and allows starting the tournament
class TournamentPreviewScreen extends StatefulWidget {
  final TeamTournamentState tournament;
  final bool isOnline;
  final String? tournamentCode;

  const TournamentPreviewScreen({
    super.key,
    required this.tournament,
    this.isOnline = false,
    this.tournamentCode,
  });

  @override
  State<TournamentPreviewScreen> createState() =>
      _TournamentPreviewScreenState();
}

class _TournamentPreviewScreenState extends State<TournamentPreviewScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late TeamTournamentState _tournament;
  bool _isStarting = false;
  bool _isRegenerating = false;

  @override
  void initState() {
    super.initState();
    _tournament = widget.tournament;
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _showBackConfirmation();
      },
      child: Scaffold(
        backgroundColor: AppTheme.getBackground(context),
        appBar: _buildAppBar(),
        body: Column(
          children: [
            // Tab bar
            _buildTabBar(),
            // Tab content
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [_buildMatchesTab(), _buildTeamsTab()],
              ),
            ),
            // Start button
            _buildStartButton(),
          ],
        ),
      ),
    );
  }

  void _showBackConfirmation() {
    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: AppTheme.getCard(ctx),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Row(
              children: [
                Icon(Icons.warning_amber, color: AppTheme.warningAmber),
                SizedBox(width: 12),
                Text(
                  'Discard Draft?',
                  style: TextStyle(color: Colors.white, fontSize: 18),
                ),
              ],
            ),
            content: Text(
              'Going back will discard this tournament draft. You can always create a new one.',
              style: TextStyle(
                color: AppTheme.getTextSecondary(ctx),
                fontSize: 14,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('Stay'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx); // Close dialog
                  Navigator.pop(context); // Go back to setup
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.errorRed,
                  foregroundColor: Colors.white,
                ),
                child: Text('Discard'),
              ),
            ],
          ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppTheme.getCard(context),
      elevation: 0,
      leading: IconButton(
        icon: Icon(Icons.arrow_back, color: Colors.white),
        onPressed: _showBackConfirmation,
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _tournament.tournamentName,
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            margin: EdgeInsets.only(top: 2),
            decoration: BoxDecoration(
              color: AppTheme.warningAmber.withAlpha(50),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              'DRAFT',
              style: TextStyle(
                color: AppTheme.warningAmber,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      actions: [
        // Settings button removed as it was non-functional
      ],
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: AppTheme.getCard(context),
      child: TabBar(
        controller: _tabController,
        indicatorColor: AppTheme.primaryTeal,
        indicatorWeight: 3,
        labelColor: AppTheme.primaryTeal,
        unselectedLabelColor: AppTheme.getTextSecondary(context),
        tabs: [
          Tab(icon: Icon(_getMatchesIcon()), text: _getMatchesTabLabel()),
          Tab(icon: Icon(Icons.people), text: 'Teams'),
        ],
      ),
    );
  }

  IconData _getMatchesIcon() {
    switch (_tournament.tournamentType) {
      case TeamTournamentType.roundRobin:
        return Icons.sports_score;
      case TeamTournamentType.knockout:
        return Icons.account_tree;
      case TeamTournamentType.groupKnockout:
        return Icons.group_work;
    }
  }

  String _getMatchesTabLabel() {
    switch (_tournament.tournamentType) {
      case TeamTournamentType.roundRobin:
        return 'Rounds';
      case TeamTournamentType.knockout:
        return 'Bracket';
      case TeamTournamentType.groupKnockout:
        return 'Groups';
    }
  }

  Widget _buildMatchesTab() {
    switch (_tournament.tournamentType) {
      case TeamTournamentType.roundRobin:
        return RoundsPreviewWidget(rounds: _tournament.rounds ?? []);
      case TeamTournamentType.knockout:
        return BracketPreviewWidget(stages: _tournament.stages ?? []);
      case TeamTournamentType.groupKnockout:
        return GroupsPreviewWidget(
          groups: _tournament.groups ?? [],
          teamsAdvancePerGroup: _tournament.teamsAdvancePerGroup,
        );
    }
  }

  Widget _buildTeamsTab() {
    return Stack(
      children: [
        ReorderableTeamList(
          teams: _tournament.teams,
          enabled: _tournament.tournamentStatus.isDraft && !_isRegenerating,
          onReorder: _onTeamsReordered,
        ),
        // Loading overlay when regenerating
        if (_isRegenerating)
          Container(
            color: Colors.black.withAlpha(100),
            child: Center(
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
      ],
    );
  }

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
      await TeamTournamentStorage().saveActiveTournament(regenerated);
      await TeamTournamentStorage().saveToHistory(regenerated);

      if (mounted) {
        setState(() {
          _tournament = regenerated;
          _isRegenerating = false;
        });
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

  /// Preserve round schedules and apply to new matches
  List<Round>? _preserveRoundSchedules(
    List<Round>? newRounds,
    List<Round>? oldRounds,
  ) {
    if (newRounds == null) return null;
    if (oldRounds == null || oldRounds.isEmpty) return newRounds;

    return newRounds.asMap().entries.map((entry) {
      final index = entry.key;
      final newRound = entry.value;

      if (index < oldRounds.length) {
        final oldRound = oldRounds[index];
        final updatedMatches =
            newRound.matches.map((match) {
              return match.copyWith(
                scheduledDate: oldRound.scheduledDate,
                scheduledTime: oldRound.scheduledTime,
              );
            }).toList();

        return newRound.copyWith(
          scheduledDate: oldRound.scheduledDate,
          scheduledTime: oldRound.scheduledTime,
          matches: updatedMatches,
        );
      }
      return newRound;
    }).toList();
  }

  /// Preserve group schedules and apply to new rounds/matches
  List<Group>? _preserveGroupSchedules(
    List<Group>? newGroups,
    List<Group>? oldGroups,
  ) {
    if (newGroups == null) return null;
    if (oldGroups == null || oldGroups.isEmpty) return newGroups;

    return newGroups.asMap().entries.map((entry) {
      final index = entry.key;
      final newGroup = entry.value;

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
        final updatedRounds = _preserveRoundSchedules(
          newGroup.rounds,
          oldGroup.rounds,
        );

        return newGroup.copyWith(
          scheduledDate: oldGroup.scheduledDate,
          scheduledTime: oldGroup.scheduledTime,
          rounds: updatedRounds ?? newGroup.rounds,
        );
      }
      return newGroup;
    }).toList();
  }

  /// Preserve stage schedules and apply to new matches
  List<Stage>? _preserveStageSchedules(
    List<Stage>? newStages,
    List<Stage>? oldStages,
  ) {
    if (newStages == null) return null;
    if (oldStages == null || oldStages.isEmpty) return newStages;

    return newStages.asMap().entries.map((entry) {
      final index = entry.key;
      final newStage = entry.value;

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
        final updatedMatches =
            newStage.matches.map((match) {
              return match.copyWith(
                scheduledDate: oldStage!.scheduledDate,
                scheduledTime: oldStage.scheduledTime,
              );
            }).toList();

        return newStage.copyWith(
          scheduledDate: oldStage.scheduledDate,
          scheduledTime: oldStage.scheduledTime,
          matches: updatedMatches,
        );
      }
      return newStage;
    }).toList();
  }

  Widget _buildStartButton() {
    final canStart = TournamentEditService.canStartTournament(_tournament);
    final error = TournamentEditService.getStartTournamentError(_tournament);

    return Container(
      padding: EdgeInsets.all(AppTheme.spacingMedium),
      decoration: BoxDecoration(
        color: AppTheme.getCard(context),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(30),
            blurRadius: 10,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!canStart && error != null)
              Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  error,
                  style: TextStyle(color: AppTheme.errorRed, fontSize: 12),
                ),
              ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed:
                    canStart && !_isStarting ? _showStartConfirmation : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.successGreen,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  disabledBackgroundColor: AppTheme.textSecondary.withAlpha(50),
                ),
                icon:
                    _isStarting
                        ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                        : Icon(Icons.play_arrow, size: 22),
                label: Text(
                  _isStarting ? 'Starting...' : 'Start Tournament',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showStartConfirmation() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.getCard(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Icon(Icons.play_circle_outline, color: AppTheme.successGreen),
                SizedBox(width: 12),
                Text(
                  'Start Tournament?',
                  style: TextStyle(color: Colors.white, fontSize: 18),
                ),
              ],
            ),
            content: Text(
              'Once started, you cannot add or remove teams. You can still swap teams that haven\'t played yet.',
              style: TextStyle(
                color: AppTheme.getTextSecondary(context),
                fontSize: 14,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  _startTournament();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.successGreen,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Start'),
              ),
            ],
          ),
    );
  }

  Future<void> _startTournament() async {
    setState(() => _isStarting = true);

    try {
      // Update tournament status
      final startedTournament = TournamentEditService.startTournament(
        _tournament,
      );

      // Save updated tournament
      await TeamTournamentStorage().saveActiveTournament(startedTournament);
      await TeamTournamentStorage().saveToHistory(startedTournament);

      if (!mounted) return;

      // Navigate to tournament screen
      if (widget.isOnline && widget.tournamentCode != null) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder:
                (context) => LiveTeamTournamentScreen(
                  tournamentCode: widget.tournamentCode!,
                  userRole: 'Admin',
                  isCreator: true,
                ),
          ),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder:
                (context) => TeamTournamentScreen(
                  tournament: startedTournament,
                  isOffline: true,
                  userRole: 'Admin',
                ),
          ),
        );
      }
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
}
