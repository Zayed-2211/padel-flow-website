import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../services/mixer_firebase_service.dart';
import '../services/firebase_service.dart';
import 'live_mixer_screen.dart';

class JoinMixerScreen extends StatefulWidget {
  const JoinMixerScreen({super.key});

  @override
  State<JoinMixerScreen> createState() => _JoinMixerScreenState();
}

class _JoinMixerScreenState extends State<JoinMixerScreen> {
  final TextEditingController _codeController = TextEditingController();
  final MixerFirebaseService _tournamentService = MixerFirebaseService();
  bool _isLoading = false;
  bool _checkingFirebase = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _checkFirebaseStatus();
  }

  Future<void> _checkFirebaseStatus() async {
    // Wait a bit for Firebase to initialize
    await Future.delayed(const Duration(seconds: 2));

    if (mounted) {
      setState(() {
        _checkingFirebase = false;
        if (!FirebaseService().isInitialized) {
          _errorMessage =
              'Online features unavailable. Firebase not initialized.';
        }
      });
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _joinTournament() async {
    // Check if Firebase is initialized
    if (!FirebaseService().isInitialized) {
      setState(() {
        _errorMessage =
            'Online features are not available. Please try again later.';
      });
      return;
    }

    final code = _codeController.text.trim().toUpperCase();

    if (code.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter a game code';
      });
      return;
    }

    if (code.length != 6) {
      setState(() {
        _errorMessage = 'Game code must be 6 characters';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Check if tournament exists
      final tournamentData = await _tournamentService.getTournament(code);

      if (tournamentData == null) {
        setState(() {
          _errorMessage = 'Tournament not found';
          _isLoading = false;
        });
        return;
      }

      // Navigate to live tournament screen
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => LiveMixerScreen(gameCode: code),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenHeight < 600;

    return Scaffold(
      appBar: AppBar(title: const Text('Join Tournament')),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 500),
              padding: EdgeInsets.all(
                isSmallScreen ? AppTheme.spacingSmall : AppTheme.spacingMedium,
              ),
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(
                    isSmallScreen
                        ? AppTheme.spacingMedium
                        : AppTheme.spacingXLarge,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.group_add,
                        size: 64,
                        color: AppTheme.primaryTeal,
                      ),
                      const SizedBox(height: AppTheme.spacingLarge),
                      const Text(
                        'Enter Game Code',
                        style: AppTheme.titleText,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppTheme.spacingSmall),
                      const Text(
                        'Ask the tournament creator for the 6-character game code',
                        style: AppTheme.bodyTextSecondary,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppTheme.spacingLarge),
                      if (_checkingFirebase)
                        const Padding(
                          padding: EdgeInsets.all(AppTheme.spacingMedium),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Checking online status...',
                                style: AppTheme.bodyTextSecondary,
                              ),
                            ],
                          ),
                        )
                      else ...[
                        TextField(
                          controller: _codeController,
                          decoration: AppTheme.inputDecoration(
                            hint: 'ABC123',
                          ).copyWith(
                            prefixIcon: const Icon(
                              Icons.qr_code,
                              color: AppTheme.primaryTeal,
                            ),
                            errorText: _errorMessage,
                          ),
                          style: AppTheme.titleText.copyWith(
                            letterSpacing: 4,
                            fontSize: AppTheme.fontSizeLarge,
                          ),
                          textAlign: TextAlign.center,
                          textCapitalization: TextCapitalization.characters,
                          maxLength: 6,
                          enabled:
                              !_checkingFirebase &&
                              FirebaseService().isInitialized,
                          onChanged: (value) {
                            setState(() {
                              _errorMessage = null;
                            });
                          },
                          onSubmitted: (_) => _joinTournament(),
                        ),
                        const SizedBox(height: AppTheme.spacingLarge),
                        ElevatedButton(
                          onPressed:
                              (_isLoading ||
                                      _checkingFirebase ||
                                      !FirebaseService().isInitialized)
                                  ? null
                                  : _joinTournament,
                          style: AppTheme.primaryButton(),
                          child:
                              _isLoading
                                  ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                  : const Text('Join Tournament'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
