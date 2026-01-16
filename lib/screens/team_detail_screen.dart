import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/team_tournament_models.dart';
import '../app_theme.dart';

/// Screen showing detailed statistics for a team
class TeamDetailScreen extends StatelessWidget {
  final Team team;
  final TeamTournamentState tournament;
  final String? userRole;
  final Function(Team)? onTeamEdited;

  const TeamDetailScreen({
    Key? key,
    required this.team,
    required this.tournament,
    this.userRole,
    this.onTeamEdited,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final teamStats = _calculateTeamStats();
    final headToHead = _calculateHeadToHead();

    return Scaffold(
      backgroundColor: AppTheme.getBackground(context),
      appBar: AppBar(
        backgroundColor: AppTheme.getSurface(context),
        title: Text(
          team.teamName,
          style: TextStyle(color: AppTheme.getTextPrimary(context)),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.getTextPrimary(context)),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (userRole == 'Admin' || userRole == 'Editor')
            IconButton(
              icon: const Icon(Icons.edit, color: AppTheme.primaryTeal),
              onPressed: () => _showEditDialog(context),
              tooltip: 'Edit team',
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Team Header removed as per request

            // Overall Statistics
            _buildOverallStats(context, teamStats),

            // Head-to-Head Records
            _buildHeadToHead(context, headToHead),

            // Match History
            _buildMatchHistory(
              context,
              teamStats['matches'] as List<TeamMatch>,
            ),

            // Player Stats
            _buildPlayerStats(context, teamStats),
          ],
        ),
      ),
    );
  }

