import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_theme.dart';
import 'models/team_tournament_models.dart';
import 'services/team_tournament_utils.dart';
import 'services/firebase_service.dart';
import 'team_tournament_dashboard_screen.dart';

/// Team Tournament Creation Flow - 3 Steps
class TeamTournamentSetupScreen extends StatefulWidget {
  const TeamTournamentSetupScreen({super.key});

  @override
  State<TeamTournamentSetupScreen> createState() =>
      _TeamTournamentSetupScreenState();
}

class _TeamTournamentSetupScreenState extends State<TeamTournamentSetupScreen> {
  int _currentStep = 0;
  bool _isCreating = false;

  // Step 1: Basic Info
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _isDoubleMode = false;
  bool _isOnline = false;
  bool _allowEditors = false;
  final _editorPasswordController = TextEditingController();

  // Step 2: Teams
  final _numberOfTeamsController = TextEditingController(text: '4');
  final List<TextEditingController> _teamNameControllers = [];
  final List<TextEditingController> _player1Controllers = [];
  final List<TextEditingController> _player2Controllers = [];

  // Step 3: Courts
  final List<TextEditingController> _locationControllers = [];

  @override
  void initState() {
    super.initState();
    _initializeTeamControllers();
    _initializeLocationControllers();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _editorPasswordController.dispose();
    _numberOfTeamsController.dispose();
    for (var controller in _teamNameControllers) {
      controller.dispose();
    }
    for (var controller in _player1Controllers) {
      controller.dispose();
    }
    for (var controller in _player2Controllers) {
      controller.dispose();
    }
    for (var controller in _locationControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _initializeTeamControllers() {
    final numberOfTeams = int.tryParse(_numberOfTeamsController.text) ?? 4;
    _teamNameControllers.clear();
    _player1Controllers.clear();
    _player2Controllers.clear();

    for (int i = 0; i < numberOfTeams; i++) {
      _teamNameControllers.add(TextEditingController());
      _player1Controllers.add(TextEditingController());
      _player2Controllers.add(TextEditingController());
    }
  }

  void _initializeLocationControllers() {
    _locationControllers.clear();
    // Default courts based on home & away mode
    if (_isDoubleMode) {
      _locationControllers.add(TextEditingController(text: 'Court 1'));
      _locationControllers.add(TextEditingController(text: 'Court 2'));
    } else {
      _locationControllers.add(TextEditingController(text: 'Court 1'));
    }
  }

  void _addLocation() {
    setState(() {
      _locationControllers.add(TextEditingController());
    });
  }

  void _removeLocation(int index) {
    if (_locationControllers.length > 1) {
      setState(() {
        _locationControllers[index].dispose();
        _locationControllers.removeAt(index);
      });
    }
  }

  bool _validateStep1() {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter tournament name'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return false;
    }

    if (_allowEditors && _editorPasswordController.text.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Editor password must be at least 6 characters'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return false;
    }

    return true;
  }

  bool _validateStep2() {
    final numberOfTeams = int.tryParse(_numberOfTeamsController.text) ?? 4;
    
    // Validate number of teams
    if (numberOfTeams < 2 || numberOfTeams > 50) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Number of teams must be between 2 and 50'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return false;
    }

    // Check for duplicate team names (only if entered)
    final teamNames = <String>{};
    for (int i = 0; i < numberOfTeams; i++) {
      final name = _teamNameControllers[i].text.trim();
      if (name.isNotEmpty) {
        if (teamNames.contains(name)) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Team name "$name" is duplicated'),
              backgroundColor: AppTheme.errorRed,
            ),
          );
          return false;
        }
        teamNames.add(name);
      }
    }

    return true;
  }

  bool _validateStep3() {
    // Check at least one location
    if (_locationControllers.isEmpty ||
        _locationControllers.every((c) => c.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one location'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return false;
    }

    return true;
  }

  Future<void> _saveOfflineTournament(TeamTournament tournament) async {
    final prefs = await SharedPreferences.getInstance();
    
    // Get existing offline tournaments
    final offlineTournaments = prefs.getStringList('offline_team_tournaments') ?? [];
    
    // Add new tournament
    offlineTournaments.add(jsonEncode(tournament.toJson()));
    
    // Save back
    await prefs.setStringList('offline_team_tournaments', offlineTournaments);
    
    // Also save individual tournament for quick access
    await prefs.setString('team_tournament_${tournament.tournamentId}', jsonEncode(tournament.toJson()));
  }

  Future<void> _createTournament() async {
    if (!_validateStep3()) return;

    setState(() => _isCreating = true);

    try {
      // Generate unique tournament ID
      final tournamentId = TeamTournamentUtils.generateTournamentId();

      // Get current user ID
      final userId = FirebaseService().currentUserId ?? 'local_user';

      // Create teams
      final numberOfTeams = int.tryParse(_numberOfTeamsController.text) ?? 4;
      final teams = <TeamTournamentTeam>[];
      for (int i = 0; i < numberOfTeams; i++) {
        final teamName = _teamNameControllers[i].text.trim();
        final player1Name = _player1Controllers[i].text.trim();
        final player2Name = _player2Controllers[i].text.trim();
        
        teams.add(TeamTournamentTeam(
          teamId: 't${i + 1}',
          teamNumber: i + 1,
          teamName: teamName.isEmpty ? 'Team ${i + 1}' : teamName,
          player1Name: player1Name.isEmpty ? 'Player 1' : player1Name,
          player2Name: player2Name.isEmpty ? 'Player 2' : player2Name,
          notes: '',
        ));
      }

      // Create locations
      final locations = <TournamentLocation>[];
      for (int i = 0; i < _locationControllers.length; i++) {
        final name = _locationControllers[i].text.trim();
        if (name.isNotEmpty) {
          locations.add(TournamentLocation(
            locationId: 'l${i + 1}',
            locationName: name,
          ));
        }
      }

      // Generate schedule
      final matches = TeamTournamentUtils.generateRoundRobinSchedule(
        teams: teams,
        locations: locations,
        isDoubleMode: _isDoubleMode,
        startDate: DateTime.now(),
      );

      // Initialize standings
      final standings = TeamTournamentUtils.initializeStandings(teams);

      // Create settings
      final settings = TournamentSettings(
        matchMode: _isDoubleMode ? 'double' : 'single',
      );

      // Create access control
      final access = TournamentAccess(
        isOnline: _isOnline,
        allowEditors: _allowEditors,
        editorPassword: _allowEditors
            ? TeamTournamentUtils.hashPassword(
                _editorPasswordController.text.trim())
            : null,
        adminUid: userId,
      );

      // Calculate stats
      final totalRounds = _isDoubleMode
          ? (teams.length % 2 == 0 ? teams.length - 1 : teams.length) * 2
          : (teams.length % 2 == 0 ? teams.length - 1 : teams.length);

      final stats = TournamentStats(
        totalMatches: matches.length,
        completedMatches: 0,
        totalRounds: totalRounds,
        currentRound: 1,
        completionPercentage: 0.0,
      );

      // Create tournament
      final tournament = TeamTournament(
        tournamentId: tournamentId,
        tournamentName: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        createdBy: userId,
        createdAt: DateTime.now(),
        status: 'ongoing',
        settings: settings,
        access: access,
        teams: teams,
        locations: locations,
        matches: matches,
        standings: standings,
        stats: stats,
      );

      // Save to Firestore if online, otherwise save locally
      if (_isOnline && FirebaseService().isInitialized) {
        await FirebaseFirestore.instance
            .collection('team_tournaments')
            .doc(tournamentId)
            .set(tournament.toJson());
      } else {
        // Save offline tournament locally
        await _saveOfflineTournament(tournament);
      }

      if (mounted) {
        // Show success screen with code
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => TournamentCreatedScreen(
              tournamentId: tournamentId,
              tournamentName: tournament.tournamentName,
              editorPassword: _allowEditors
                  ? _editorPasswordController.text.trim()
                  : null,
              isOnline: _isOnline,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating tournament: $e'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCreating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Team Tournament'),
      ),
      body: Stepper(
        currentStep: _currentStep,
        onStepContinue: () {
          if (_currentStep == 0) {
            if (_validateStep1()) {
              setState(() => _currentStep = 1);
            }
          } else if (_currentStep == 1) {
            if (_validateStep2()) {
              setState(() => _currentStep = 2);
            }
          } else if (_currentStep == 2) {
            _createTournament();
          }
        },
        onStepCancel: () {
          if (_currentStep > 0) {
            setState(() => _currentStep--);
          } else {
            Navigator.pop(context);
          }
        },
        controlsBuilder: (context, details) {
          return Padding(
            padding: const EdgeInsets.only(top: AppTheme.spacingMedium),
            child: Row(
              children: [
                ElevatedButton(
                  onPressed: _isCreating ? null : details.onStepContinue,
                  style: AppTheme.primaryButton(),
                  child: _isCreating
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppTheme.backgroundDark,
                          ),
                        )
                      : Text(_currentStep == 2 ? 'Create' : 'Next'),
                ),
                const SizedBox(width: AppTheme.spacingSmall),
                TextButton(
                  onPressed: _isCreating ? null : details.onStepCancel,
                  child: Text(_currentStep == 0 ? 'Cancel' : 'Back'),
                ),
              ],
            ),
          );
        },
        steps: [
          Step(
            title: const Text('Basic Info'),
            isActive: _currentStep >= 0,
            state: _currentStep > 0 ? StepState.complete : StepState.indexed,
            content: _buildStep1(),
          ),
          Step(
            title: const Text('Teams'),
            isActive: _currentStep >= 1,
            state: _currentStep > 1 ? StepState.complete : StepState.indexed,
            content: _buildStep2(),
          ),
          Step(
            title: const Text('Courts'),
            isActive: _currentStep >= 2,
            content: _buildStep3(),
          ),
        ],
      ),
    );
  }

  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _nameController,
          decoration: AppTheme.inputDecoration(hint: 'Tournament Name'),
          style: AppTheme.bodyText,
        ),
        const SizedBox(height: AppTheme.spacingMedium),
        TextField(
          controller: _descriptionController,
          decoration: AppTheme.inputDecoration(hint: 'Description (optional)'),
          style: AppTheme.bodyText,
          maxLines: 3,
        ),
        const SizedBox(height: AppTheme.spacingMedium),
        SwitchListTile(
          title: const Text('Home & Away'),
          subtitle: const Text('Each pair of teams plays twice (home and away). If off, each pair plays once (home only)'),
          value: _isDoubleMode,
          onChanged: (value) {
            setState(() {
              _isDoubleMode = value;
              _initializeLocationControllers(); // Reinitialize courts
            });
          },
        ),
        SwitchListTile(
          title: const Text('Online Mode'),
          subtitle: const Text('Enable real-time sync and sharing'),
          value: _isOnline,
          onChanged: (value) => setState(() => _isOnline = value),
        ),
        if (_isOnline) ...[
          SwitchListTile(
            title: const Text('Allow Editors'),
            subtitle: const Text('Others can edit with password'),
            value: _allowEditors,
            onChanged: (value) => setState(() => _allowEditors = value),
          ),
          if (_allowEditors) ...[
            const SizedBox(height: AppTheme.spacingSmall),
            TextField(
              controller: _editorPasswordController,
              decoration:
                  AppTheme.inputDecoration(hint: 'Editor Password (min 6 chars)'),
              style: AppTheme.bodyText,
              obscureText: true,
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildStep2() {
    final numberOfTeams = int.tryParse(_numberOfTeamsController.text) ?? 4;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _numberOfTeamsController,
          decoration: AppTheme.inputDecoration(hint: 'Number of Teams (2-50)'),
          style: AppTheme.bodyText,
          keyboardType: TextInputType.number,
          onChanged: (value) {
            final num = int.tryParse(value);
            if (num != null && num >= 2 && num <= 50) {
              setState(() {
                _initializeTeamControllers();
              });
            }
          },
        ),
        const SizedBox(height: AppTheme.spacingMedium),
        ...List.generate(numberOfTeams, (i) => _buildTeamCard(i)),
      ],
    );
  }

  Widget _buildTeamCard(int index) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMedium),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Team ${index + 1}',
              style: AppTheme.titleText.copyWith(color: AppTheme.primaryTeal),
            ),
            const SizedBox(height: AppTheme.spacingSmall),
            TextField(
              controller: _teamNameControllers[index],
              decoration: AppTheme.inputDecoration(hint: 'Team Name (optional, defaults to "Team ${index + 1}")'),
              style: AppTheme.bodyText,
            ),
            const SizedBox(height: AppTheme.spacingSmall),
            TextField(
              controller: _player1Controllers[index],
              decoration: AppTheme.inputDecoration(hint: 'Player 1 Name (optional)'),
              style: AppTheme.bodyText,
            ),
            const SizedBox(height: AppTheme.spacingSmall),
            TextField(
              controller: _player2Controllers[index],
              decoration: AppTheme.inputDecoration(hint: 'Player 2 Name (optional)'),
              style: AppTheme.bodyText,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Add courts for matches:',
          style: AppTheme.bodyText,
        ),
        const SizedBox(height: AppTheme.spacingMedium),
        ...List.generate(_locationControllers.length, (i) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppTheme.spacingSmall),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _locationControllers[i],
                    decoration: AppTheme.inputDecoration(
                        hint: 'Court ${i + 1}'),
                    style: AppTheme.bodyText,
                  ),
                ),
                if (_locationControllers.length > 1) ...[
                  const SizedBox(width: AppTheme.spacingSmall),
                  IconButton(
                    icon: const Icon(Icons.delete, color: AppTheme.errorRed),
                    onPressed: () => _removeLocation(i),
                  ),
                ],
              ],
            ),
          );
        }),
        const SizedBox(height: AppTheme.spacingSmall),
        ElevatedButton.icon(
          onPressed: _addLocation,
          icon: const Icon(Icons.add),
          label: const Text('Add Court'),
          style: AppTheme.secondaryButton(),
        ),
      ],
    );
  }
}

