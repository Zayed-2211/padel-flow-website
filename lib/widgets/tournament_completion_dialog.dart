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
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.successGreen.withOpacity(0.3)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header - dark with subtle accent
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1A3A2A), Color(0xFF0D1F15)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.emoji_events_rounded,
                    color: AppTheme.finalGold,
                    size: 32,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Finalize Tournament',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        Text(
                          tournament.tournamentName,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary.withOpacity(0.8),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close,
                      color: AppTheme.textSecondary,
                      size: 20,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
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
              style: const TextStyle(fontSize: 13, color: AppTheme.textLight),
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

/// Compact button showing tournament is completed - click to view standings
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
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showResultsDialog(context),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF1A3A2A), // Dark green tint
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.successGreen.withOpacity(0.5),
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                // Trophy icon
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.successGreen.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.emoji_events,
                    color: AppTheme.finalGold,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),

                // Winner info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'TOURNAMENT COMPLETED',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.successGreen,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 2),
                      if (winner != null)
                        Text(
                          '🏆 ${winner.teamName}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),

                // Arrow to indicate clickable
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppTheme.successGreen.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(
                    Icons.leaderboard,
                    color: AppTheme.successGreen,
                    size: 18,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showResultsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder:
          (context) => TournamentResultsDialog(
            tournament: tournament,
            canUndo: canUndo,
            onUndo: onUndo,
          ),
    );
  }
}

/// Dialog showing full tournament results (opened from completed banner)
class TournamentResultsDialog extends StatelessWidget {
  final TeamTournamentState tournament;
  final VoidCallback? onUndo;
  final bool canUndo;

  const TournamentResultsDialog({
    Key? key,
    required this.tournament,
    this.canUndo = false,
    this.onUndo,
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
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 380, maxHeight: 550),
        decoration: BoxDecoration(
          color: AppTheme.cardDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.successGreen.withOpacity(0.4)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1A3A2A), Color(0xFF0D1F15)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.emoji_events,
                    color: AppTheme.finalGold,
                    size: 32,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Final Standings',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        Text(
                          tournament.tournamentName,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary.withOpacity(0.8),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            // Podium for top 3
            if (winner != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: _buildCompactPodium(winner, runnerUp, thirdPlace),
              ),

            // Full standings list
            if (standings.length > 3)
              Flexible(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: standings.length - 3,
                    itemBuilder: (context, index) {
                      final standing = standings[index + 3];
                      return _buildStandingRow(standing);
                    },
                  ),
                ),
              ),

            // Undo button (for admin)
            if (canUndo && onUndo != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    onUndo?.call();
                  },
                  icon: const Icon(Icons.undo, size: 16),
                  label: const Text('Undo Finalization'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.warningAmber,
                    side: BorderSide(
                      color: AppTheme.warningAmber.withOpacity(0.5),
                    ),
                  ),
                ),
              )
            else
              const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactPodium(
    FinalStanding first,
    FinalStanding? second,
    FinalStanding? third,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (second != null)
          _buildPodiumItem(second, '🥈', 55, AppTheme.semiSilver),
        const SizedBox(width: 6),
        _buildPodiumItem(first, '🥇', 75, AppTheme.finalGold, isWinner: true),
        const SizedBox(width: 6),
        if (third != null)
          _buildPodiumItem(third, '🥉', 45, AppTheme.thirdPlaceBronze),
      ],
    );
  }

  Widget _buildPodiumItem(
    FinalStanding standing,
    String medal,
    double height,
    Color color, {
    bool isWinner = false,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(medal, style: TextStyle(fontSize: isWinner ? 24 : 18)),
        const SizedBox(height: 4),
        SizedBox(
          width: 80,
          child: Text(
            standing.team.teamName,
            style: TextStyle(
              fontSize: isWinner ? 12 : 10,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            maxLines: 2,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: 75,
          height: height,
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
            border: Border.all(color: color.withOpacity(0.5)),
          ),
          child: Center(
            child: Text(
              '${standing.position}',
              style: TextStyle(
                fontSize: isWinner ? 24 : 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStandingRow(FinalStanding standing) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2F3A),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: AppTheme.borderGray.withOpacity(0.3),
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
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              standing.team.teamName,
              style: const TextStyle(fontSize: 14, color: AppTheme.textLight),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact button to finalize tournament (shown when all matches complete)
class FinalizeTournamentButton extends StatelessWidget {
  final VoidCallback onPressed;

  const FinalizeTournamentButton({Key? key, required this.onPressed})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: OutlinedButton.icon(
          onPressed: onPressed,
          icon: const Icon(Icons.emoji_events, size: 18),
          label: const Text('Finalize Tournament'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.successGreen,
            side: BorderSide(color: AppTheme.successGreen.withOpacity(0.6)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ),
    );
  }
}
