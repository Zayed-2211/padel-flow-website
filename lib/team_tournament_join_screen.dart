import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'app_theme.dart';
import 'models/team_tournament_models.dart';
import 'services/team_tournament_utils.dart';
import 'services/firebase_service.dart';
import 'team_tournament_dashboard_screen.dart';

/// Join Team Tournament Screen
class TeamTournamentJoinScreen extends StatefulWidget {
  const TeamTournamentJoinScreen({super.key});

  @override
  State<TeamTournamentJoinScreen> createState() =>
      _TeamTournamentJoinScreenState();
}

class _TeamTournamentJoinScreenState extends State<TeamTournamentJoinScreen> {
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isJoining = false;

  @override
  void dispose() {
    _codeController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _joinTournament() async {
    final code = _codeController.text.trim();

    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter tournament code'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return;
    }

    if (code.length != 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tournament code must be 8 characters'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return;
    }

    setState(() => _isJoining = true);

    try {
      // Query Firestore for tournament
      final doc = await FirebaseFirestore.instance
          .collection('team_tournaments')
          .doc(code)
          .get();

      if (!doc.exists) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Tournament not found'),
              backgroundColor: AppTheme.errorRed,
            ),
          );
        }
        return;
      }

      // Parse tournament data
      final data = doc.data()!;
      final tournament = TeamTournament.fromJson(data);

      // Determine access level
      final currentUserId = FirebaseService().currentUserId ?? 'guest';
      String accessLevel = 'viewer'; // Default to viewer

      // Check if admin
      if (tournament.access.adminUid == currentUserId) {
        accessLevel = 'admin';
      }
      // Check if editor (password provided and valid)
      else if (tournament.access.allowEditors &&
          _passwordController.text.isNotEmpty) {
        final passwordHash = tournament.access.editorPassword;
        if (passwordHash != null &&
            TeamTournamentUtils.verifyPassword(
                _passwordController.text.trim(), passwordHash)) {
          accessLevel = 'editor';
        } else {
          // Wrong password - still open as viewer
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Wrong password, opening as viewer'),
                backgroundColor: AppTheme.warningAmber,
                duration: Duration(seconds: 3),
              ),
            );
          }
        }
      }

      // Save access level locally
      await _saveAccessLevel(code, accessLevel);

      if (mounted) {
        // Navigate to tournament dashboard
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error joining tournament: $e'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isJoining = false);
      }
    }
  }

  Future<void> _saveAccessLevel(String tournamentId, String accessLevel) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Load existing access levels
      final accessLevelsStr = prefs.getString('teamTournamentAccessLevels');
      Map<String, dynamic> accessLevels = {};
      if (accessLevelsStr != null) {
        accessLevels = jsonDecode(accessLevelsStr) as Map<String, dynamic>;
      }
      
      // Save this tournament's access level
      accessLevels[tournamentId] = accessLevel;
      await prefs.setString('teamTournamentAccessLevels', jsonEncode(accessLevels));
    } catch (e) {
      print('Error saving access level: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Join Team Tournament'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.spacingLarge),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.spacingXLarge),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.sports_tennis,
                      size: 64,
                      color: AppTheme.primaryTeal,
                    ),
                    const SizedBox(height: AppTheme.spacingLarge),
                    const Text(
                      'Join Tournament',
                      style: AppTheme.heroText,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppTheme.spacingMedium),
                    const Text(
                      'Enter the 8-character tournament code to join',
                      style: AppTheme.bodyTextSecondary,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppTheme.spacingXLarge),
                    TextField(
                      controller: _codeController,
                      decoration: AppTheme.inputDecoration(
                        hint: 'Tournament Code',
                      ).copyWith(
                        prefixIcon: const Icon(Icons.tag),
                      ),
                      style: AppTheme.bodyText.copyWith(
                        letterSpacing: 2,
                        fontSize: 18,
                      ),
                      textAlign: TextAlign.center,
                      maxLength: 8,
                      textCapitalization: TextCapitalization.characters,
                      enabled: !_isJoining,
                    ),
                    const SizedBox(height: AppTheme.spacingMedium),
                    TextField(
                      controller: _passwordController,
                      decoration: AppTheme.inputDecoration(
                        hint: 'Editor Password (optional)',
                      ).copyWith(
                        prefixIcon: const Icon(Icons.lock),
                      ),
                      style: AppTheme.bodyText,
                      obscureText: true,
                      enabled: !_isJoining,
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    const Text(
                      'Leave password empty to join as viewer (read-only)',
                      style: AppTheme.labelText,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppTheme.spacingXLarge),
                    ElevatedButton(
                      onPressed: _isJoining ? null : _joinTournament,
                      style: AppTheme.primaryButton(),
                      child: _isJoining
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppTheme.backgroundDark,
                              ),
                            )
                          : const Text('Join Tournament'),
                    ),
                    const SizedBox(height: AppTheme.spacingMedium),
                    const Divider(),
                    const SizedBox(height: AppTheme.spacingMedium),
                    const Text(
                      'Access Levels:',
                      style: AppTheme.titleText,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    _buildAccessLevelInfo(
                      'Admin',
                      'Full control (creator only)',
                      AppTheme.successGreen,
                    ),
                    _buildAccessLevelInfo(
                      'Editor',
                      'Can edit matches with password',
                      AppTheme.warningAmber,
                    ),
                    _buildAccessLevelInfo(
                      'Viewer',
                      'Read-only access',
                      AppTheme.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAccessLevelInfo(String title, String description, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingXSmall),
      child: Row(
        children: [
          Icon(Icons.circle, size: 12, color: color),
          const SizedBox(width: AppTheme.spacingSmall),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.bodyText.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  description,
                  style: AppTheme.labelText,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
