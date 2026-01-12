import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../services/team_tournament_firebase_service.dart';
import 'live_team_tournament_screen.dart';

/// Join Team Tournament Screen - Join team tournaments with 8-digit code (XXXX-XXXX)
class TeamTournamentJoinScreen extends StatefulWidget {
  const TeamTournamentJoinScreen({super.key});

  @override
  State<TeamTournamentJoinScreen> createState() =>
      _TeamTournamentJoinScreenState();
}

class _TeamTournamentJoinScreenState extends State<TeamTournamentJoinScreen> {
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _firebaseService = TeamMixerFirebaseService();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _codeController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.getBackground(context),
      appBar: AppBar(
        title: const Text('Join Team Tournament'),
        backgroundColor: AppTheme.getBackground(context),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.spacingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Info card
            Card(
              color: AppTheme.infoBlue.withValues(alpha: 0.1),
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.spacingMedium),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.info_outline,
                          color: AppTheme.infoBlue,
                        ),
                        const SizedBox(width: AppTheme.spacingSmall),
                        Text(
                          'Team Tournament',
                          style: AppTheme.titleText.copyWith(
                            color: AppTheme.infoBlue,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    Text(
                      'Enter the 8-digit tournament code (XXXX-XXXX format)',
                      style: AppTheme.bodyText.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    Text(
                      'If a password is set, enter it to become an editor. Otherwise, you\'ll join as a viewer.',
                      style: AppTheme.smallText.copyWith(
                        color: AppTheme.getTextSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacingLarge),

            // Tournament code input
            TextField(
              controller: _codeController,
              decoration: AppTheme.inputDecoration(hint: 'XXXX-XXXX').copyWith(
                prefixIcon: const Icon(Icons.tag, color: AppTheme.primaryTeal),
                labelText: 'Tournament Code',
                labelStyle: TextStyle(
                  color: AppTheme.getTextSecondary(context),
                ),
              ),
              style: const TextStyle(color: Colors.white),
              textCapitalization: TextCapitalization.characters,
              maxLength: 9, // 8 digits + 1 hyphen
              onChanged: (value) {
                setState(() {
                  _errorMessage = null;
                });
                // Auto-format with hyphen
                if (value.length == 4 && !value.contains('-')) {
                  _codeController.text = '$value-';
                  _codeController.selection = TextSelection.fromPosition(
                    TextPosition(offset: _codeController.text.length),
                  );
                }
              },
            ),
            const SizedBox(height: AppTheme.spacingMedium),

            // Password input (optional)
            TextField(
              controller: _passwordController,
              decoration: AppTheme.inputDecoration(
                hint: 'Password (optional)',
              ).copyWith(
                prefixIcon: const Icon(
                  Icons.lock_outline,
                  color: AppTheme.primaryTeal,
                ),
                labelText: 'Editor Password',
                labelStyle: TextStyle(
                  color: AppTheme.getTextSecondary(context),
                ),
              ),
              style: const TextStyle(color: Colors.white),
              obscureText: true,
              onChanged: (value) {
                setState(() {
                  _errorMessage = null;
                });
              },
            ),
            const SizedBox(height: AppTheme.spacingLarge),

            // Error message
            if (_errorMessage != null)
              Container(
                padding: const EdgeInsets.all(AppTheme.spacingMedium),
                decoration: BoxDecoration(
                  color: AppTheme.errorRed.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.errorRed),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: AppTheme.errorRed),
                    const SizedBox(width: AppTheme.spacingSmall),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: AppTheme.bodyText.copyWith(
                          color: AppTheme.errorRed,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (_errorMessage != null)
              const SizedBox(height: AppTheme.spacingMedium),

            // Join button
            ElevatedButton(
              onPressed: _isLoading ? null : _joinTournament,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryTeal,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child:
                  _isLoading
                      ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AppTheme.textLight,
                          ),
                        ),
                      )
                      : const Text(
                        'Join Tournament',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _joinTournament() async {
    final code = _codeController.text.trim().toUpperCase();
    final password = _passwordController.text.trim();

    // Validate code format (XXXX-XXXX)
    if (code.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter a tournament code';
      });
      return;
    }

    if (code.length != 9 || !code.contains('-')) {
      setState(() {
        _errorMessage = 'Invalid code format. Use XXXX-XXXX';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Check if tournament exists
      final tournamentData = await _firebaseService.getTournament(code);

      if (tournamentData == null) {
        setState(() {
          _errorMessage = 'Tournament not found. Please check the code.';
          _isLoading = false;
        });
        return;
      }

      // Check password if provided
      final storedPassword = tournamentData['editorPassword'] as String?;
      final allowEditors = tournamentData['allowEditors'] as bool? ?? false;

      String userRole;
      if (storedPassword != null && storedPassword.isNotEmpty) {
        // Password is set
        if (password.isEmpty) {
          userRole = 'Viewer'; // No password provided = viewer
        } else if (password == storedPassword) {
          userRole = 'Editor'; // Correct password = editor
        } else {
          setState(() {
            _errorMessage = 'Incorrect password. Joining as viewer.';
            _isLoading = false;
          });
          // Still allow joining as viewer
          userRole = 'Viewer';
        }
      } else {
        // No password set
        userRole = allowEditors ? 'Editor' : 'Viewer';
      }

      // Navigate to live tournament screen
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder:
                (context) => LiveTeamTournamentScreen(
                  tournamentCode: code,
                  userRole: userRole,
                  isCreator: false,
                ),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error joining tournament: $e';
        _isLoading = false;
      });
    }
  }
}
