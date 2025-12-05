import 'package:flutter/material.dart';
import '../../models/team_tournament_models.dart';
import '../../app_theme.dart';
import '../round_card_widget.dart';
import '../empty_state.dart';

class TeamTournamentRoundsTab extends StatelessWidget {
  final TeamTournamentState tournament;
  final Function(Round) onRoundTap;
  final Future<void> Function() onRefresh;

  const TeamTournamentRoundsTab({
    Key? key,
    required this.tournament,
    required this.onRoundTap,
    required this.onRefresh,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (tournament.rounds == null || tournament.rounds!.isEmpty) {
      return const EmptyState(
        icon: Icons.sports_tennis,
        title: 'No Rounds',
        message: 'No rounds available',
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppTheme.primaryTeal,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: tournament.rounds!.length,
        itemBuilder: (context, index) {
          final round = tournament.rounds![index];
          return RoundCardWidget(
            round: round,
            onTap: () => onRoundTap(round),
          );
        },
      ),
    );
  }
}
