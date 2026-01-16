import 'package:flutter/material.dart';
import '../main.dart';
import '../models/mixer_tournament_models.dart';
import '../app_theme.dart';

class MixerPlayerStatsScreen extends StatelessWidget {
  final String playerName;
  final List<PadelMatch> allMatches;
  final List<Player> allPlayers;

  const MixerPlayerStatsScreen({
    super.key,
    required this.playerName,
    required this.allMatches,
    required this.allPlayers,
  });

  Map<String, dynamic> _calculateStats() {
    int matchesPlayed = 0;
    int wins = 0;
    int losses = 0;
    final opponentStats = <String, Map<String, int>>{};
    final teammateStats =
        <String, Map<String, int>>{}; // NEW: Track wins/losses WITH teammates
    final List<Map<String, dynamic>> wonMatches = [];
    final List<Map<String, dynamic>> lostMatches = [];

    // Initialize stats for all other players
    for (var player in allPlayers) {
      if (player.name != playerName) {
        opponentStats[player.name] = {'wins': 0, 'losses': 0};
        teammateStats[player.name] = {'wins': 0, 'losses': 0}; // NEW
      }
    }

    // Calculate stats from completed matches
    for (var match in allMatches) {
      if (match.status != 'done' || match.winner == null) continue;

      // Check if player participated in this match
      final inTeam1 = match.team1.contains(playerName);
      final inTeam2 = match.team2.contains(playerName);

      if (!inTeam1 && !inTeam2) continue;

      matchesPlayed++;
      final won =
          (inTeam1 && match.winner == 1) || (inTeam2 && match.winner == 2);

      // Determine who was serving (first player in serving order)
      String? servingPlayer;
      if (match.servingOrder != null && match.servingOrder!.isNotEmpty) {
        servingPlayer = match.servingOrder!.first;
      }

      // Get teammate
      final myTeam = inTeam1 ? match.team1 : match.team2;
      final teammate = myTeam.firstWhere(
        (p) => p != playerName,
        orElse: () => '',
      );
      final opponentTeam = inTeam1 ? match.team2 : match.team1;

      final matchInfo = {
        'setNumber': match.originalIndex + 1,
        'teammate': teammate,
        'opponents': opponentTeam,
        'servingPlayer': servingPlayer,
        'gamesCount': match.gamesCount,
        'servingOrder': match.servingOrder,
      };

      if (won) {
        wins++;
        wonMatches.add(matchInfo);
      } else {
        losses++;
        lostMatches.add(matchInfo);
      }

      // Track stats: wins/losses AGAINST opposing team
      for (var opponent in opponentTeam) {
        if (opponentStats.containsKey(opponent)) {
          if (won) {
            opponentStats[opponent]!['wins'] =
                (opponentStats[opponent]!['wins'] ?? 0) + 1;
          } else {
            opponentStats[opponent]!['losses'] =
                (opponentStats[opponent]!['losses'] ?? 0) + 1;
          }
        }
      }

      // NEW: Track stats: wins/losses WITH teammate
      if (teammate.isNotEmpty && teammateStats.containsKey(teammate)) {
        if (won) {
          teammateStats[teammate]!['wins'] =
              (teammateStats[teammate]!['wins'] ?? 0) + 1;
        } else {
          teammateStats[teammate]!['losses'] =
              (teammateStats[teammate]!['losses'] ?? 0) + 1;
        }
      }
    }

    final winRate = matchesPlayed > 0 ? (wins / matchesPlayed * 100) : 0.0;

    return {
      'matchesPlayed': matchesPlayed,
      'wins': wins,
      'losses': losses,
      'winRate': winRate,
      'opponentStats': opponentStats,
      'teammateStats': teammateStats, // NEW
      'wonMatches': wonMatches,
      'lostMatches': lostMatches,
    };
  }

  Map<String, int> _calculateServeCountsForMatch(
    Map<String, dynamic> matchInfo,
  ) {
    final serveCounts = <String, int>{};
    final servingOrder = matchInfo['servingOrder'] as List<String>?;
    final gamesCount = matchInfo['gamesCount'] as int;

    if (servingOrder == null || servingOrder.isEmpty) {
      return serveCounts;
    }

    // Initialize all players with 0
    for (var player in servingOrder) {
      serveCounts[player] = 0;
    }

    // Count serves with cycling
    final orderLength = servingOrder.length;
    for (var i = 0; i < gamesCount; i++) {
      final playerName = servingOrder[i % orderLength];
      serveCounts[playerName] = (serveCounts[playerName] ?? 0) + 1;
    }

    return serveCounts;
  }

