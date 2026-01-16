import 'package:flutter/material.dart';
import '../../app_theme.dart';
import '../../models/team_tournament_models.dart';

/// Bottom bar widget for DRAFT mode tournaments
/// Shows tournament status and "Start Tournament" button
class DraftModeBottomBar extends StatelessWidget {
  final TeamTournamentState tournament;
  final VoidCallback onStartTournament;
  final bool isLoading;

  const DraftModeBottomBar({
    super.key,
    required this.tournament,
    required this.onStartTournament,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: AppTheme.spacingMedium,
        right: AppTheme.spacingMedium,
        top: AppTheme.spacingMedium,
        bottom: MediaQuery.of(context).padding.bottom + AppTheme.spacingMedium,
      ),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(50),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Status row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.infoBlue.withAlpha(30),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.edit_note, color: AppTheme.infoBlue, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      'DRAFT',
                      style: TextStyle(
                        color: AppTheme.infoBlue,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _getTournamentSummary(),
                  style: AppTheme.smallText.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Start button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: isLoading ? null : onStartTournament,
              icon: isLoading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppTheme.backgroundDark,
                      ),
                    )
                  : const Icon(Icons.play_arrow, size: 24),
              label: Text(
                isLoading ? 'Starting...' : 'Start Tournament',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryTeal,
                foregroundColor: AppTheme.backgroundDark,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getTournamentSummary() {
    final teamCount = tournament.teams.length;
    final matchCount = _getMatchCount();
    final format = _getFormatLabel();
    return '$teamCount teams · $matchCount matches · $format';
  }

  int _getMatchCount() {
    int count = 0;
    for (final round in tournament.rounds ?? <Round>[]) {
      count += round.matches.length as int;
    }
    for (final stage in tournament.stages ?? <Stage>[]) {
      count += stage.matches.length as int;
    }
    for (final group in tournament.groups ?? <Group>[]) {
      for (final round in group.rounds) {
        count += round.matches.length as int;
      }
    }
    return count;
  }

  String _getFormatLabel() {
    switch (tournament.tournamentType) {
      case TeamTournamentType.roundRobin:
        return 'Round Robin';
      case TeamTournamentType.knockout:
        return 'Knockout';
      case TeamTournamentType.groupKnockout:
        return 'Group+Knockout';
    }
  }
}
