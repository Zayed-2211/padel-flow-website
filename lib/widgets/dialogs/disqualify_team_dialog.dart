import 'package:flutter/material.dart';
import '../../app_theme.dart';
import '../../models/team_tournament_models.dart';
import '../../services/tournament_edit_service.dart';

/// Dialog for disqualifying a team from an active tournament
/// Disqualified teams forfeit all remaining matches (walkover)
class DisqualifyTeamDialog extends StatefulWidget {
  final TeamTournamentState tournament;
  final Team? initialTeam;
  final Function(Team team) onDisqualify;

  const DisqualifyTeamDialog({
    super.key,
    required this.tournament,
    required this.onDisqualify,
    this.initialTeam,
  });

  @override
  State<DisqualifyTeamDialog> createState() => _DisqualifyTeamDialogState();
}

class _DisqualifyTeamDialogState extends State<DisqualifyTeamDialog> {
  Team? _selectedTeam;
  late List<Team> _eligibleTeams;

  @override
  void initState() {
    super.initState();
    // Get teams that aren't already disqualified
    _eligibleTeams =
        widget.tournament.teams.where((t) => !t.isDisqualified).toList();
    _selectedTeam = widget.initialTeam;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.getCard(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.errorRed.withAlpha(30),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.block, color: AppTheme.errorRed, size: 22),
          ),
          const SizedBox(width: 12),
          const Text(
            'Disqualify Team',
            style: TextStyle(color: AppTheme.textLight, fontSize: 18),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Warning banner
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.errorRed.withAlpha(15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.errorRed.withAlpha(50)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.warning_amber,
                        color: AppTheme.errorRed,
                        size: 18,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'This action cannot be undone!',
                        style: TextStyle(
                          color: AppTheme.errorRed,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text(
                    'All remaining matches for this team will become walkovers (W.O.). Opponents win automatically.',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Team selector
            const Text(
              'Select Team to Disqualify',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 8),
            _buildTeamDropdown(),

            // Show team info if selected
            if (_selectedTeam != null) ...[
              const SizedBox(height: 16),
              _buildTeamInfo(_selectedTeam!),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _selectedTeam != null ? _confirmDisqualify : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.errorRed,
            foregroundColor: AppTheme.textLight,
            disabledBackgroundColor: AppTheme.textSecondary.withAlpha(50),
          ),
          child: const Text('Disqualify'),
        ),
      ],
    );
  }

  Widget _buildTeamDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppTheme.getSurface(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.errorRed.withAlpha(50)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<Team>(
          value: _selectedTeam,
          isExpanded: true,
          hint: const Text(
            'Select a team',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
          dropdownColor: AppTheme.getCard(context),
          icon: const Icon(
            Icons.arrow_drop_down,
            color: AppTheme.textSecondary,
          ),
          items:
              _eligibleTeams.map((team) {
                final hasPlayed = TournamentEditService.hasTeamPlayed(
                  widget.tournament,
                  team,
                );
                return DropdownMenuItem<Team>(
                  value: team,
                  child: Row(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: AppTheme.primaryTeal.withAlpha(50),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Center(
                          child: Text(
                            '#${team.seedRank ?? 0}',
                            style: const TextStyle(
                              color: AppTheme.primaryTeal,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          team.teamName,
                          style: const TextStyle(
                            color: AppTheme.textLight,
                            fontSize: 14,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (hasPlayed)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.warningAmber.withAlpha(30),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'Played',
                            style: TextStyle(
                              color: AppTheme.warningAmber,
                              fontSize: 10,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              }).toList(),
          onChanged: (team) => setState(() => _selectedTeam = team),
        ),
      ),
    );
  }

  Widget _buildTeamInfo(Team team) {
    final hasPlayed = TournamentEditService.hasTeamPlayed(
      widget.tournament,
      team,
    );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.getSurface(context),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.group,
                color: AppTheme.getTextSecondary(context),
                size: 16,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  team.teamName,
                  style: const TextStyle(
                    color: AppTheme.textLight,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            [
              team.player1DisplayName,
              team.player2DisplayName,
            ].where((p) => p.isNotEmpty).join(' & '),
            style: TextStyle(
              color: AppTheme.getTextSecondary(context),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                hasPlayed ? Icons.check_circle : Icons.pending,
                color:
                    hasPlayed ? AppTheme.successGreen : AppTheme.textSecondary,
                size: 14,
              ),
              const SizedBox(width: 4),
              Text(
                hasPlayed ? 'Has played matches' : 'No matches played yet',
                style: TextStyle(
                  color:
                      hasPlayed
                          ? AppTheme.successGreen
                          : AppTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _confirmDisqualify() {
    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: AppTheme.getCard(ctx),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Icon(Icons.warning, color: AppTheme.errorRed, size: 24),
                const SizedBox(width: 8),
                const Text(
                  'Confirm Disqualification',
                  style: TextStyle(color: AppTheme.textLight, fontSize: 16),
                ),
              ],
            ),
            content: RichText(
              text: TextSpan(
                style: TextStyle(
                  color: AppTheme.getTextSecondary(context),
                  fontSize: 14,
                ),
                children: [
                  const TextSpan(text: 'Are you sure you want to disqualify '),
                  TextSpan(
                    text: _selectedTeam!.teamName,
                    style: const TextStyle(
                      color: AppTheme.errorRed,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const TextSpan(text: '?\n\n'),
                  const TextSpan(
                    text: 'This will:\n',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                  const TextSpan(
                    text: '• Mark all remaining matches as W.O. (Walkover)\n',
                  ),
                  const TextSpan(text: '• Opponents win automatically\n'),
                  const TextSpan(text: '• Cannot be undone'),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx); // Close confirmation
                  Navigator.pop(context); // Close disqualify dialog
                  widget.onDisqualify(_selectedTeam!);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.errorRed,
                  foregroundColor: AppTheme.textLight,
                ),
                child: const Text('Disqualify'),
              ),
            ],
          ),
    );
  }
}