  Widget _buildMatchCard(
    BuildContext context,
    Map<String, dynamic> matchInfo,
    bool isWin,
  ) {
    final setNumber = matchInfo['setNumber'] as int;
    final teammate = matchInfo['teammate'] as String;
    final opponents = matchInfo['opponents'] as List<String>;
    final gamesCount = matchInfo['gamesCount'] as int;
    final servingOrder = matchInfo['servingOrder'] as List<String>?;

    // Calculate serve counts for all 4 players
    final serveCounts = _calculateServeCountsForMatch(matchInfo);

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingSmall),
      padding: const EdgeInsets.all(AppTheme.spacingMedium),
      decoration: BoxDecoration(
        color:
            isWin
                ? AppTheme.successGreen.withOpacity(0.1)
                : AppTheme.errorRed.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
        border: Border.all(
          color: isWin ? AppTheme.successGreen : AppTheme.errorRed,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Set $setNumber',
                style: AppTheme.bodyText.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isWin ? AppTheme.successGreen : AppTheme.errorRed,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingSmall,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: isWin ? AppTheme.successGreen : AppTheme.errorRed,
                  borderRadius: BorderRadius.circular(
                    AppTheme.borderRadiusSmall,
                  ),
                ),
                child: Text(
                  '$gamesCount games',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingSmall),
          Row(
            children: [
              Icon(
                Icons.people,
                size: 14,
                color: AppTheme.getTextSecondary(context),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text('With: $teammate', style: AppTheme.smallText),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingXSmall),
          Row(
            children: [
              Icon(
                Icons.sports,
                size: 14,
                color: AppTheme.getTextSecondary(context),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'vs ${opponents[0]} & ${opponents[1]}',
                  style: AppTheme.smallText,
                ),
              ),
            ],
          ),
          if (servingOrder != null && servingOrder.isNotEmpty) ...[
            const SizedBox(height: AppTheme.spacingSmall),
            const Divider(height: 1),
            const SizedBox(height: AppTheme.spacingSmall),
            Row(
              children: [
                const Icon(
                  Icons.sports_tennis,
                  size: 14,
                  color: AppTheme.primaryTeal,
                ),
                const SizedBox(width: 4),
                Text(
                  'Serves per Player:',
                  style: AppTheme.smallText.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingSmall),
            // 2x2 Grid of serve counts
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 3,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              children:
                  servingOrder.map((playerName) {
                    final count = serveCounts[playerName] ?? 0;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.getCard(context),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              playerName,
                              style: AppTheme.smallText.copyWith(fontSize: 11),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '($count)',
                              style: AppTheme.smallText.copyWith(
                                fontSize: 11,
                                color: AppTheme.primaryTeal,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stats = _calculateStats();
    final matchesPlayed = stats['matchesPlayed'] as int;
    final wins = stats['wins'] as int;
    final losses = stats['losses'] as int;
    final winRate = stats['winRate'] as double;
    final opponentStats =
        stats['opponentStats'] as Map<String, Map<String, int>>;
    final teammateStats =
        stats['teammateStats'] as Map<String, Map<String, int>>; // NEW
    final wonMatches = stats['wonMatches'] as List<Map<String, dynamic>>;
    final lostMatches = stats['lostMatches'] as List<Map<String, dynamic>>;

    return Scaffold(
      appBar: AppBar(title: Text('$playerName Stats')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.spacingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Player Name Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.spacingLarge),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    children: [
                      Text(
                        playerName,
                        style: AppTheme.heroText,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppTheme.spacingMedium),
                      Text(
                        'Played $matchesPlayed ${matchesPlayed == 1 ? 'match' : 'matches'}',
                        style: AppTheme.titleText,
                        textAlign: TextAlign.center,
                      ),
                      if (matchesPlayed > 0) ...[
                        const SizedBox(height: AppTheme.spacingSmall),
                        Text(
                          '${winRate.toStringAsFixed(1)}% Win Rate',
                          style: AppTheme.bodyText.copyWith(
                            color: AppTheme.primaryTeal,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacingMedium),

            // Wins/Losses Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.spacingLarge),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        Text('Wins', style: AppTheme.labelText),
                        const SizedBox(height: AppTheme.spacingSmall),
                        Text(
                          '$wins',
                          style: AppTheme.heroText.copyWith(
                            color: AppTheme.successGreen,
                            fontSize: AppTheme.fontSizeTitle,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      width: 1,
                      height: 50,
                      color: AppTheme.getBorder(context),
                    ),
                    Column(
                      children: [
                        Text('Losses', style: AppTheme.labelText),
                        const SizedBox(height: AppTheme.spacingSmall),
                        Text(
                          '$losses',
                          style: AppTheme.heroText.copyWith(
                            color: AppTheme.errorRed,
                            fontSize: AppTheme.fontSizeTitle,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacingLarge),

            // Opponent Stats Table (moved before match details)
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                'Performance vs Other Players',
                style: AppTheme.titleText.copyWith(fontSize: 16),
              ),
            ),
            const SizedBox(height: AppTheme.spacingMedium),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.spacingMedium),
                child: Column(
                  children: [
                    // Table Header
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppTheme.spacingSmall,
                        horizontal: AppTheme.spacingMedium,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.getCard(context),
                        borderRadius: BorderRadius.circular(
                          AppTheme.borderRadiusSmall,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: Text(
                              'Opponent',
                              style: AppTheme.labelText.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'Won',
                              style: AppTheme.labelText.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.successGreen,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'Loss',
                              style: AppTheme.labelText.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.errorRed,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    // Table Rows
                    ...opponentStats.entries.map((entry) {
                      final opponentName = entry.key;
                      final opponentWins = entry.value['wins'] ?? 0;
                      final opponentLosses = entry.value['losses'] ?? 0;

                      return Container(
                        margin: const EdgeInsets.only(
                          bottom: AppTheme.spacingXSmall,
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: AppTheme.spacingSmall,
                          horizontal: AppTheme.spacingMedium,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.getSurface(context),
                          borderRadius: BorderRadius.circular(
                            AppTheme.borderRadiusSmall,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: Text(
                                opponentName,
                                style: AppTheme.bodyText,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                '$opponentWins',
                                style: AppTheme.bodyText.copyWith(
                                  color: AppTheme.successGreen,
                                  fontWeight: FontWeight.bold,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                '$opponentLosses',
                                style: AppTheme.bodyText.copyWith(
                                  color: AppTheme.errorRed,
                                  fontWeight: FontWeight.bold,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacingLarge),

            // NEW: Teammate Stats Table (Performance WITH)
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                'Performance WITH Other Players',
                style: AppTheme.titleText.copyWith(fontSize: 16),
              ),
            ),
            const SizedBox(height: AppTheme.spacingMedium),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.spacingMedium),
                child: Column(
                  children: [
                    // Table Header
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppTheme.spacingSmall,
                        horizontal: AppTheme.spacingMedium,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.getCard(context),
                        borderRadius: BorderRadius.circular(
                          AppTheme.borderRadiusSmall,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: Text(
                              'Teammate',
                              style: AppTheme.labelText.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'Won',
                              style: AppTheme.labelText.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.successGreen,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'Lost',
                              style: AppTheme.labelText.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.errorRed,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    // Table Rows
                    ...teammateStats.entries.map((entry) {
                      final teammateName = entry.key;
                      final teammateWins = entry.value['wins'] ?? 0;
                      final teammateLosses = entry.value['losses'] ?? 0;

                      return Container(
                        margin: const EdgeInsets.only(
                          bottom: AppTheme.spacingXSmall,
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: AppTheme.spacingSmall,
                          horizontal: AppTheme.spacingMedium,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.getSurface(context),
                          borderRadius: BorderRadius.circular(
                            AppTheme.borderRadiusSmall,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: Text(
                                teammateName,
                                style: AppTheme.bodyText,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                '$teammateWins',
                                style: AppTheme.bodyText.copyWith(
                                  color: AppTheme.successGreen,
                                  fontWeight: FontWeight.bold,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                '$teammateLosses',
                                style: AppTheme.bodyText.copyWith(
                                  color: AppTheme.errorRed,
                                  fontWeight: FontWeight.bold,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacingLarge),

            // Matches Won Section (moved to end)
            if (wonMatches.isNotEmpty) ...[
              Row(
                children: [
                  const Icon(
                    Icons.emoji_events,
                    color: AppTheme.successGreen,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Matches Won ($wins)',
                        style: AppTheme.titleText.copyWith(
                          color: AppTheme.successGreen,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingMedium),
              ...wonMatches
                  .map((match) => _buildMatchCard(context, match, true))
                  .toList(),
              const SizedBox(height: AppTheme.spacingLarge),
            ],

            // Matches Lost Section (moved to end)
            if (lostMatches.isNotEmpty) ...[
              Row(
                children: [
                  const Icon(Icons.cancel, color: AppTheme.errorRed, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Matches Lost ($losses)',
                        style: AppTheme.titleText.copyWith(
                          color: AppTheme.errorRed,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingMedium),
              ...lostMatches
                  .map((match) => _buildMatchCard(context, match, false))
                  .toList(),
            ],
          ],
        ),
      ),
    );
  }
}
