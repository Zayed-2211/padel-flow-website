import 'package:flutter/material.dart';
import '../../models/team_tournament_models.dart';
import '../../app_theme.dart';
import '../group_card_widget.dart';
import '../stage_card_widget.dart';
import '../round_card_widget.dart';
import '../match_card_widget.dart';
import '../empty_state.dart';

class TeamTournamentMatchesTab extends StatelessWidget {
  final TeamTournamentState tournament;
  final bool canEdit;
  final bool isOffline;
  final Function(Round) onRoundTap;
  final Function(Stage) onStageTap;
  final Function(Group) onGroupTap;
  final Function(TeamMatch) onMatchTap;
  final Future<void> Function() onRefresh;

  const TeamTournamentMatchesTab({
    Key? key,
    required this.tournament,
    required this.canEdit,
    required this.isOffline,
    required this.onRoundTap,
    required this.onStageTap,
    required this.onGroupTap,
    required this.onMatchTap,
    required this.onRefresh,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // For knockout tournaments, use StageCardWidget
    if (tournament.tournamentType == TeamTournamentType.knockout) {
      if (tournament.stages == null || tournament.stages!.isEmpty) {
        return _buildEmptyState('No matches scheduled yet');
      }

      return RefreshIndicator(
        onRefresh: onRefresh,
        color: AppTheme.primaryTeal,
        child: ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: tournament.stages!.length,
          itemBuilder: (context, index) {
            final stage = tournament.stages![index];
            return StageCardWidget(
              stage: stage,
              onTap: () => onStageTap(stage),
              canEdit: canEdit,
            );
          },
        ),
      );
    }

    // For group+knockout, show groups (round robin style) then stages (knockout style)
    if (tournament.tournamentType == TeamTournamentType.groupKnockout) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        color: AppTheme.primaryTeal,
        child: _buildGroupKnockoutRounds(),
      );
    }

    // For other tournament types, use the old match list view
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppTheme.primaryTeal,
      child: _buildMatchesList(),
    );
  }

  Widget _buildEmptyState(String message) {
    return EmptyState(
      icon: Icons.sports_tennis,
      title: 'No Matches',
      message: message,
    );
  }

  /// Build group+knockout rounds page (groups + stages)
  Widget _buildGroupKnockoutRounds() {
    List<Widget> sections = [];

    // Add group cards (each group is a card that opens GroupDetailScreen)
    if (tournament.groups != null && tournament.groups!.isNotEmpty) {
      for (var group in tournament.groups!) {
        sections.add(
          GroupCardWidget(
            group: group, 
            onTap: () => onGroupTap(group),
            teamsAdvancePerGroup: tournament.teamsAdvancePerGroup,
          ),
        );
      }
    }

    // Add separator between groups and knockout stages
    if (tournament.stages != null && tournament.stages!.isNotEmpty) {
      sections.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: Row(
            children: [
              Expanded(
                child: Divider(
                  color: AppTheme.withOpacity(AppTheme.primaryTeal, 0.5),
                  thickness: 2,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'KNOCKOUT STAGE',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryTeal,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              Expanded(
                child: Divider(
                  color: AppTheme.withOpacity(AppTheme.primaryTeal, 0.5),
                  thickness: 2,
                ),
              ),
            ],
          ),
        ),
      );

      // Add knockout stages (using StageCardWidget like knockout)
      for (var stage in tournament.stages!) {
        sections.add(
          StageCardWidget(
            stage: stage,
            onTap: () => onStageTap(stage),
            canEdit: canEdit,
          ),
        );
      }
    }

    if (sections.isEmpty) {
      return _buildEmptyState('No matches scheduled yet');
    }

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: sections,
    );
  }

  Widget _buildMatchesList() {
    List<Widget> matchSections = [];

    if (tournament.tournamentType == TeamTournamentType.roundRobin) {
      // Group by rounds
      if (tournament.rounds != null && tournament.rounds!.isNotEmpty) {
        for (var round in tournament.rounds!) {
          matchSections.add(_buildRoundSection(round));
        }
      } else {
        matchSections.add(_buildEmptyState('No matches scheduled yet'));
      }
    } else if (tournament.tournamentType == TeamTournamentType.groupKnockout) {
      // Show groups first, then knockout stages
      if (tournament.groups != null && tournament.groups!.isNotEmpty) {
        for (var group in tournament.groups!) {
          matchSections.add(_buildGroupSection(group));
        }
      }
      if (tournament.stages != null && tournament.stages!.isNotEmpty) {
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
        for (var stage in tournament.stages!) {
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
                  color: AppTheme.withOpacity(AppTheme.primaryTeal, 0.2),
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
                canEdit: canEdit,
                onTap: () => onMatchTap(match),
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
                  color: AppTheme.withOpacity(AppTheme.statusPlayingNow, 0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.statusPlayingNow),
                ),
                child: Text(
                  stage.stageName,
                  style: AppTheme.bodyText.copyWith(
                    color: AppTheme.statusPlayingNow,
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
                canEdit: canEdit,
                onTap: () => onMatchTap(match),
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
              color: AppTheme.withOpacity(AppTheme.infoBlue, 0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.infoBlue),
            ),
            child: Text(
              group.groupName,
              style: AppTheme.bodyText.copyWith(
                color: AppTheme.infoBlue,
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
                  canEdit: canEdit,
                  onTap: () => onMatchTap(match),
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
}
