import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_theme.dart';
import 'live_tournament_screen.dart';
import 'team_tournament_dashboard_screen.dart';
import 'services/team_tournament_utils.dart';

/// Unified Join Tournament Screen - Routes to Mixer or Team based on code length
class UnifiedJoinTournamentScreen extends StatefulWidget {
  const UnifiedJoinTournamentScreen({super.key});

  @override
  State<UnifiedJoinTournamentScreen> createState() =>
      _UnifiedJoinTournamentScreenState();
}

class _UnifiedJoinTournamentScreenState
    extends State<UnifiedJoinTournamentScreen> {
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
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
      appBar: AppBar(
        title: const Text('Join Tournament'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.spacingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Info card
            Card(
              color: AppTheme.infoBlue.withOpacity(0.1),
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.spacingMedium),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline, color: AppTheme.infoBlue),
                        const SizedBox(width: AppTheme.spacingSmall),
                        Text(
                          'Tournament Types',
                          style: AppTheme.titleText.copyWith(
                            color: AppTheme.infoBlue,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    Text(
                      '• 6-digit code → Mixer Tournament',
                      style: AppTheme.bodyText,
                    ),
                    const SizedBox(height: AppTheme.spacingXSmall),
                    Text(
                      '• 8-digit code → Team Tournament',
                      style: AppTheme.bodyText,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacingLarge),

            // Tournament code input
            TextField(
              controller: _codeController,
              decoration: AppTheme.inputDecoration(
                hint: 'Tournament Code',
              ).copyWith(
                prefixIcon: const Icon(Icons.tag),
              ),
              textCapitalization: TextCapitalization.characters,
              onChanged: (value) {
                setState(() {
                  _errorMessage = null;
                });
              },
            ),
            const SizedBox(height: AppTheme.spacingMedium),

            // Password input (optional)
            TextField(
              controller: _passwordController,
              decoration: AppTheme.inputDecoration(
                hint: 'Password (optional)',
              ).copyWith(
                prefixIcon: const Icon(Icons.lock_outline),
              ),
              obscureText: true,
              onChanged: (value) {
                setState(() {
                  _errorMessage = null;
                });
              },
            ),
            const SizedBox(height: AppTheme.spacingSmall),
            Text(
              'Enter password if you want editor access',
              style: AppTheme.labelText,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingLarge),

            // Error message
            if (_errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(AppTheme.spacingMedium),
                decoration: BoxDecoration(
                  color: AppTheme.errorRed.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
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
              const SizedBox(height: AppTheme.spacingMedium),
            ],

            // Join button
            ElevatedButton(
              onPressed: _isLoading ? null : _joinTournament,
              style: AppTheme.primaryButton(),
              child: _isLoading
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
                  : const Text('Join Tournament'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _joinTournament() async {
    final code = _codeController.text.trim().toUpperCase();
    final password = _passwordController.text.trim();

    if (code.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter a tournament code';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Route based on code length
      if (code.length == 6) {
        await _joinMixerTournament(code);
      } else if (code.length == 8) {
        await _joinTeamTournament(code, password);
      } else {
        setState(() {
          _errorMessage = 'Invalid code length. Use 6 digits for Mixer or 8 for Team tournaments';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _joinMixerTournament(String code) async {
    try {
      // Check if tournament exists in Firestore
      final doc = await FirebaseFirestore.instance
          .collection('tournaments')
          .doc(code)
          .get();

      if (!doc.exists) {
        setState(() {
          _errorMessage = 'Tournament not found';
          _isLoading = false;
        });
        return;
      }

      // Navigate to mixer tournament screen
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => LiveTournamentScreen(gameCode: code),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to join mixer tournament: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _joinTeamTournament(String code, String password) async {
    try {
      // Check if tournament exists
      final doc = await FirebaseFirestore.instance
          .collection('team_tournaments')
          .doc(code)
          .get();

      if (!doc.exists) {
        setState(() {
          _errorMessage = 'Tournament not found';
          _isLoading = false;
        });
        return;
      }

      final data = doc.data()!;
      final access = data['access'] as Map<String, dynamic>;
      final allowEditors = access['allowEditors'] as bool? ?? false;
      final editorPasswordHash = access['editorPasswordHash'] as String?;

      // Determine access level
      String accessLevel = 'viewer';

      if (password.isNotEmpty && allowEditors && editorPasswordHash != null) {
        final hashedPassword = TeamTournamentUtils.hashPassword(password);
        if (hashedPassword == editorPasswordHash) {
          accessLevel = 'editor';
        }
      }

      // Store access level locally
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('tournament_${code}_access', accessLevel);

      // Navigate to team tournament dashboard
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => TeamTournamentDashboardScreen(
              tournamentId: code,
              accessLevel: accessLevel,
            ),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to join team tournament: $e';
        _isLoading = false;
      });
    }
  }
}
