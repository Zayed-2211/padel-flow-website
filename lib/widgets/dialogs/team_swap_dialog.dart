import 'package:flutter/material.dart';
import '../../app_theme.dart';
import '../../models/team_tournament_models.dart';
import '../../services/tournament_edit_service.dart';

/// Dialog for swapping two teams in an active tournament
/// Only teams that haven't played yet can be swapped
class TeamSwapDialog extends StatefulWidget {
  final TeamTournamentState tournament;
  final Team? initialTeam;
  final Function(Team teamA, Team teamB) onSwap;

  const TeamSwapDialog({
    super.key,
    required this.tournament,
    required this.onSwap,
    this.initialTeam,
  });

  @override
  State<TeamSwapDialog> createState() => _TeamSwapDialogState();
}

class _TeamSwapDialogState extends State<TeamSwapDialog> {
  Team? _selectedTeamA;
  Team? _selectedTeamB;
  late List<Team> _swappableTeams;

  @override
  void initState() {
    super.initState();
    _swappableTeams = TournamentEditService.getSwappableTeams(
      widget.tournament,
    );
    _selectedTeamA = widget.initialTeam;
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
              color: AppTheme.primaryTeal.withAlpha(30),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.swap_horiz,
              color: AppTheme.primaryTeal,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            'Swap Teams',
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
            // Info text
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.infoBlue.withAlpha(20),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.infoBlue.withAlpha(50)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: AppTheme.infoBlue, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Only teams that haven\'t played yet can be swapped.',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Team A selector
            const Text(
              'First Team',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 8),
            _buildTeamDropdown(
              value: _selectedTeamA,
              items: _swappableTeams.where((t) => t != _selectedTeamB).toList(),
              onChanged: (team) => setState(() => _selectedTeamA = team),
              hint: 'Select team to swap',
            ),

            const SizedBox(height: 16),

            // Swap icon
            Center(
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.getSurface(context),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.swap_vert,
                  color: AppTheme.primaryTeal,
                  size: 24,
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Team B selector
            const Text(
              'Second Team',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 8),
            _buildTeamDropdown(
              value: _selectedTeamB,
              items: _swappableTeams.where((t) => t != _selectedTeamA).toList(),
              onChanged: (team) => setState(() => _selectedTeamB = team),
              hint: 'Select team to swap with',
            ),

            // No swappable teams warning
            if (_swappableTeams.length < 2)
              Container(
                margin: const EdgeInsets.only(top: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.warningAmber.withAlpha(20),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppTheme.warningAmber.withAlpha(50),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.warning_amber,
                      color: AppTheme.warningAmber,
                      size: 18,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Not enough teams available for swap. Teams that have already played cannot be swapped.',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _canSwap() ? _confirmSwap : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryTeal,
            foregroundColor: AppTheme.textLight,
            disabledBackgroundColor: AppTheme.textSecondary.withAlpha(50),
          ),
          child: const Text('Swap'),
        ),
      ],
    );
  }

  Widget _buildTeamDropdown({
    required Team? value,
    required List<Team> items,
    required Function(Team?) onChanged,
    required String hint,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppTheme.getSurface(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.primaryTeal.withAlpha(50)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<Team>(
          value: value,
          isExpanded: true,
          hint: Text(
            hint,
            style: TextStyle(color: AppTheme.getTextSecondary(context)),
          ),
          dropdownColor: AppTheme.getCard(context),
          icon: const Icon(
            Icons.arrow_drop_down,
            color: AppTheme.textSecondary,
          ),
          items:
              items.map((team) {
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
                    ],
                  ),
                );
              }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  bool _canSwap() {
    return _selectedTeamA != null &&
        _selectedTeamB != null &&
        _selectedTeamA != _selectedTeamB;
  }

  void _confirmSwap() {
    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: AppTheme.getCard(ctx),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text(
              'Confirm Swap',
              style: TextStyle(color: AppTheme.textLight, fontSize: 16),
            ),
            content: RichText(
              text: TextSpan(
                style: TextStyle(
                  color: AppTheme.getTextSecondary(context),
                  fontSize: 14,
                ),
                children: [
                  const TextSpan(text: 'Swap '),
                  TextSpan(
                    text: _selectedTeamA!.teamName,
                    style: const TextStyle(
                      color: AppTheme.primaryTeal,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const TextSpan(text: ' with '),
                  TextSpan(
                    text: _selectedTeamB!.teamName,
                    style: const TextStyle(
                      color: AppTheme.primaryTeal,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const TextSpan(
                    text:
                        '?\n\nThis will swap their positions in all remaining matches.',
                  ),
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
                  Navigator.pop(context); // Close swap dialog
                  widget.onSwap(_selectedTeamA!, _selectedTeamB!);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryTeal,
                  foregroundColor: AppTheme.textLight,
                ),
                child: const Text('Confirm Swap'),
              ),
            ],
          ),
    );
  }
}