  /// Build overall statistics card with modern grid design
  Widget _buildOverallStats(BuildContext context, Map<String, dynamic> stats) {
    final winRateStr = stats['winRate'] as String;
    final winRate = double.tryParse(winRateStr) ?? 0.0;
    final rank = stats['rank'] as int;
    final points = stats['points'] as int;

    return Card(
      margin: const EdgeInsets.all(16),
      color: AppTheme.getCard(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Top Row: Rank & Points
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Overall Stats',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.getTextPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryTeal.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Rank #$rank',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryTeal,
                        ),
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.getSurface(context),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.successGreen.withOpacity(0.3),
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '$points',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.successGreen,
                        ),
                      ),
                      Text(
                        'POINTS',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.getTextSecondary(context),
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Middle: Win Rate Bar
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Win Rate',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.getTextSecondary(context),
                      ),
                    ),
                    Text(
                      '$winRate%',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color:
                            winRate >= 50
                                ? AppTheme.successGreen
                                : AppTheme.warningAmber,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: winRate / 100,
                    minHeight: 8,
                    backgroundColor: AppTheme.getSurface(context),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      winRate >= 50
                          ? AppTheme.successGreen
                          : AppTheme.warningAmber,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Grid Stats
            Row(
              children: [
                Expanded(
                  child: _buildGridStatItem(
                    context,
                    'Matches',
                    '${stats['matchesPlayed']}',
                    '${stats['wins']}W - ${stats['losses']}L',
                    Icons.sports_tennis,
                    AppTheme.primaryTeal,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildGridStatItem(
                    context,
                    'Sets',
                    '${stats['setsWon']}',
                    '${stats['setsLost']} Lost',
                    Icons.format_list_numbered,
                    AppTheme.infoBlue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildGridStatItem(
                    context,
                    'Games',
                    '${stats['gamesWon']}',
                    '${stats['gamesLost']} Lost',
                    Icons.sports_score,
                    AppTheme.warningAmber,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildGridStatItem(
                    context,
                    'Goal Diff',
                    '${stats['goalDifference'] > 0 ? '+' : ''}${stats['goalDifference']}',
                    'Net Score',
                    Icons.analytics,
                    stats['goalDifference'] >= 0
                        ? AppTheme.successGreen
                        : AppTheme.errorRed,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGridStatItem(
    BuildContext context,
    String label,
    String value,
    String subValue,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.getSurface(context),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.getTextSecondary(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.getTextPrimary(context),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subValue,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: color.withOpacity(0.8),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  /// Build all matches section (includes past and upcoming)
  Widget _buildMatchHistory(BuildContext context, List<TeamMatch> matches) {
    if (matches.isEmpty) {
      return const SizedBox.shrink();
    }

    // Sort matches by round number
    final sortedMatches = List<TeamMatch>.from(matches);
    sortedMatches.sort((a, b) {
      final aRound = a.roundNumber ?? 0;
      final bRound = b.roundNumber ?? 0;
      if (aRound != bRound) {
        return aRound.compareTo(bRound);
      }
      return a.matchId.compareTo(b.matchId);
    });

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: AppTheme.getCard(context),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.history,
                  color: AppTheme.primaryTeal,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'All Matches',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.getTextPrimary(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...sortedMatches.map(
              (match) => _buildMatchHistoryItem(context, match),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMatchHistoryItem(BuildContext context, TeamMatch match) {
    final isHome = match.teamHome.teamId == team.teamId;
    final opponent = isHome ? match.teamAway : match.teamHome;
    final result = _getMatchResult(match, isHome);

    Color borderColor;
    if (result == 'W') {
      borderColor = AppTheme.successGreen;
    } else if (result == 'L') {
      borderColor = AppTheme.errorRed;
    } else if (result == 'C') {
      borderColor = AppTheme.textSecondary;
    } else {
      borderColor = AppTheme.borderGray;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.getSurface(context),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Round/Stage, Date, Time row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryTeal.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  // Use stage name for knockout, round number otherwise
                  match.stage != null && match.stage!.isNotEmpty
                      ? match.stage!
                      : match.roundNumber != null
                      ? 'Round ${match.roundNumber}'
                      : 'Match',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryTeal,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Only show date if available
              if (match.scheduledDate != null) ...[
                Text(
                  DateFormat('d MMM').format(match.scheduledDate!),
                  style: TextStyle(
                    fontSize: 11,
                    color: AppTheme.getTextSecondary(context),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              // Only show time if available
              if (match.scheduledTime != null)
                Text(
                  match.scheduledTime!,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppTheme.getTextSecondary(context),
                  ),
                ),
              const Spacer(),
              _buildMatchStatusBadge(match.status),
            ],
          ),
          const SizedBox(height: 8),

          // Opponent and result
          Row(
            children: [
              Expanded(
                child: RichText(
                  text: TextSpan(
                    children: [
                      const TextSpan(
                        text: 'vs ',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          fontStyle: FontStyle.italic,
                          color:
                              AppTheme
                                  .errorRed, // Light red/salmon per user request
                        ),
                      ),
                      TextSpan(
                        text: opponent?.teamName ?? "Waiting...",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.getTextPrimary(context),
                        ),
                      ),
                    ],
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: borderColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  result == 'W'
                      ? 'WON'
                      : result == 'L'
                      ? 'LOST'
                      : result == 'C'
                      ? 'CANCELLED'
                      : result == 'D'
                      ? 'DRAW'
                      : '—',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: borderColor,
                  ),
                ),
              ),
            ],
          ),

          // Scores
          if (match.result != null) ...[
            const SizedBox(height: 8),
            _buildColoredScoreLine(match, isHome),
          ],
        ],
      ),
    );
  }

  Widget _buildMatchStatusBadge(MatchStatus status) {
    Color color;
    switch (status) {
      case MatchStatus.finished:
        color = AppTheme.successGreen;
        break;
      case MatchStatus.cancelled:
        color = AppTheme.textSecondary;
        break;
      default:
        color = AppTheme.infoBlue;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color),
      ),
      child: Text(
        status.displayName,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  /// Build head-to-head records
  Widget _buildHeadToHead(
    BuildContext context,
    Map<String, Map<String, dynamic>> headToHead,
  ) {
    if (headToHead.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: AppTheme.getCard(context),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Head-to-Head Records',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.getTextPrimary(context),
              ),
            ),
            const SizedBox(height: 16),
            ...headToHead.entries.map(
              (entry) => _buildHeadToHeadItem(context, entry.key, entry.value),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeadToHeadItem(
    BuildContext context,
    String opponentName,
    Map<String, dynamic> record,
  ) {
    final wins = record['wins'] as int;
    final losses = record['losses'] as int;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.getSurface(context),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              opponentName,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppTheme.getTextPrimary(context),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color:
                  wins > losses
                      ? AppTheme.successGreen.withOpacity(0.2)
                      : wins < losses
                      ? AppTheme.errorRed.withOpacity(0.2)
                      : AppTheme.warningAmber.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$wins-$losses',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color:
                    wins > losses
                        ? AppTheme.successGreen
                        : wins < losses
                        ? AppTheme.errorRed
                        : AppTheme.warningAmber,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Build player stats section
  Widget _buildPlayerStats(BuildContext context, Map<String, dynamic> stats) {
    return Card(
      margin: const EdgeInsets.all(16),
      color: AppTheme.getCard(context),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Player Information',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.getTextPrimary(context),
              ),
            ),
            const SizedBox(height: 16),
            _buildPlayerInfo(context, team.player1DisplayName, 1),
            const SizedBox(height: 12),
            _buildPlayerInfo(context, team.player2DisplayName, 2),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayerInfo(
    BuildContext context,
    String playerName,
    int playerNumber,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.getSurface(context),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppTheme.primaryTeal,
            child: Text(
              '$playerNumber',
              style: TextStyle(
                color: AppTheme.textLight,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              playerName,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.getTextPrimary(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Calculate team statistics
  Map<String, dynamic> _calculateTeamStats() {
    final allMatches = <TeamMatch>[];

    // Collect all matches for this team from ALL tournament sources

    // 1. Regular rounds (Round Robin)
    if (tournament.rounds != null) {
      for (final round in tournament.rounds!) {
        for (final match in round.matches) {
          if (match.teamHome.teamId == team.teamId ||
              match.teamAway?.teamId == team.teamId) {
            allMatches.add(match);
          }
        }
      }
    }

    // 2. Group matches (Group+Knockout stage - groups)
    if (tournament.groups != null) {
      for (final group in tournament.groups!) {
        for (final round in group.rounds) {
          for (final match in round.matches) {
            if (match.teamHome.teamId == team.teamId ||
                match.teamAway?.teamId == team.teamId) {
              allMatches.add(match);
            }
          }
        }
      }
    }

    // 3. Knockout stages (Knockout and Group+Knockout)
    if (tournament.stages != null) {
      for (final stage in tournament.stages!) {
        for (final match in stage.matches) {
          if (match.teamHome.teamId == team.teamId ||
              match.teamAway?.teamId == team.teamId) {
            allMatches.add(match);
          }
        }
      }
    }

    int wins = 0;
    int losses = 0;
    int draws = 0;
    int cancelled = 0;
    int setsWon = 0;
    int setsLost = 0;
    int gamesWon = 0;
    int gamesLost = 0;
    int points = 0;

    for (final match in allMatches) {
      if (match.status == MatchStatus.cancelled) {
        cancelled++;
        continue;
      }

      if (match.result == null) continue;

      final isHome = match.teamHome.teamId == team.teamId;
      final result = match.result!;

      if (isHome) {
        setsWon += result.setsWonHome;
        setsLost += result.setsWonAway;
        gamesWon += result.totalGamesHome;
        gamesLost += result.totalGamesAway;

        if (result.winner == 'home') {
          wins++;
          points += 3;
        } else if (result.winner == 'away') {
          losses++;
        } else {
          draws++;
          points += 1;
        }
      } else {
        setsWon += result.setsWonAway;
        setsLost += result.setsWonHome;
        gamesWon += result.totalGamesAway;
        gamesLost += result.totalGamesHome;

        if (result.winner == 'away') {
          wins++;
          points += 3;
        } else if (result.winner == 'home') {
          losses++;
        } else {
          draws++;
          points += 1;
        }
      }
    }

    final matchesPlayed = wins + losses + draws + cancelled;
    final winRate =
        matchesPlayed > 0
            ? ((wins / matchesPlayed) * 100).toStringAsFixed(1)
            : '0.0';
    final goalDifference = gamesWon - gamesLost;

    // Get rank from standings
    int rank = 0;
    if (tournament.rounds != null && tournament.rounds!.isNotEmpty) {
      final allTournamentMatches =
          tournament.rounds!.expand((r) => r.matches).toList();

      // Calculate standings
      final standingsMap = <int, Map<String, int>>{};
      for (final t in tournament.teams) {
        standingsMap[t.teamId] = {'points': 0, 'gamesWon': 0, 'goalDiff': 0};
      }

      for (final match in allTournamentMatches) {
        if (match.result == null || match.status == MatchStatus.cancelled)
          continue;

        final homeId = match.teamHome.teamId;
        final awayId = match.teamAway?.teamId;
        if (awayId == null) continue;

        final result = match.result!;
        standingsMap[homeId]!['gamesWon'] =
            standingsMap[homeId]!['gamesWon']! + result.totalGamesHome;
        standingsMap[awayId]!['gamesWon'] =
            standingsMap[awayId]!['gamesWon']! + result.totalGamesAway;
        standingsMap[homeId]!['goalDiff'] =
            standingsMap[homeId]!['goalDiff']! +
            (result.totalGamesHome - result.totalGamesAway);
        standingsMap[awayId]!['goalDiff'] =
            standingsMap[awayId]!['goalDiff']! +
            (result.totalGamesAway - result.totalGamesHome);

        if (result.winner == 'home') {
          standingsMap[homeId]!['points'] =
              standingsMap[homeId]!['points']! + 3;
        } else if (result.winner == 'away') {
          standingsMap[awayId]!['points'] =
              standingsMap[awayId]!['points']! + 3;
        }
      }

      final sortedTeams =
          standingsMap.entries.toList()..sort((a, b) {
            if (a.value['points'] != b.value['points']) {
              return b.value['points']!.compareTo(a.value['points']!);
            }
            if (a.value['gamesWon'] != b.value['gamesWon']) {
              return b.value['gamesWon']!.compareTo(a.value['gamesWon']!);
            }
            return b.value['goalDiff']!.compareTo(a.value['goalDiff']!);
          });

      rank = sortedTeams.indexWhere((e) => e.key == team.teamId) + 1;
    }

    return {
      'matchesPlayed': matchesPlayed,
      'wins': wins,
      'losses': losses,
      'draws': draws,
      'cancelled': cancelled,
      'winRate': winRate,
      'points': points,
      'setsWon': setsWon,
      'setsLost': setsLost,
      'gamesWon': gamesWon,
      'gamesLost': gamesLost,
      'goalDifference': goalDifference,
      'rank': rank,
      'matches': allMatches,
    };
  }

  /// Calculate head-to-head records
  Map<String, Map<String, dynamic>> _calculateHeadToHead() {
    final headToHead = <String, Map<String, dynamic>>{};
    final allMatches = <TeamMatch>[];

    // Collect matches from all sources
    if (tournament.rounds != null) {
      for (final round in tournament.rounds!) {
        allMatches.addAll(round.matches);
      }
    }
    if (tournament.groups != null) {
      for (final group in tournament.groups!) {
        for (final round in group.rounds) {
          allMatches.addAll(round.matches);
        }
      }
    }
    if (tournament.stages != null) {
      for (final stage in tournament.stages!) {
        allMatches.addAll(stage.matches);
      }
    }

    for (final match in allMatches) {
      if (match.result == null || match.status == MatchStatus.cancelled) {
        continue;
      }

      final isHome = match.teamHome.teamId == team.teamId;
      final isAway = match.teamAway?.teamId == team.teamId;

      if (!isHome && !isAway) continue;

      final opponent = isHome ? match.teamAway : match.teamHome;
      if (opponent == null) continue;

      final opponentName = opponent.teamName;

      if (!headToHead.containsKey(opponentName)) {
        headToHead[opponentName] = {'wins': 0, 'losses': 0};
      }

      final result = match.result!;
      final won =
          (isHome && result.winner == 'home') ||
          (isAway && result.winner == 'away');

      if (won) {
        headToHead[opponentName]!['wins']++;
      } else if (result.winner != 'draw') {
        headToHead[opponentName]!['losses']++;
      }
    }

    return headToHead;
  }

  /// Get match result (W/L/D/C)
  String _getMatchResult(TeamMatch match, bool isHome) {
    if (match.status == MatchStatus.cancelled) return 'C';
    if (match.result == null) return '-';

    final result = match.result!;
    if (result.winner == 'draw') return 'D';

    final won =
        (isHome && result.winner == 'home') ||
        (!isHome && result.winner == 'away');

    return won ? 'W' : 'L';
  }

  /// Build color-coded score line for match
  Widget _buildColoredScoreLine(TeamMatch match, bool isHome) {
    if (match.result == null) return const SizedBox.shrink();

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children:
          match.result!.sets.map((set) {
            final myScore = isHome ? set.gamesHome : set.gamesAway;
            final opponentScore = isHome ? set.gamesAway : set.gamesHome;

            Color color;
            if (myScore > opponentScore) {
              color = AppTheme.successGreen;
            } else if (myScore < opponentScore) {
              color = AppTheme.errorRed;
            } else {
              color = AppTheme.warningAmber;
            }

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: color, width: 1),
              ),
              child: Text(
                '$myScore-$opponentScore',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            );
          }).toList(),
    );
  }

  /// Show edit team dialog
  void _showEditDialog(BuildContext context) {
    showDialog(
      context: context,
      builder:
          (context) => _EditTeamDialog(
            team: team,
            onSave: (updatedTeam) {
              if (onTeamEdited != null) {
                onTeamEdited!(updatedTeam);
              }
              Navigator.pop(context); // Close team detail screen
            },
          ),
    );
  }
}

/// Edit team dialog
class _EditTeamDialog extends StatefulWidget {
  final Team team;
  final Function(Team) onSave;

  const _EditTeamDialog({required this.team, required this.onSave});

  @override
  State<_EditTeamDialog> createState() => _EditTeamDialogState();
}

class _EditTeamDialogState extends State<_EditTeamDialog> {
  late TextEditingController _player1Controller;
  late TextEditingController _player2Controller;
  static const int maxPlayerNameLength = 15;

  @override
  void initState() {
    super.initState();
    _player1Controller = TextEditingController(text: widget.team.player1);
    _player2Controller = TextEditingController(text: widget.team.player2);
  }

  @override
  void dispose() {
    _player1Controller.dispose();
    _player2Controller.dispose();
    super.dispose();
  }

  /// Generate team name from player names (same logic as add team dialog)
  String _generateTeamName() {
    final p1 = _player1Controller.text.trim();
    final p2 = _player2Controller.text.trim();

    if (p1.isNotEmpty && p2.isNotEmpty) {
      return '$p1 & $p2';
    } else if (p1.isNotEmpty) {
      return '$p1 +1';
    } else if (p2.isNotEmpty) {
      return '$p2 +1';
    } else {
      return 'Team ${widget.team.teamId}';
    }
  }

  void _save() {
    // Validation removed to allow empty placeholder names

    final updatedTeam = widget.team.copyWith(
      teamName: _generateTeamName(),
      player1: _player1Controller.text.trim(),
      player2: _player2Controller.text.trim(),
    );

    // Close dialog first, then trigger callback
    Navigator.pop(context);
    widget.onSave(updatedTeam);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppTheme.surfaceDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
                const Icon(Icons.edit, color: AppTheme.primaryTeal),
                const SizedBox(width: 12),
                Text(
                  'Edit Team',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.getTextPrimary(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Player 1
            TextField(
              controller: _player1Controller,
              style: TextStyle(color: AppTheme.textLight),
              maxLength: maxPlayerNameLength,
              decoration: InputDecoration(
                hintText: 'Player 1',
                hintStyle: TextStyle(color: AppTheme.getTextSecondary(context)),
                filled: true,
                fillColor: AppTheme.backgroundDark,
                counterText: '',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                prefixIcon: const Icon(
                  Icons.person,
                  color: AppTheme.primaryTeal,
                  size: 20,
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),

            // & separator
            Center(
              child: Text(
                '&',
                style: TextStyle(
                  color: AppTheme.getTextSecondary(context).withAlpha(150),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Player 2
            TextField(
              controller: _player2Controller,
              style: TextStyle(color: AppTheme.textLight),
              maxLength: maxPlayerNameLength,
              decoration: InputDecoration(
                hintText: 'Player 2',
                hintStyle: TextStyle(color: AppTheme.getTextSecondary(context)),
                filled: true,
                fillColor: AppTheme.backgroundDark,
                counterText: '',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                prefixIcon: const Icon(
                  Icons.person_outline,
                  color: AppTheme.primaryTeal,
                  size: 20,
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),

            const SizedBox(height: 16),

            // Preview of generated team name
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.backgroundDark,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.primaryTeal.withAlpha(50)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Team Name:',
                    style: TextStyle(
                      color: AppTheme.getTextSecondary(context),
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _generateTeamName(),
                    style: TextStyle(
                      color: AppTheme.textLight,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: const BorderSide(color: AppTheme.borderGray),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 16,
                        color: AppTheme.getTextSecondary(context),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryTeal,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      'Save',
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
          ],
        ),
      ),
    );
  }
}
