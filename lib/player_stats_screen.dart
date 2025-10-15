import 'package:flutter/material.dart';
import 'main.dart';
import 'app_theme.dart';

class PlayerStatsScreen extends StatelessWidget {
  final String playerName;
  final List<PadelMatch> allMatches;
  final List<Player> allPlayers;

  const PlayerStatsScreen({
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

    // Initialize opponent stats for all other players
    for (var player in allPlayers) {
      if (player.name != playerName) {
        opponentStats[player.name] = {'wins': 0, 'losses': 0};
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
      final won = (inTeam1 && match.winner == 1) || (inTeam2 && match.winner == 2);

      if (won) {
        wins++;
      } else {
        losses++;
      }

      // Track stats: wins/losses ONLY against opposing team
      final opponentTeam = inTeam1 ? match.team2 : match.team1;

      // Update stats only for players on the opposing team
      for (var opponent in opponentTeam) {
        if (opponentStats.containsKey(opponent)) {
          if (won) {
            opponentStats[opponent]!['wins'] = (opponentStats[opponent]!['wins'] ?? 0) + 1;
          } else {
            opponentStats[opponent]!['losses'] = (opponentStats[opponent]!['losses'] ?? 0) + 1;
          }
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
    };
  }

  @override
  Widget build(BuildContext context) {
    final stats = _calculateStats();
    final matchesPlayed = stats['matchesPlayed'] as int;
    final wins = stats['wins'] as int;
    final losses = stats['losses'] as int;
    final winRate = stats['winRate'] as double;
    final opponentStats = stats['opponentStats'] as Map<String, Map<String, int>>;

    return Scaffold(
      appBar: AppBar(
        title: Text('$playerName Stats'),
      ),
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
                        Text(
                          'Wins',
                          style: AppTheme.labelText,
                        ),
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
                      color: AppTheme.borderGray,
                    ),
                    Column(
                      children: [
                        Text(
                          'Losses',
                          style: AppTheme.labelText,
                        ),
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

            // Opponent Stats Table
            Text(
              'Performance vs Other Players',
              style: AppTheme.titleText,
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
                        color: AppTheme.cardDark,
                        borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: Text(
                              'Player',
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
                        margin: const EdgeInsets.only(bottom: AppTheme.spacingXSmall),
                        padding: const EdgeInsets.symmetric(
                          vertical: AppTheme.spacingSmall,
                          horizontal: AppTheme.spacingMedium,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceDark,
                          borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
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
          ],
        ),
      ),
    );
  }
}