/// Success screen showing tournament code
class TournamentCreatedScreen extends StatelessWidget {
  final String tournamentId;
  final String tournamentName;
  final String? editorPassword;
  final bool isOnline;

  const TournamentCreatedScreen({
    super.key,
    required this.tournamentId,
    required this.tournamentName,
    this.editorPassword,
    required this.isOnline,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tournament Created'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
            Navigator.pop(context);
          },
        ),
      ),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 500),
          padding: const EdgeInsets.all(AppTheme.spacingLarge),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.spacingXLarge),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_circle,
                    size: 80,
                    color: AppTheme.successGreen,
                  ),
                  const SizedBox(height: AppTheme.spacingLarge),
                  Text(
                    'Tournament Created!',
                    style: AppTheme.heroText.copyWith(
                      color: AppTheme.successGreen,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppTheme.spacingMedium),
                  Text(
                    tournamentName,
                    style: AppTheme.titleText,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppTheme.spacingLarge),
                  if (isOnline) ...[
                    // Share button
                    ElevatedButton.icon(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (context) => _ShareDialog(
                            tournamentId: tournamentId,
                            editorPassword: editorPassword,
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryTeal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.spacingLarge,
                          vertical: AppTheme.spacingMedium,
                        ),
                      ),
                      icon: const Icon(Icons.share, color: AppTheme.textLight),
                      label: const Text(
                        'Share Tournament Code',
                        style: TextStyle(color: AppTheme.textLight),
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingMedium),
                    const Text(
                      'Tap to share the code with others',
                      style: AppTheme.bodyTextSecondary,
                      textAlign: TextAlign.center,
                    ),
                  ] else ...[
                    const Text(
                      'Offline tournament created',
                      style: AppTheme.bodyTextSecondary,
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: AppTheme.spacingXLarge),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => TeamTournamentDashboardScreen(
                            tournamentId: tournamentId,
                            accessLevel: 'admin',
                          ),
                        ),
                      );
                    },
                    style: AppTheme.primaryButton(),
                    child: const Text('Go to Tournament'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Share Dialog - Shows tournament code and password with copy functionality
class _ShareDialog extends StatefulWidget {
  final String tournamentId;
  final String? editorPassword;

  const _ShareDialog({
    required this.tournamentId,
    this.editorPassword,
  });

  @override
  State<_ShareDialog> createState() => _ShareDialogState();
}

class _ShareDialogState extends State<_ShareDialog> {
  bool _showPassword = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Share Tournament'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Tournament Code',
              style: AppTheme.labelText,
            ),
            const SizedBox(height: AppTheme.spacingSmall),
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingMedium),
              decoration: BoxDecoration(
                color: AppTheme.surfaceDark,
                borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
                border: Border.all(color: AppTheme.primaryTeal, width: 2),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      widget.tournamentId,
                      style: AppTheme.titleText.copyWith(
                        color: AppTheme.primaryTeal,
                        letterSpacing: 3,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.copy, color: AppTheme.primaryTeal),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: widget.tournamentId));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Code copied!'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            if (widget.editorPassword != null) ...[
              const SizedBox(height: AppTheme.spacingLarge),
              const Text(
                'Editor Password',
                style: AppTheme.labelText,
              ),
              const SizedBox(height: AppTheme.spacingSmall),
              Container(
                padding: const EdgeInsets.all(AppTheme.spacingMedium),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceDark,
                  borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
                  border: Border.all(color: AppTheme.warningAmber, width: 2),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        _showPassword ? widget.editorPassword! : '••••••••',
                        style: AppTheme.titleText.copyWith(
                          color: AppTheme.warningAmber,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(
                            _showPassword ? Icons.visibility_off : Icons.visibility,
                            color: AppTheme.warningAmber,
                          ),
                          onPressed: () {
                            setState(() => _showPassword = !_showPassword);
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.copy, color: AppTheme.warningAmber),
                          onPressed: () {
                            Clipboard.setData(
                                ClipboardData(text: widget.editorPassword!));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Password copied!'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTheme.spacingSmall),
              const Text(
                'Share this password with editors only',
                style: AppTheme.labelText,
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
