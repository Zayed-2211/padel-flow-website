import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/team_tournament_models.dart';
import '../app_theme.dart';
import '../services/standings_calculator.dart';
import '../services/team_tournament_storage.dart';
import '../widgets/match_card_widget.dart';
import '../widgets/round_card_widget.dart';
import 'team_match_detail_screen.dart';
import 'round_detail_screen.dart';
import 'team_detail_screen.dart';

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

  @override
  void initState() {
    super.initState();
    _tournament = widget.tournament;

    // Determine number of tabs based on tournament type
    int tabCount = _getTabCount();
    _tabController = TabController(length: tabCount, vsync: this);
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
        return 3; // Matches, Standings, Teams
      case TeamTournamentType.knockout:
        return 3; // Matches, Bracket, Teams
      case TeamTournamentType.groupKnockout:
        return 4; // Matches, Standings, Bracket, Teams
    }
  }

  List<Widget> _getTabs() {
    List<Widget> tabs = [];

    // For Round Robin, use "Rounds" tab, otherwise "Matches"
    if (_tournament.tournamentType == TeamTournamentType.roundRobin) {
      tabs.add(const Tab(icon: Icon(Icons.view_list), text: 'Rounds'));
    } else {
      tabs.add(const Tab(icon: Icon(Icons.sports_tennis), text: 'Matches'));
    }

    if (_tournament.tournamentType == TeamTournamentType.roundRobin ||
        _tournament.tournamentType == TeamTournamentType.groupKnockout) {
      tabs.add(const Tab(icon: Icon(Icons.leaderboard), text: 'Standings'));
    }

    if (_tournament.tournamentType == TeamTournamentType.knockout ||
        _tournament.tournamentType == TeamTournamentType.groupKnockout) {
      tabs.add(const Tab(icon: Icon(Icons.account_tree), text: 'Bracket'));
    }

    tabs.add(const Tab(icon: Icon(Icons.groups), text: 'Teams'));

    return tabs;
  }

  List<Widget> _getTabViews() {
    List<Widget> views = [];

    // For Round Robin, use rounds view, otherwise matches view
    if (_tournament.tournamentType == TeamTournamentType.roundRobin) {
      views.add(_buildRoundsTab());
    } else {
      views.add(_buildMatchesTab());
    }

    if (_tournament.tournamentType == TeamTournamentType.roundRobin ||
        _tournament.tournamentType == TeamTournamentType.groupKnockout) {
      views.add(_buildStandingsTab());
    }

    if (_tournament.tournamentType == TeamTournamentType.knockout ||
        _tournament.tournamentType == TeamTournamentType.groupKnockout) {
      views.add(_buildBracketTab());
    }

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
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primaryTeal,
          labelColor: AppTheme.primaryTeal,
          unselectedLabelColor: AppTheme.textSecondary,
          tabs: _getTabs(),
        ),
      ),
      body: TabBarView(controller: _tabController, children: _getTabViews()),
    );
  }

  // ==================== ROUNDS TAB ====================
  Widget _buildRoundsTab() {
    if (_tournament.rounds == null || _tournament.rounds!.isEmpty) {
      return _buildEmptyState('No rounds available');
    }

    return RefreshIndicator(
      onRefresh: _refreshTournament,
      color: AppTheme.primaryTeal,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: _tournament.rounds!.length,
        itemBuilder: (context, index) {
          final round = _tournament.rounds![index];
          return RoundCardWidget(
            round: round,
            onTap: () => _openRoundDetail(round),
          );
        },
      ),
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
              canEdit:
                  widget.userRole == 'Admin' || widget.userRole == 'Editor',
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
    return RefreshIndicator(
      onRefresh: _refreshTournament,
      color: AppTheme.primaryTeal,
      child: _buildMatchesList(),
    );
  }

  Widget _buildMatchesList() {
    List<Widget> matchSections = [];

    if (_tournament.tournamentType == TeamTournamentType.roundRobin) {
      // Group by rounds
      if (_tournament.rounds != null && _tournament.rounds!.isNotEmpty) {
        for (var round in _tournament.rounds!) {
          matchSections.add(_buildRoundSection(round));
        }
      } else {
        matchSections.add(_buildEmptyState('No matches scheduled yet'));
      }
    } else if (_tournament.tournamentType == TeamTournamentType.knockout) {
      // Group by stages
      if (_tournament.stages != null && _tournament.stages!.isNotEmpty) {
        for (var stage in _tournament.stages!) {
          matchSections.add(_buildStageSection(stage));
        }
      } else {
        matchSections.add(_buildEmptyState('No matches scheduled yet'));
      }
    } else if (_tournament.tournamentType == TeamTournamentType.groupKnockout) {
      // Show groups first, then knockout stages
      if (_tournament.groups != null && _tournament.groups!.isNotEmpty) {
        for (var group in _tournament.groups!) {
          matchSections.add(_buildGroupSection(group));
        }
      }
      if (_tournament.stages != null && _tournament.stages!.isNotEmpty) {
        matchSections.add(
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'KNOCKOUT STAGE',
              style: AppTheme.titleText.copyWith(
                color: AppTheme.primaryTeal,
                fontSize: 18,
              ),
            ),
          ),
        );
        for (var stage in _tournament.stages!) {
          matchSections.add(_buildStageSection(stage));
        }
      }
    }

    if (matchSections.isEmpty) {
      return _buildEmptyState('No matches available');
    }

    return ListView(padding: const EdgeInsets.all(16), children: matchSections);
  }

  Widget _buildRoundSection(Round round) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primaryTeal.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.primaryTeal),
                ),
                child: Text(
                  'Round ${round.roundNumber}',
                  style: AppTheme.bodyText.copyWith(
                    color: AppTheme.primaryTeal,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${_getCompletedMatchesCount(round.matches)} / ${round.matches.length} completed',
                style: AppTheme.smallText.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
        ...round.matches
            .map(
              (match) => MatchCardWidget(
                match: match,
                canEdit:
                    widget.userRole == 'Admin' || widget.userRole == 'Editor',
                onTap: () => _openMatchDetail(match),
              ),
            )
            .toList(),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildStageSection(Stage stage) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.orange),
                ),
                child: Text(
                  stage.stageName,
                  style: AppTheme.bodyText.copyWith(
                    color: Colors.orange,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${_getCompletedMatchesCount(stage.matches)} / ${stage.matches.length} completed',
                style: AppTheme.smallText.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
        ...stage.matches
            .map(
              (match) => MatchCardWidget(
                match: match,
                canEdit:
                    widget.userRole == 'Admin' || widget.userRole == 'Editor',
                onTap: () => _openMatchDetail(match),
              ),
            )
            .toList(),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildGroupSection(Group group) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.purple.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.purple),
            ),
            child: Text(
              group.groupName,
              style: AppTheme.bodyText.copyWith(
                color: Colors.purple,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        if (group.rounds != null)
          ...group.rounds!
              .expand((round) => round.matches)
              .map(
                (match) => MatchCardWidget(
                  match: match,
                  canEdit:
                      widget.userRole == 'Admin' || widget.userRole == 'Editor',
                  onTap: () => _openMatchDetail(match),
                ),
              )
              .toList(),
        const SizedBox(height: 16),
      ],
    );
  }

  int _getCompletedMatchesCount(List<TeamMatch> matches) {
    return matches.where((m) => m.status == MatchStatus.completed).length;
  }

  Widget _buildEmptyState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.sports_tennis,
              size: 64,
              color: AppTheme.textSecondary.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: AppTheme.bodyText.copyWith(color: AppTheme.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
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
              canEdit:
                  widget.userRole == 'Admin' || widget.userRole == 'Editor',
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
  Widget _buildStandingsTab() {
    return RefreshIndicator(
      onRefresh: _refreshTournament,
      color: AppTheme.primaryTeal,
      child: _buildStandingsContent(),
    );
  }

  Widget _buildStandingsContent() {
    if (_tournament.tournamentType == TeamTournamentType.roundRobin) {
      // Single standings table
      return _buildSingleStandingsTable();
    } else if (_tournament.tournamentType == TeamTournamentType.groupKnockout) {
      // Multiple standings tables (one per group)
      return _buildGroupStandingsTabs();
    }

    return _buildEmptyState('Standings not available for this tournament type');
  }

  Widget _buildSingleStandingsTable() {
    // Calculate standings
    List<TeamMatch> allMatches = [];
    if (_tournament.rounds != null) {
      for (var round in _tournament.rounds!) {
        allMatches.addAll(round.matches);
      }
    }

    final standings = StandingsCalculator.calculateStandings(
      _tournament.teams,
      allMatches,
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [_buildStandingsTable(standings, 'Overall Standings')],
    );
  }

  Widget _buildGroupStandingsTabs() {
    if (_tournament.groups == null || _tournament.groups!.isEmpty) {
      return _buildEmptyState('No group standings available');
    }

    return DefaultTabController(
      length: _tournament.groups!.length,
      child: Column(
        children: [
          TabBar(
            isScrollable: true,
            indicatorColor: AppTheme.primaryTeal,
            labelColor: AppTheme.primaryTeal,
            unselectedLabelColor: AppTheme.textSecondary,
            tabs:
                _tournament.groups!.map((group) {
                  return Tab(text: group.groupName);
                }).toList(),
          ),
          Expanded(
            child: TabBarView(
              children:
                  _tournament.groups!.map((group) {
                    return _buildGroupStandingsView(group);
                  }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupStandingsView(Group group) {
    // Calculate standings for this group
    List<TeamMatch> groupMatches = [];
    if (group.rounds != null) {
      for (var round in group.rounds!) {
        groupMatches.addAll(round.matches);
      }
    }

    final standings = StandingsCalculator.calculateStandings(
      group.teams,
      groupMatches,
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [_buildStandingsTable(standings, group.groupName)],
    );
  }

  Widget _buildStandingsTable(List<Standing> standings, String title) {
    // Check if any team has cancelled matches
    final hasCancelledMatches = standings.any((s) => s.matchesCancelled > 0);

    // Build columns dynamically
    final columns = <DataColumn>[
      const DataColumn(
        label: Text(
          '#',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const DataColumn(
        label: Text(
          'Team',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const DataColumn(
        label: Text(
          'Pts',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const DataColumn(
        label: Text(
          'MP',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const DataColumn(
        label: Text(
          'W',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const DataColumn(
        label: Text(
          'D',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const DataColumn(
        label: Text(
          'L',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      if (hasCancelledMatches)
        const DataColumn(
          label: Text(
            'C',
            style: TextStyle(
              color: AppTheme.textLight,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      const DataColumn(
        label: Text(
          'GW',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const DataColumn(
        label: Text(
          'GL',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const DataColumn(
        label: Text(
          'GD',
          style: TextStyle(
            color: AppTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    ];

    return Card(
      color: AppTheme.cardDark,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTheme.titleText.copyWith(
                color: AppTheme.textLight,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: MaterialStateProperty.all(
                  AppTheme.primaryTeal.withOpacity(0.2),
                ),
                dataRowColor: MaterialStateProperty.all(AppTheme.surfaceDark),
                columns: columns,
                rows:
                    standings.map((standing) {
                      final cells = <DataCell>[
                        DataCell(
                          Text(
                            '${standing.rank}',
                            style: const TextStyle(color: AppTheme.textLight),
                          ),
                        ),
                        DataCell(
                          Text(
                            standing.teamName,
                            style: const TextStyle(color: AppTheme.textLight),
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
                            '${standing.matchesPlayed}',
                            style: const TextStyle(color: AppTheme.textLight),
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
                            style: const TextStyle(color: Colors.orange),
                          ),
                        ),
                        DataCell(
                          Text(
                            '${standing.matchesLost}',
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                        if (hasCancelledMatches)
                          DataCell(
                            Text(
                              '${standing.matchesCancelled}',
                              style: const TextStyle(color: Colors.grey),
                            ),
                          ),
                        DataCell(
                          Text(
                            '${standing.gamesWon}',
                            style: const TextStyle(color: AppTheme.textLight),
                          ),
                        ),
                        DataCell(
                          Text(
                            '${standing.gamesLost}',
                            style: const TextStyle(color: AppTheme.textLight),
                          ),
                        ),
                        DataCell(
                          Text(
                            '${standing.goalDifference}',
                            style: const TextStyle(color: AppTheme.textLight),
                          ),
                        ),
                      ];

                      return DataRow(cells: cells);
                    }).toList(),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Pts: Points, MP: Matches Played, W: Wins, D: Draws, L: Losses${hasCancelledMatches ? ', C: Cancelled' : ''}\nGW: Games Won, GL: Games Lost, GD: Goal Difference',
              style: AppTheme.smallText.copyWith(
                color: AppTheme.textSecondary,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== BRACKET TAB ====================
  Widget _buildBracketTab() {
    return RefreshIndicator(
      onRefresh: _refreshTournament,
      color: AppTheme.primaryTeal,
      child: _buildBracketContent(),
    );
  }

  Widget _buildBracketContent() {
    if (_tournament.stages == null || _tournament.stages!.isEmpty) {
      return _buildEmptyState('Bracket not available yet');
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: _buildBracketVisualization(),
      ),
    );
  }

  Widget _buildBracketVisualization() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tournament Bracket',
          style: AppTheme.titleText.copyWith(
            color: AppTheme.textLight,
            fontSize: 20,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children:
              _tournament.stages!.map((stage) {
                return Padding(
                  padding: const EdgeInsets.only(right: 32),
                  child: _buildBracketStage(stage),
                );
              }).toList(),
        ),
      ],
    );
  }

  Widget _buildBracketStage(Stage stage) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.orange.withOpacity(0.2),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.orange),
          ),
          child: Text(
            stage.stageName,
            style: AppTheme.bodyText.copyWith(
              color: Colors.orange,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 16),
        ...stage.matches.map((match) => _buildBracketMatch(match)).toList(),
      ],
    );
  }

  Widget _buildBracketMatch(TeamMatch match) {
    return Container(
      width: 200,
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color:
              match.status == MatchStatus.completed
                  ? Colors.green
                  : AppTheme.textSecondary.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildBracketTeam(
            match.teamHome.teamName,
            match.result?.setsWonHome,
            match.status == MatchStatus.completed &&
                match.result?.winner == 'home',
          ),
          const Divider(color: AppTheme.textSecondary, height: 16),
          if (match.teamAway != null && !match.isBye)
            _buildBracketTeam(
              match.teamAway!.teamName,
              match.result?.setsWonAway,
              match.status == MatchStatus.completed &&
                  match.result?.winner == 'away',
            )
          else
            _buildBracketTeam('TBD', null, false),
        ],
      ),
    );
  }

  Widget _buildBracketTeam(String teamName, int? sets, bool isWinner) {
    return Row(
      children: [
        Expanded(
          child: Text(
            teamName,
            style: AppTheme.bodyText.copyWith(
              color: isWinner ? AppTheme.primaryTeal : AppTheme.textLight,
              fontWeight: isWinner ? FontWeight.bold : FontWeight.normal,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (sets != null)
          Text(
            '$sets',
            style: AppTheme.bodyText.copyWith(
              color: isWinner ? AppTheme.primaryTeal : AppTheme.textLight,
              fontWeight: FontWeight.bold,
            ),
          ),
      ],
    );
  }

  Widget _buildTeamsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'All Teams (${_tournament.teams.length})',
          style: AppTheme.titleText.copyWith(
            color: AppTheme.textLight,
            fontSize: 20,
          ),
        ),
        const SizedBox(height: 16),
        ..._tournament.teams
            .map(
              (team) => Card(
                color: AppTheme.cardDark,
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  title: Text(
                    team.teamName,
                    style: AppTheme.bodyText.copyWith(
                      color: AppTheme.textLight,
                    ),
                  ),
                  subtitle: Text(
                    '${team.player1} & ${team.player2}',
                    style: AppTheme.smallText.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.arrow_forward_ios,
                    color: AppTheme.textSecondary,
                    size: 16,
                  ),
                  onTap: () => _openTeamDetail(team),
                ),
              ),
            )
            .toList(),
      ],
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
                setState(() {
                  // Update team in teams list
                  final teamIndex = _tournament.teams.indexWhere(
                    (t) => t.teamId == team.teamId,
                  );
                  if (teamIndex != -1) {
                    _tournament.teams[teamIndex] = updatedTeam;
                  }

                  // Update team in all matches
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

                  // TODO: Save to database/storage
                });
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
            isAdminOrEditor:
                widget.userRole == 'Admin' || widget.userRole == 'Editor',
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
