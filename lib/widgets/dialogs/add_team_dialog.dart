import 'package:flutter/material.dart';
import '../../app_theme.dart';
import '../../models/team_tournament_models.dart';

/// Dialog for adding a new team during DRAFT mode
/// Uses same pattern as setup screen: P1 & P2 fields, team name auto-generated
class AddTeamDialog extends StatefulWidget {
  final int nextTeamNumber;
  final Function(Team) onAdd;

  const AddTeamDialog({
    super.key,
    required this.nextTeamNumber,
    required this.onAdd,
  });

  @override
  State<AddTeamDialog> createState() => _AddTeamDialogState();
}

class _AddTeamDialogState extends State<AddTeamDialog> {
  late TextEditingController _player1Controller;
  late TextEditingController _player2Controller;
  static const int maxPlayerNameLength = 15;

  @override
  void initState() {
    super.initState();
    _player1Controller = TextEditingController();
    _player2Controller = TextEditingController();
  }

  @override
  void dispose() {
    _player1Controller.dispose();
    _player2Controller.dispose();
    super.dispose();
  }

  /// Generate team name from player names (same logic as setup screen)
  String _generateTeamName() {
    final p1 = _player1Controller.text.trim();
    final p2 = _player2Controller.text.trim();

    if (p1.isNotEmpty && p2.isNotEmpty) {
      return '$p1 & $p2';
    } else if (p1.isNotEmpty) {
      return '$p1 +1';
    } else if (p2.isNotEmpty) {
      return '$p2 +1';
    } else {
      return 'Team ${widget.nextTeamNumber}';
    }
  }

  /// Get display values for player names
  String get _player1Display =>
      _player1Controller.text.trim().isEmpty
          ? 'P1'
          : _player1Controller.text.trim();
  String get _player2Display =>
      _player2Controller.text.trim().isEmpty
          ? 'P2'
          : _player2Controller.text.trim();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.surfaceDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Icon(Icons.group_add, color: AppTheme.primaryTeal),
          const SizedBox(width: 12),
          const Text(
            'Add New Team',
            style: TextStyle(color: AppTheme.textLight),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Team number indicator
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.primaryTeal.withAlpha(20),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryTeal,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Center(
                      child: Text(
                        '${widget.nextTeamNumber}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Team #${widget.nextTeamNumber}',
                    style: const TextStyle(
                      color: AppTheme.primaryTeal,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Player 1 field
            TextField(
              controller: _player1Controller,
              style: const TextStyle(color: AppTheme.textLight),
              maxLength: maxPlayerNameLength,
              decoration: InputDecoration(
                labelText: 'Player 1',
                hintText: 'P1',
                labelStyle: TextStyle(
                  color: AppTheme.getTextSecondary(context),
                ),
                hintStyle: TextStyle(
                  color: AppTheme.textSecondary.withAlpha(100),
                ),
                filled: true,
                fillColor: AppTheme.backgroundDark,
                counterText: '',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                prefixIcon: const Icon(
                  Icons.person,
                  color: AppTheme.primaryTeal,
                  size: 20,
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),

            // & separator
            Center(
              child: Text(
                '&',
                style: TextStyle(
                  color: AppTheme.textSecondary.withAlpha(150),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Player 2 field
            TextField(
              controller: _player2Controller,
              style: const TextStyle(color: AppTheme.textLight),
              maxLength: maxPlayerNameLength,
              decoration: InputDecoration(
                labelText: 'Player 2',
                hintText: 'P2',
                labelStyle: TextStyle(
                  color: AppTheme.getTextSecondary(context),
                ),
                hintStyle: TextStyle(
                  color: AppTheme.textSecondary.withAlpha(100),
                ),
                filled: true,
                fillColor: AppTheme.backgroundDark,
                counterText: '',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                prefixIcon: const Icon(
                  Icons.person_outline,
                  color: AppTheme.primaryTeal,
                  size: 20,
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),

            const SizedBox(height: 16),

            // Preview of generated team name
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.backgroundDark,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.primaryTeal.withAlpha(50)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Team Name Preview:',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _generateTeamName(),
                    style: const TextStyle(
                      color: AppTheme.textLight,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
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
          child: const Text(
            'Cancel',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
        ),
        ElevatedButton.icon(
          onPressed: () {
            final newTeam = Team(
              teamId: widget.nextTeamNumber,
              teamName: _generateTeamName(),
              player1: _player1Display,
              player2: _player2Display,
              seedRank: widget.nextTeamNumber,
            );
            widget.onAdd(newTeam);
            Navigator.pop(context);
          },
          icon: const Icon(Icons.add),
          label: const Text('Add Team'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryTeal,
            foregroundColor: AppTheme.backgroundDark,
          ),
        ),
      ],
    );
  }
}
