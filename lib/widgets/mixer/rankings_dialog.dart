import 'package:flutter/material.dart';
import '../../app_theme.dart';
import '../../models/mixer_tournament_models.dart';
import '../../screens/mixer_player_stats_screen.dart';

class MixerRankingsDialog extends StatelessWidget {
  final List<Player> sortedPlayers;
  final Map<String, int> servingCounts;
  final List<PadelMatch> allMatches;
  final List<Player> allPlayers;

  const MixerRankingsDialog({
    Key? key,
    required this.sortedPlayers,
    required this.servingCounts,
    required this.allMatches,
    required this.allPlayers,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.getSurface(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
      ),
      title: const Text('Player Rankings', style: AppTheme.titleText),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: sortedPlayers.length,
          itemBuilder: (context, index) {
            final player = sortedPlayers[index];
            return InkWell(
              onTap: () {
                Navigator.pop(context); // Close rankings dialog
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (context) => MixerPlayerStatsScreen(
                          playerName: player.name,
                          allMatches: allMatches,
                          allPlayers: allPlayers,
                        ),
                  ),
                );
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: AppTheme.spacingSmall),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingMedium,
                  vertical: AppTheme.spacingSmall,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.getCard(context),
                  borderRadius: BorderRadius.circular(
                    AppTheme.borderRadiusSmall,
                  ),
                  border: Border.all(
                    color: AppTheme.primaryTeal.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${index + 1}. ${player.name}',
                            style: AppTheme.bodyText.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                          const SizedBox(height: AppTheme.spacingXSmall),
                          Row(
                            children: [
                              Text(
                                '${player.wins}',
                                style: AppTheme.smallText.copyWith(
                                  color: AppTheme.successGreen,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                ' | ',
                                style: AppTheme.smallText.copyWith(
                                  color: AppTheme.getTextSecondary(context),
                                ),
                              ),
                              Text(
                                '${player.losses}',
                                style: AppTheme.smallText.copyWith(
                                  color: AppTheme.errorRed,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                ' (Serving: ',
                                style: AppTheme.smallText.copyWith(
                                  color: AppTheme.getTextSecondary(context),
                                ),
                              ),
                              Text(
                                '${servingCounts[player.name] ?? 0}',
                                style: AppTheme.smallText.copyWith(
                                  color: AppTheme.warningAmber,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                ')',
                                style: AppTheme.smallText.copyWith(
                                  color: AppTheme.getTextSecondary(context),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios,
                      size: AppTheme.fontSizeBody,
                      color: AppTheme.getTextSecondary(context),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
      actions: [
        ElevatedButton(
          onPressed: () => Navigator.pop(context),
          style: AppTheme.primaryButton(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
