import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_theme.dart';
import 'live_tournament_screen.dart';
import 'screens/live_team_tournament_screen.dart';

/// Join Tournament Screen - Join mixer (6-digit) or team (8-digit) tournaments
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
      appBar: AppBar(title: const Text('Join Tournament')),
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
                      '• 6-digit code: Mixer Tournament\n• 8-digit code: Team Tournament',
                      style: TextStyle(color: AppTheme.getTextPrimary(context)),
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
              ).copyWith(prefixIcon: const Icon(Icons.tag)),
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
              ).copyWith(prefixIcon: const Icon(Icons.lock_outline)),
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
                  borderRadius: BorderRadius.circular(
                    AppTheme.borderRadiusMedium,
                  ),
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
                      : const Text('Join Tournament'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _joinTournament() async {
    var code = _codeController.text.trim().toUpperCase().replaceAll('-', '');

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
      if (code.length == 6) {
        // Mixer tournament (6 digits)
        await _joinMixerTournament(code);
      } else if (code.length == 8) {
        // Team tournament (8 digits) - format as XXXX-XXXX
        final formattedCode = '${code.substring(0, 4)}-${code.substring(4)}';
        await _joinTeamTournament(formattedCode);
      } else if (code.length == 9 && code.contains('-')) {
        // Already formatted team code (XXXX-XXXX)
        await _joinTeamTournament(code);
      } else {
        setState(() {
          _errorMessage =
              'Invalid code. Use 6 digits for Mixer or 8 digits for Team tournaments';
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
      final doc =
          await FirebaseFirestore.instance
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

      // Get access settings
      final data = doc.data()!;
      final allowViewers =
          data['allowViewers'] as bool? ?? false; // Used in error dialog
      final editorPassword = data['editorPassword'] as String?;
      final enteredPassword = _passwordController.text.trim();

      // Simplified logic:
      // Case 1: No password set (allowEditors=true, allowViewers=false, editorPassword=null)
      //         -> Everyone joins as Editor
      // Case 2: Password set (allowEditors=true, allowViewers=true, editorPassword!=null)
      //         -> No password entered = Viewer, Correct password = Editor, Wrong password = retry or join as viewer

      String userRole;

      if (editorPassword == null || editorPassword.isEmpty) {
        // Case 1: No password required - everyone is editor
        userRole = 'Editor';
      } else {
        // Case 2: Password is set
        if (enteredPassword.isEmpty) {
          // No password entered - join as viewer
          userRole = 'Viewer';
        } else {
          // Password entered - check if correct
          if (enteredPassword == editorPassword) {
            userRole = 'Editor';
          } else {
            // Wrong password - show retry dialog
            setState(() {
              _isLoading = false;
            });
            if (mounted) {
              _showPasswordErrorDialog(code, allowViewers);
            }
            return;
          }
        }
      }

      // Navigate to tournament screen with determined role
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder:
                (context) =>
                    LiveTournamentScreen(gameCode: code, userRole: userRole),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to join tournament: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _joinTeamTournament(String code) async {
    try {
      // Check if tournament exists in Firestore
      final doc =
          await FirebaseFirestore.instance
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

      // Get access settings
      final data = doc.data()!;
      final editorPassword = data['editorPassword'] as String?;
      final enteredPassword = _passwordController.text.trim();

      // Determine user role (same logic as mixer)
      String userRole;

      if (editorPassword == null || editorPassword.isEmpty) {
        // No password required - everyone is editor
        userRole = 'Editor';
      } else {
        // Password is set
        if (enteredPassword.isEmpty) {
          // No password entered - join as viewer
          userRole = 'Viewer';
        } else {
          // Password entered - check if correct
          if (enteredPassword == editorPassword) {
            userRole = 'Editor';
          } else {
            // Wrong password - show retry dialog
            setState(() {
              _isLoading = false;
            });
            if (mounted) {
              _showPasswordErrorDialogTeam(code);
            }
            return;
          }
        }
      }

      // Navigate to team tournament screen with determined role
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
        _errorMessage = 'Failed to join tournament: $e';
        _isLoading = false;
      });
    }
  }

  void _showPasswordErrorDialog(String code, bool allowViewers) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.getCard(context),
            title: const Row(
              children: [
                Icon(Icons.error_outline, color: AppTheme.errorRed),
                SizedBox(width: 8),
                Text('Incorrect Password', style: AppTheme.titleText),
              ],
            ),
            content: Text(
              'The editor password you entered is incorrect.',
              style: TextStyle(color: AppTheme.getTextPrimary(context)),
            ),
            actions: [
              if (allowViewers)
                TextButton(
                  onPressed: () {
                    Navigator.pop(context); // Close dialog
                    // Join as viewer
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder:
                            (context) => LiveTournamentScreen(
                              gameCode: code,
                              userRole: 'Viewer',
                            ),
                      ),
                    );
                  },
                  child: const Text(
                    'Join as Viewer',
                    style: TextStyle(color: AppTheme.primaryTeal),
                  ),
                ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context); // Close dialog, stay on join screen
                  _passwordController.clear();
                  setState(() {
                    _errorMessage =
                        'Please try again with the correct password';
                  });
                },
                child: const Text(
                  'Try Again',
                  style: TextStyle(color: AppTheme.primaryTeal),
                ),
              ),
            ],
          ),
    );
  }

  void _showPasswordErrorDialogTeam(String code) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.getCard(context),
            title: const Row(
              children: [
                Icon(Icons.error_outline, color: AppTheme.errorRed),
                SizedBox(width: 8),
                Text('Incorrect Password', style: AppTheme.titleText),
              ],
            ),
            content: Text(
              'The editor password you entered is incorrect.',
              style: TextStyle(color: AppTheme.getTextPrimary(context)),
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  Navigator.pop(context); // Close dialog
                  // Join as viewer
                  final doc =
                      await FirebaseFirestore.instance
                          .collection('team_tournaments')
                          .doc(code)
                          .get();
                  if (doc.exists && mounted) {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder:
                            (context) => LiveTeamTournamentScreen(
                              tournamentCode: code,
                              userRole: 'Viewer',
                              isCreator: false,
                            ),
                      ),
                    );
                  }
                },
                child: const Text(
                  'Join as Viewer',
                  style: TextStyle(color: AppTheme.primaryTeal),
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context); // Close dialog, stay on join screen
                  _passwordController.clear();
                  setState(() {
                    _errorMessage =
                        'Please try again with the correct password';
                  });
                },
                child: const Text(
                  'Try Again',
                  style: TextStyle(color: AppTheme.primaryTeal),
                ),
              ),
            ],
          ),
    );
  }
}
