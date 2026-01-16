import 'package:flutter/material.dart';
import '../models/team_tournament_models.dart';
import '../services/standings_calculator.dart';
import '../services/tournament_edit_service.dart';
import '../app_theme.dart';

/// Screen for viewing and editing match details
class TeamMatchDetailScreen extends StatefulWidget {
  final TeamMatch match;
  final TeamTournamentState tournament;
  final bool canEdit;
  final Function(TeamMatch, TeamTournamentState)? onMatchUpdated;

  const TeamMatchDetailScreen({
    Key? key,
    required this.match,
    required this.tournament,
    this.canEdit = false,
    this.onMatchUpdated,
  }) : super(key: key);

  @override
  State<TeamMatchDetailScreen> createState() => _TeamMatchDetailScreenState();
}

class _TeamMatchDetailScreenState extends State<TeamMatchDetailScreen> {
  late TeamMatch _match;
  late List<SetResult> _sets;
  bool _isEditing = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _match = widget.match;
    _initializeSets();
  }

  @override
  void didUpdateWidget(TeamMatchDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Update local state when widget receives new match data from parent
    // Use hasSameData for efficient comparison to prevent unnecessary rebuilds
    if (!widget.match.hasSameData(oldWidget.match)) {
      setState(() {
        _match = widget.match;
        _initializeSets();
      });
    }
  }

  void _initializeSets() {
    if (_match.result != null && _match.result!.sets.isNotEmpty) {
      _sets = List.from(_match.result!.sets);
    } else {
      _sets = List.generate(
        widget.tournament.setsPerMatch,
        (index) => SetResult(setNumber: index + 1, gamesHome: 0, gamesAway: 0),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.getBackground(context),
      appBar: AppBar(
        title: Text(_getMatchTitle()),
        backgroundColor: AppTheme.primaryTeal,
        actions: [
          if (widget.canEdit &&
              !_match.isBye &&
              _match.teamAway != null &&
              _match.status != MatchStatus.completed) ...[
            IconButton(
              icon: Icon(_isEditing ? Icons.close : Icons.edit),
              onPressed: () {
                setState(() {
                  _isEditing = !_isEditing;
                  if (!_isEditing) _initializeSets();
                });
              },
              tooltip: _isEditing ? 'Cancel' : 'Edit Score',
            ),
            if (!_isEditing)
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert),
                onSelected: (value) {
                  if (value == 'walkover') _showWalkoverDialog();
                },
                itemBuilder:
                    (context) => [
                      const PopupMenuItem(
                        value: 'walkover',
                        child: Row(
                          children: [
                            Icon(Icons.flag, color: AppTheme.warningAmber),
                            SizedBox(width: 8),
                            Text('Set Walkover'),
                          ],
                        ),
                      ),
                    ],
              ),
          ],
        ],
      ),
      body:
          _match.isBye
              ? _buildByeView()
              : _match.teamAway == null
              ? _buildPendingView()
              : _buildMatchView(),
    );
  }

  String _getMatchTitle() {
    if (_match.roundNumber != null) {
      return 'Round ${_match.roundNumber}';
    } else if (_match.stage != null) {
      return _match.stage!;
    } else if (_match.groupName != null) {
      return '${_match.groupName} Match';
    }
    return 'Match ${_match.matchId}';
  }

  Widget _buildByeView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.event_busy,
            size: 80,
            color: AppTheme.getTextSecondary(context),
          ),
          const SizedBox(height: 16),
          Text(
            'BYE',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: AppTheme.textLight,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${_match.teamHome.teamName} advances automatically',
            style: TextStyle(
              fontSize: 16,
              color: AppTheme.getTextSecondary(context),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildPendingView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.hourglass_empty,
            size: 80,
            color: AppTheme.warningAmber,
          ),
          const SizedBox(height: 16),
          Text(
            'Match Pending',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.textLight,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Waiting for previous matches to complete',
            style: TextStyle(
              fontSize: 16,
              color: AppTheme.getTextSecondary(context),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildMatchView() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildMatchHeader(),
            const SizedBox(height: 24),
            _buildTeamsSection(),
            const SizedBox(height: 24),
            _buildSetsSection(),
            if (_isEditing) ...[const SizedBox(height: 24), _buildSaveButton()],
            if (_match.result != null && !_isEditing) ...[
              const SizedBox(height: 24),
              _buildMatchStats(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMatchHeader() {
    return Card(
      color: AppTheme.getCard(context),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildStatusBadge(),
            if (_match.result != null)
              Text(
                '${_match.result!.setsWonHome} - ${_match.result!.setsWonAway}',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.getTextPrimary(context),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge() {
    Color badgeColor;
    String statusText;

    switch (_match.status) {
      case MatchStatus.tbd:
        badgeColor = AppTheme.textSecondary;
        statusText = 'TBD';
        break;
      case MatchStatus.scheduled:
        badgeColor = AppTheme.infoBlue;
        statusText = 'SCHEDULED';
        break;
      case MatchStatus.playingNow:
        badgeColor = AppTheme.warningAmber;
        statusText = 'PLAYING NOW';
        break;
      case MatchStatus.finished:
        badgeColor = AppTheme.successGreen;
        statusText = 'FINISHED';
        break;
      case MatchStatus.cancelled:
        badgeColor = AppTheme.errorRed;
        statusText = 'CANCELLED';
        break;
      case MatchStatus.pending:
        badgeColor = AppTheme.textSecondary;
        statusText = 'PENDING';
        break;
      case MatchStatus.inProgress:
        badgeColor = AppTheme.warningAmber;
        statusText = 'IN PROGRESS';
        break;
      case MatchStatus.completed:
        badgeColor = AppTheme.successGreen;
        statusText = 'COMPLETED';
        break;
      case MatchStatus.walkover:
        badgeColor = AppTheme.warningAmber;
        statusText = 'W.O.';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: badgeColor),
      ),
      child: Text(
        statusText,
        style: TextStyle(
          color: badgeColor,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildTeamsSection() {
    final isHomeWinner = _match.result?.winner == 'home';
    final isAwayWinner = _match.result?.winner == 'away';

    return Row(
      children: [
        Expanded(child: _buildTeamCard(_match.teamHome, isHomeWinner, 'HOME')),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 8.0),
          child: Text(
            'VS',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.getTextSecondary(context),
            ),
          ),
        ),
        Expanded(child: _buildTeamCard(_match.teamAway!, isAwayWinner, 'AWAY')),
      ],
    );
  }

  Widget _buildTeamCard(Team team, bool isWinner, String label) {
    return Card(
      color:
          isWinner
              ? AppTheme.primaryTeal.withValues(alpha: 0.2)
              : AppTheme.getCard(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isWinner ? AppTheme.primaryTeal : Colors.transparent,
          width: 2,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.getTextSecondary(context),
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            if (isWinner)
              Icon(
                Icons.emoji_events,
                color: AppTheme.getTextPrimary(context),
                size: 24,
              ),
            Text(
              team.teamName,
              style: TextStyle(
                fontSize: 18,
                fontWeight: isWinner ? FontWeight.bold : FontWeight.normal,
                color: AppTheme.textLight,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              team.player1DisplayName,
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.getTextSecondary(context),
              ),
              textAlign: TextAlign.center,
            ),
            Text(
              team.player2,
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.getTextSecondary(context),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSetsSection() {
    return Card(
      color: AppTheme.getCard(context),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sets',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.textLight,
              ),
            ),
            const SizedBox(height: 16),
            ..._sets
                .asMap()
                .entries
                .map((entry) => _buildSetRow(entry.key, entry.value))
                .toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildSetRow(int index, SetResult set) {
    final isHomeWinner = set.gamesHome > set.gamesAway;
    final isAwayWinner = set.gamesAway > set.gamesHome;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Set ${set.setNumber}',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.getTextPrimary(context),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildGameScore(
                  set.gamesHome,
                  isHomeWinner,
                  true,
                  index,
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0),
                child: Text(
                  '-',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.getTextSecondary(context),
                  ),
                ),
              ),
              Expanded(
                child: _buildGameScore(
                  set.gamesAway,
                  isAwayWinner,
                  false,
                  index,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGameScore(int games, bool isWinner, bool isHome, int setIndex) {
    if (_isEditing) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            icon: Icon(Icons.remove_circle_outline),
            color: AppTheme.getTextPrimary(context),
            onPressed:
                games > 0
                    ? () {
                      setState(() {
                        if (isHome) {
                          _sets[setIndex] = SetResult(
                            setNumber: _sets[setIndex].setNumber,
                            gamesHome: games - 1,
                            gamesAway: _sets[setIndex].gamesAway,
                          );
                        } else {
                          _sets[setIndex] = SetResult(
                            setNumber: _sets[setIndex].setNumber,
                            gamesHome: _sets[setIndex].gamesHome,
                            gamesAway: games - 1,
                          );
                        }
                      });
                    }
                    : null,
          ),
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color:
                  isWinner
                      ? AppTheme.primaryTeal.withValues(alpha: 0.2)
                      : Colors.grey.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isWinner ? AppTheme.primaryTeal : Colors.grey,
                width: 2,
              ),
            ),
            child: Center(
              child: Text(
                games.toString(),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color:
                      isWinner
                          ? AppTheme.getTextPrimary(context)
                          : AppTheme.textLight,
                ),
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.add_circle_outline),
            color: AppTheme.getTextPrimary(context),
            onPressed: () {
              setState(() {
                if (isHome) {
                  _sets[setIndex] = SetResult(
                    setNumber: _sets[setIndex].setNumber,
                    gamesHome: games + 1,
                    gamesAway: _sets[setIndex].gamesAway,
                  );
                } else {
                  _sets[setIndex] = SetResult(
                    setNumber: _sets[setIndex].setNumber,
                    gamesHome: _sets[setIndex].gamesHome,
                    gamesAway: games + 1,
                  );
                }
              });
            },
          ),
        ],
      );
    } else {
      return Container(
        height: 60,
        decoration: BoxDecoration(
          color:
              isWinner
                  ? AppTheme.primaryTeal.withValues(alpha: 0.2)
                  : Colors.grey.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isWinner ? AppTheme.primaryTeal : Colors.grey,
            width: 2,
          ),
        ),
        child: Center(
          child: Text(
            games.toString(),
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color:
                  isWinner
                      ? AppTheme.getTextPrimary(context)
                      : AppTheme.textLight,
            ),
          ),
        ),
      );
    }
  }

  Widget _buildSaveButton() {
    return ElevatedButton(
      onPressed: _isSaving ? null : _saveMatchResult,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppTheme.primaryTeal,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child:
          _isSaving
              ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(AppTheme.textLight),
                ),
              )
              : Text(
                'Save Result',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textLight,
                ),
              ),
    );
  }

  Widget _buildMatchStats() {
    if (_match.result == null) return const SizedBox.shrink();

    return Card(
      color: AppTheme.getCard(context),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Match Statistics',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.textLight,
              ),
            ),
            const SizedBox(height: 16),
            _buildStatRow(
              'Sets Won',
              '${_match.result!.setsWonHome}',
              '${_match.result!.setsWonAway}',
            ),
            _buildStatRow(
              'Total Games',
              '${_match.result!.totalGamesHome}',
              '${_match.result!.totalGamesAway}',
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                'Winner: ${_match.result!.winner == 'home' ? _match.teamHome.teamName : _match.teamAway!.teamName}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.getTextPrimary(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, String homeValue, String awayValue) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              homeValue,
              style: TextStyle(fontSize: 16, color: AppTheme.textLight),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(fontSize: 14, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            child: Text(
              awayValue,
              style: TextStyle(fontSize: 16, color: AppTheme.textLight),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveMatchResult() async {
    // Validate scores
    final validation = _validateScores();
    if (!validation['valid']) {
      _showErrorDialog(validation['message']);
      return;
    }

    setState(() => _isSaving = true);

    try {
      // Calculate match result
      final result = _calculateMatchResult();

      // Update match
      final updatedMatch = _match.copyWith(
        status: MatchStatus.finished,
        result: result,
      );

      // Update tournament state
      final updatedTournament = _updateTournamentWithResult(updatedMatch);

      // Call callback
      if (widget.onMatchUpdated != null) {
        widget.onMatchUpdated!(updatedMatch, updatedTournament);
      }

      setState(() {
        _match = updatedMatch;
        _isEditing = false;
        _isSaving = false;
      });

      _showSuccessDialog();
    } catch (e) {
      setState(() => _isSaving = false);
      _showErrorDialog('Failed to save result: $e');
    }
  }

  Map<String, dynamic> _validateScores() {
    bool hasAnyScore = _sets.any(
      (set) => set.gamesHome > 0 || set.gamesAway > 0,
    );
    if (!hasAnyScore) {
      return {
        'valid': false,
        'message': 'Please enter scores for at least one set',
      };
    }

    // Calculate sets needed to win
    final setsPerMatch = widget.tournament.setsPerMatch;
    final setsToWin =
        (setsPerMatch / 2).ceil(); // e.g., 2 for Best of 3, 3 for Best of 5

    int setsWonHome = 0;
    int setsWonAway = 0;
    bool matchAlreadyWon = false;

    for (var set in _sets) {
      if (set.gamesHome == 0 && set.gamesAway == 0) continue;

      // Check if match was already decided before this set
      if (matchAlreadyWon) {
        return {
          'valid': false,
          'message':
              'Set ${set.setNumber}: Match was already decided. Remove extra set scores.',
        };
      }

      // Validate individual set score
      if (set.gamesHome < 4 && set.gamesAway < 4) {
        return {
          'valid': false,
          'message':
              'Set ${set.setNumber}: At least one team must win 4+ games',
        };
      }

      int diff = (set.gamesHome - set.gamesAway).abs();
      bool validWin = (set.gamesHome >= 6 || set.gamesAway >= 6) && diff >= 2;
      bool validTiebreak =
          (set.gamesHome == 7 || set.gamesAway == 7) && diff == 1;

      if (!validWin && !validTiebreak) {
        return {
          'valid': false,
          'message':
              'Set ${set.setNumber}: Invalid score. Winner needs 6+ games with 2+ difference or 7-6',
        };
      }

      // Track sets won
      if (set.gamesHome > set.gamesAway) {
        setsWonHome++;
      } else {
        setsWonAway++;
      }

      // Check if match is now decided
      if (setsWonHome >= setsToWin || setsWonAway >= setsToWin) {
        matchAlreadyWon = true;
      }
    }

    return {'valid': true};
  }

  MatchResult _calculateMatchResult() {
    final playedSets =
        _sets.where((set) => set.gamesHome > 0 || set.gamesAway > 0).toList();

    int setsWonHome = 0;
    int setsWonAway = 0;
    int totalGamesHome = 0;
    int totalGamesAway = 0;

    for (var set in playedSets) {
      if (set.gamesHome > set.gamesAway) {
        setsWonHome++;
      } else {
        setsWonAway++;
      }
      totalGamesHome += set.gamesHome;
      totalGamesAway += set.gamesAway;
    }

    String winner = setsWonHome > setsWonAway ? 'home' : 'away';

    return MatchResult(
      sets: playedSets,
      setsWonHome: setsWonHome,
      setsWonAway: setsWonAway,
      totalGamesHome: totalGamesHome,
      totalGamesAway: totalGamesAway,
      winner: winner,
      completedAt: DateTime.now(),
    );
  }

  TeamTournamentState _updateTournamentWithResult(TeamMatch updatedMatch) {
    if (widget.tournament.rounds != null) {
      // Round Robin
      final updatedRounds =
          widget.tournament.rounds!.map((round) {
            return Round(
              roundNumber: round.roundNumber,
              roundName: round.roundName,
              phase: round.phase,
              groupName: round.groupName,
              status: round.status,
              matches:
                  round.matches
                      .map(
                        (m) =>
                            m.matchId == updatedMatch.matchId
                                ? updatedMatch
                                : m,
                      )
                      .toList(),
            );
          }).toList();

      // Recalculate standings
      final allMatches = updatedRounds.expand((r) => r.matches).toList();
      final standings = StandingsCalculator.calculateStandings(
        widget.tournament.teams,
        allMatches,
      );

      return widget.tournament.copyWith(
        rounds: updatedRounds,
        standings: {'overall': standings},
      );
    } else if (widget.tournament.stages != null) {
      // Knockout
      final updatedStages =
          widget.tournament.stages!.map((stage) {
            return Stage(
              stageNumber: stage.stageNumber,
              stageName: stage.stageName,
              status: stage.status,
              matches:
                  stage.matches
                      .map(
                        (m) =>
                            m.matchId == updatedMatch.matchId
                                ? updatedMatch
                                : m,
                      )
                      .toList(),
            );
          }).toList();

      return widget.tournament.copyWith(stages: updatedStages);
    } else if (widget.tournament.groups != null) {
      // Group + Knockout
      final updatedGroups =
          widget.tournament.groups!.map((group) {
            return Group(
              groupName: group.groupName,
              groupLetter: group.groupLetter,
              teams: group.teams,
              status: group.status,
              standings: group.standings,
              rounds:
                  group.rounds.map((round) {
                    return Round(
                      roundNumber: round.roundNumber,
                      roundName: round.roundName,
                      phase: round.phase,
                      groupName: round.groupName,
                      status: round.status,
                      matches:
                          round.matches
                              .map(
                                (m) =>
                                    m.matchId == updatedMatch.matchId
                                        ? updatedMatch
                                        : m,
                              )
                              .toList(),
                    );
                  }).toList(),
            );
          }).toList();

      // Recalculate group standings
      Map<String, List<Standing>> allStandings = {};
      for (var group in updatedGroups) {
        final groupMatches = group.rounds.expand((r) => r.matches).toList();
        final groupStandings = StandingsCalculator.calculateStandings(
          group.teams,
          groupMatches,
        );
        allStandings[group.groupName] = groupStandings;
      }

      return widget.tournament.copyWith(
        groups: updatedGroups,
        standings: allStandings,
      );
    }

    return widget.tournament;
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.getCard(context),
            title: Text(
              'Success',
              style: TextStyle(color: AppTheme.textLight),
            ),
            content: Text(
              'Match result saved successfully!',
              style: TextStyle(color: AppTheme.textLight),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pop();
                },
                child: Text(
                  'OK',
                  style: TextStyle(color: AppTheme.getTextPrimary(context)),
                ),
              ),
            ],
          ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.getCard(context),
            title: Text(
              'Error',
              style: TextStyle(color: AppTheme.errorRed),
            ),
            content: Text(
              message,
              style: TextStyle(color: AppTheme.textLight),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  'OK',
                  style: TextStyle(color: AppTheme.getTextPrimary(context)),
                ),
              ),
            ],
          ),
    );
  }

  void _showWalkoverDialog() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.getCard(context),
            title: Text(
              'Set Walkover',
              style: TextStyle(color: AppTheme.textLight),
            ),
            content: Text(
              'Who forfeited? The other team will be awarded the win.',
              style: TextStyle(color: AppTheme.getTextSecondary(context)),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _saveWalkover(true); // Home forfeited
                },
                child: Text(
                  'Home (${_match.teamHome.teamName})',
                  style: TextStyle(color: AppTheme.errorRed),
                ),
              ),
              if (_match.teamAway != null)
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _saveWalkover(false); // Away forfeited
                  },
                  child: Text(
                    'Away (${_match.teamAway!.teamName})',
                    style: TextStyle(color: AppTheme.errorRed),
                  ),
                ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Cancel'),
              ),
            ],
          ),
    );
  }

  Future<void> _saveWalkover(bool isHomeForfeit) async {
    setState(() => _isSaving = true);

    try {
      final result = TournamentEditService.createWalkoverResult(
        gamesFormat: widget.tournament.gamesFormat,
        setsPerMatch: widget.tournament.setsPerMatch,
        isHomeDQ: isHomeForfeit,
      );

      final updatedMatch = _match.copyWith(
        status: MatchStatus.walkover,
        result: result,
      );

      final updatedTournament = _updateTournamentWithResult(updatedMatch);

      if (widget.onMatchUpdated != null) {
        widget.onMatchUpdated!(updatedMatch, updatedTournament);
      }

      setState(() {
        _match = updatedMatch;
        _isEditing = false;
        _isSaving = false;
      });

      _showSuccessDialog();
    } catch (e) {
      setState(() => _isSaving = false);
      _showErrorDialog('Failed to save walkover: $e');
    }
  }
}
