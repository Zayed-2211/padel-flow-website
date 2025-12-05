import 'package:flutter/material.dart';
import '../models/team_tournament_models.dart';
import '../services/tournament_completion_service.dart';
import '../app_theme.dart';

/// Dialog for finalizing a tournament - Enhanced Design
class TournamentCompletionDialog extends StatelessWidget {
  final TeamTournamentState tournament;
  final VoidCallback onConfirm;

  const TournamentCompletionDialog({
    Key? key,
    required this.tournament,
    required this.onConfirm,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final standings = TournamentCompletionService.calculateFinalStandings(
      tournament,
    );
    final winner = standings.isNotEmpty ? standings.first : null;
    final runnerUp = standings.length > 1 ? standings[1] : null;
    final thirdPlace = standings.length > 2 ? standings[2] : null;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 380),
        decoration: BoxDecoration(
          color: AppTheme.cardDark,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppTheme.withOpacity(Colors.black, 0.3),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header with gradient
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primaryTeal,
                    AppTheme.withOpacity(AppTheme.primaryTeal, 0.8),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.withOpacity(AppTheme.textLight, 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.emoji_events_rounded,
                      color: AppTheme.textLight,
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Finalize Tournament',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textLight,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.withOpacity(AppTheme.textLight, 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      tournament.tournamentName,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textLight,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),

            // Podium Section
            if (winner != null)
              Container(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
                child: Column(
                  children: [
                    // Podium visualization
                    _buildPodium(winner, runnerUp, thirdPlace),
                    const SizedBox(height: 20),

                    // Divider
                    Container(
                      height: 1,
                      margin: const EdgeInsets.symmetric(horizontal: 20),
                      color: AppTheme.withOpacity(AppTheme.borderGray, 0.3),
                    ),
                  ],
                ),
              ),

            // Remaining standings (4th place onwards)
            if (standings.length > 3)
              Flexible(
                child: Container(
                  constraints: const BoxConstraints(maxHeight: 150),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 8),
                        child: Text(
                          'Other Placements',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.withOpacity(
                              AppTheme.textSecondary,
                              0.8,
                            ),
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      Flexible(
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: (standings.length - 3).clamp(0, 5),
                          itemBuilder: (context, index) {
                            return _buildCompactStandingRow(
                              standings[index + 3],
                            );
                          },
                        ),
                      ),
                      if (standings.length > 8)
                        Padding(
                          padding: const EdgeInsets.only(top: 4, left: 4),
                          child: Text(
                            '+ ${standings.length - 8} more teams',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.withOpacity(
                                AppTheme.textSecondary,
                                0.6,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

            // Info notice
            Container(
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.withOpacity(AppTheme.surfaceDark, 0.5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppTheme.withOpacity(AppTheme.borderGray, 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: AppTheme.withOpacity(AppTheme.textSecondary, 0.7),
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Tournament will be locked. Admin can undo if needed.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.withOpacity(
                          AppTheme.textSecondary,
                          0.9,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Actions
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: AppTheme.withOpacity(
                              AppTheme.borderGray,
                              0.5,
                            ),
                          ),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        onConfirm();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.successGreen,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(
                            Icons.check_circle_rounded,
                            color: AppTheme.textLight,
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Finalize',
                            style: TextStyle(
                              color: AppTheme.textLight,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build podium visualization with 1st, 2nd, 3rd place
  Widget _buildPodium(
    FinalStanding first,
    FinalStanding? second,
    FinalStanding? third,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // 2nd Place (left, shorter)
        if (second != null)
          _buildPodiumPlace(
            standing: second,
            height: 70,
            medal: '🥈',
            color: AppTheme.semiSilver,
          )
        else
          const SizedBox(width: 90),

        const SizedBox(width: 8),

        // 1st Place (center, tallest)
        _buildPodiumPlace(
          standing: first,
          height: 95,
          medal: '🥇',
          color: AppTheme.finalGold,
          isWinner: true,
        ),

        const SizedBox(width: 8),

        // 3rd Place (right, shortest)
        if (third != null)
          _buildPodiumPlace(
            standing: third,
            height: 55,
            medal: '🥉',
            color: AppTheme.thirdPlaceBronze,
          )
        else
          const SizedBox(width: 90),
      ],
    );
  }

  Widget _buildPodiumPlace({
    required FinalStanding standing,
    required double height,
    required String medal,
    required Color color,
    bool isWinner = false,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Medal
        Text(medal, style: TextStyle(fontSize: isWinner ? 28 : 22)),
        const SizedBox(height: 4),

        // Team name
        SizedBox(
          width: 90,
          child: Text(
            standing.team.teamName,
            style: TextStyle(
              fontSize: isWinner ? 13 : 11,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(height: 8),

        // Podium block
        Container(
          width: 90,
          height: height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppTheme.withOpacity(color, 0.3),
                AppTheme.withOpacity(color, 0.15),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
            border: Border.all(
              color: AppTheme.withOpacity(color, 0.5),
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${standing.position}',
                style: TextStyle(
                  fontSize: isWinner ? 28 : 22,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              if (standing.totalPoints > 0)
                Text(
                  '${standing.totalPoints} pts',
                  style: TextStyle(
                    fontSize: 10,
                    color: AppTheme.withOpacity(AppTheme.textSecondary, 0.8),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCompactStandingRow(FinalStanding standing) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: AppTheme.withOpacity(AppTheme.surfaceDark, 0.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: AppTheme.withOpacity(AppTheme.borderGray, 0.3),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Center(
              child: Text(
                '${standing.position}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              standing.team.teamName,
              style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (standing.totalPoints > 0)
            Text(
              '${standing.totalPoints} pts',
              style: TextStyle(
                fontSize: 11,
                color: AppTheme.withOpacity(AppTheme.textSecondary, 0.7),
              ),
            ),
        ],
      ),
    );
  }
}

/// Widget showing tournament completion banner
class TournamentCompletedBanner extends StatelessWidget {
  final TeamTournamentState tournament;
  final VoidCallback? onUndo;
  final bool canUndo;

  const TournamentCompletedBanner({
    Key? key,
    required this.tournament,
    this.onUndo,
    this.canUndo = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final winner = tournament.winner;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.withOpacity(AppTheme.primaryTeal, 0.2),
            AppTheme.withOpacity(AppTheme.primaryTeal, 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primaryTeal, width: 2),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.emoji_events,
                color: AppTheme.finalGold,
                size: 28,
              ),
              const SizedBox(width: 12),
              const Text(
                'TOURNAMENT COMPLETED',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryTeal,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          if (winner != null) ...[
            const SizedBox(height: 12),
            Text(
              '🏆 ${winner.teamName}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            Text(
              '${winner.player1} & ${winner.player2}',
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
          if (canUndo && onUndo != null) ...[
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: onUndo,
              icon: const Icon(Icons.undo, size: 16),
              label: const Text('Undo Finalization'),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Button to finalize tournament (shown when all matches complete)
class FinalizeTournamentButton extends StatelessWidget {
  final VoidCallback onPressed;

  const FinalizeTournamentButton({Key? key, required this.onPressed})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.check_circle, color: AppTheme.textLight),
        label: const Text(
          'Finalize Tournament',
          style: TextStyle(color: AppTheme.textLight, fontWeight: FontWeight.bold),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.successGreen,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
