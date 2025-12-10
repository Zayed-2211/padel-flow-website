import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../models/team_tournament_models.dart';
import '../services/team_tournament_validator.dart';
import '../services/round_robin_generator.dart';
import '../services/knockout_generator.dart';
import '../services/group_knockout_generator.dart';
import '../services/team_tournament_firebase_service.dart';
import '../services/team_tournament_storage.dart';
import '../services/group_distribution_service.dart';
import 'team_tournament_screen.dart';
import 'live_team_tournament_screen.dart';
import 'tournament_preview_screen.dart';
import 'package:provider/provider.dart';
import '../providers/pro_provider.dart';
import 'pro_offer_screen.dart';

/// Screen for creating a new team tournament
class TeamTournamentSetupScreen extends StatefulWidget {
  const TeamTournamentSetupScreen({super.key});

  @override
  State<TeamTournamentSetupScreen> createState() =>
      _TeamTournamentSetupScreenState();
}

class _TeamTournamentSetupScreenState extends State<TeamTournamentSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tournamentNameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _editorPasswordController = TextEditingController();

  // Tournament configuration
  TeamTournamentType _tournamentType = TeamTournamentType.groupKnockout;
  int _setsPerMatch = 3;
  GamesFormat _gamesFormat = GamesFormat.firstTo6;
  int _matchesPerPairing = 1; // For round robin
  int _numberOfTeams = 8; // Default to 8 teams
  bool _createOnline = false;
  String _editorPassword = '';
  
  // Group configuration (for Group+Knockout)
  String _groupSizePreference = 'prefer4';
  int _teamsAdvancePerGroup = 2;

  // Mixed format configuration
  Map<int, GamesFormat> _mixedFormatConfig = {};

  // Team naming option: true = "P1 & P2", false = "Team N"
  bool _usePlayerNamesAsTeamName = true;

  // Teams data (only player1 and player2 now)
  List<Map<String, String>> _teams = [];

  @override
  void initState() {
    super.initState();
    _initializeTeams();
  }

  @override
  void dispose() {
    _tournamentNameController.dispose();
    _descriptionController.dispose();
    _editorPasswordController.dispose();
    super.dispose();
  }

  void _initializeTeams() {
    // Change 6: Initialize with empty strings so placeholders show as hints
    _teams = List.generate(
      _numberOfTeams,
      (index) => {'teamName': '', 'player1': '', 'player2': ''},
    );
  }

  void _updateTeamCount(int newCount) {
    // Change 4 & 5: Enforce minimums based on tournament type
    int minTeams;
    switch (_tournamentType) {
      case TeamTournamentType.roundRobin:
      case TeamTournamentType.knockout:
        minTeams = 3;
        break;
      case TeamTournamentType.groupKnockout:
        minTeams = 8;
        break;
    }

    if (newCount < minTeams || newCount > 32) return;

    setState(() {
      _numberOfTeams = newCount;
      if (_teams.length < newCount) {
        // Add new teams
        for (int i = _teams.length; i < newCount; i++) {
          _teams.add({'teamName': '', 'player1': '', 'player2': ''});
        }
      } else if (_teams.length > newCount) {
        // Remove excess teams
        _teams = _teams.sublist(0, newCount);
      }
    });
  }

  /// Handle back button press
  Future<bool> _onWillPop() async {
    final result = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.getCard(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: AppTheme.warningAmber),
                const SizedBox(width: 12),
                const Text(
                  'Discard Changes?',
                  style: TextStyle(color: AppTheme.textPrimary),
                ),
              ],
            ),
            content: const Text(
              'Are you sure you want to go back? All your tournament setup will be lost.',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text(
                  'Keep Editing',
                  style: TextStyle(color: AppTheme.primaryTeal),
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.errorRed,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Discard',
                  style: TextStyle(color: AppTheme.textLight),
                ),
              ),
            ],
          ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: AppTheme.backgroundDark,
        appBar: AppBar(
          title: const Text('Create Team Tournament'),
          backgroundColor: AppTheme.getSurface(context),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () async {
              if (await _onWillPop()) {
                Navigator.pop(context);
              }
            },
          ),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            children: [
              _buildBasicInformationSection(),
              const SizedBox(height: AppTheme.spacingLarge),
              _buildTournamentFormatSection(),
              const SizedBox(height: AppTheme.spacingLarge),
              _buildMatchConfigurationSection(),
              const SizedBox(height: AppTheme.spacingLarge),
              _buildTeamsSection(),
              const SizedBox(height: AppTheme.spacingLarge),
              _buildOnlineTournamentSection(),
              const SizedBox(height: AppTheme.spacingLarge),
              _buildActionButtons(),
              const SizedBox(height: AppTheme.spacingXLarge),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBasicInformationSection() {
    return Card(
      color: AppTheme.getCard(context),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Basic Information',
                  style: AppTheme.titleText.copyWith(
                    color: AppTheme.textLight,
                    fontSize: 16,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(
                    Icons.info_outline,
                    color: AppTheme.primaryTeal,
                    size: 18,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed:
                      () => _showInfoDialog(
                        'Basic Information',
                        'Enter your tournament name and an optional description.\n\n'
                            'The description supports bilingual text - lines starting with Arabic characters will automatically display right-to-left.',
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _tournamentNameController,
              style: const TextStyle(color: AppTheme.textLight, fontSize: 14),
              decoration: InputDecoration(
                labelText: 'Tournament Name *',
                labelStyle: const TextStyle(fontSize: 13),
                hintText: 'e.g., Summer Championship 2025',
                hintStyle: TextStyle(fontSize: 13, color: AppTheme.textSecondary.withOpacity(0.5)),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                counterText: '',
              ),
              maxLength: 100,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Tournament name is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _descriptionController,
              style: const TextStyle(color: AppTheme.textLight, fontSize: 14),
              decoration: InputDecoration(
                labelText: 'Description (Optional)',
                labelStyle: const TextStyle(fontSize: 13),
                hintText: 'Describe your tournament',
                hintStyle: TextStyle(fontSize: 13, color: AppTheme.textSecondary.withOpacity(0.5)),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                counterText: '',
              ),
              maxLines: 2,
              maxLength: 500,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTournamentFormatSection() {
    return Card(
      color: AppTheme.getCard(context),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Tournament Format',
                  style: AppTheme.titleText.copyWith(
                    color: AppTheme.textLight,
                    fontSize: 16,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(
                    Icons.info_outline,
                    color: AppTheme.primaryTeal,
                    size: 18,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed:
                      () => _showInfoDialog(
                        'Tournament Formats',
                        'ROUND ROBIN\n'
                            'Every team plays against every other team.\n\n'
                            'KNOCKOUT\n'
                            'Single elimination bracket.\n\n'
                            'GROUP + KNOCKOUT\n'
                            'Groups then knockout bracket.',
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<TeamTournamentType>(
              value: _tournamentType,
              style: const TextStyle(color: AppTheme.textLight),
              dropdownColor: AppTheme.getSurface(context),
              decoration: const InputDecoration(
                labelText: 'Tournament Type *',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: TeamTournamentType.roundRobin,
                  child: Text('Round Robin'),
                ),
                DropdownMenuItem(
                  value: TeamTournamentType.knockout,
                  child: Text('Knockout'),
                ),
                DropdownMenuItem(
                  value: TeamTournamentType.groupKnockout,
                  child: Text('Group Stage + Knockout'),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _tournamentType = value;
                    // Improvement 3: Reset to minimum valid team count when format changes
                    if (value == TeamTournamentType.groupKnockout) {
                      _numberOfTeams = GroupDistributionService.getMinTeamCount(_groupSizePreference);
                    } else {
                      _numberOfTeams = 8;
                    }
                    _initializeTeams();
                  });
                }
              },
            ),
            
            // Group Stage Configuration (only for Group+Knockout)
            if (_tournamentType == TeamTournamentType.groupKnockout) ...[
              const SizedBox(height: AppTheme.spacingLarge),
              Container(
                padding: const EdgeInsets.all(AppTheme.spacingMedium),
                decoration: BoxDecoration(
                  color: AppTheme.getSurface(context),
                  borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
                  border: Border.all(color: AppTheme.primaryTeal.withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header with info icon
                    Row(
                      children: [
                        Text(
                          'Group Stage Settings',
                          style: AppTheme.bodyText.copyWith(
                            color: AppTheme.primaryTeal,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(
                            Icons.info_outline,
                            color: AppTheme.primaryTeal,
                            size: 20,
                          ),
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(),
                          onPressed: () => _showInfoDialog(
                            'Group Stage Settings',
                            'TEAMS PER GROUP\n'
                            '• 4 teams: Groups of 4 (min 8, step by 4)\n'
                            '• 3 teams: Groups of 3 (min 6, step by 3)\n'
                            '• Mix: Auto-optimize groups of 4 and 3 (step by 1)\n\n'
                            'TEAMS ADVANCING\n'
                            '• 1 team: Only group winners advance\n'
                            '• 2 teams: Top 2 from each group advance',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTheme.spacingMedium),
                    
                    // Group Size Preference
                    Text(
                      'Teams per Group',
                      style: AppTheme.bodyText.copyWith(color: AppTheme.textLight),
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'prefer4', label: Text('4')),
                          ButtonSegment(value: 'prefer3', label: Text('3')),
                          ButtonSegment(value: 'mix', label: Text('Mix')),
                        ],
                        selected: {_groupSizePreference},
                        onSelectionChanged: (selection) {
                          setState(() {
                            _groupSizePreference = selection.first;
                            // Adjust team count to nearest valid value
                            _numberOfTeams = GroupDistributionService.getNearestValidTeamCount(
                              _numberOfTeams,
                              _groupSizePreference,
                            );
                            _initializeTeams();
                          });
                        },
                        style: ButtonStyle(
                          shape: WidgetStateProperty.all(
                            RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    // Group distribution preview
                    Text(
                      _getGroupDistributionPreview(),
                      style: AppTheme.smallText.copyWith(color: AppTheme.textSecondary),
                    ),
                    
                    const SizedBox(height: AppTheme.spacingMedium),
                    
                    // Teams Advancing
                    Text(
                      'Teams Advancing per Group',
                      style: AppTheme.bodyText.copyWith(color: AppTheme.textLight),
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(value: 1, label: Text('1 team')),
                          ButtonSegment(value: 2, label: Text('2 teams')),
                        ],
                        selected: {_teamsAdvancePerGroup},
                        onSelectionChanged: (selection) {
                          setState(() => _teamsAdvancePerGroup = selection.first);
                        },
                        style: ButtonStyle(
                          shape: WidgetStateProperty.all(
                            RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    // Total qualifying teams info
                    Text(
                      _getKnockoutQualifyingInfo(),
                      style: AppTheme.smallText.copyWith(color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
  
  String _getGroupDistributionPreview() {
    final sizes = GroupDistributionService.calculateGroupSizes(
      _numberOfTeams,
      _groupSizePreference,
    );
    final groupCount = sizes.length;
    
    if (sizes.toSet().length == 1) {
      return '$groupCount groups of ${sizes.first} teams';
    } else {
      return '$groupCount groups: ${sizes.join(", ")} teams';
    }
  }
  
  String _getKnockoutQualifyingInfo() {
    final sizes = GroupDistributionService.calculateGroupSizes(
      _numberOfTeams,
      _groupSizePreference,
    );
    final groupCount = sizes.length;
    final totalQualifying = groupCount * _teamsAdvancePerGroup;
    return '$groupCount groups × $_teamsAdvancePerGroup = $totalQualifying teams in knockout';
  }

  Widget _buildMatchConfigurationSection() {
    return Card(
      color: AppTheme.getCard(context),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Match Configuration',
                  style: AppTheme.titleText.copyWith(
                    color: AppTheme.textLight,
                    fontSize: 16,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(
                    Icons.info_outline,
                    color: AppTheme.primaryTeal,
                    size: 18,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed:
                      () => _showInfoDialog(
                        'Match Configuration',
                        'SETS: Single, Best of 3, Best of 5\n\n'
                            'GAMES: First to 4/6, or Mixed per set',
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Matches per pairing (only for round robin) - Change 3: Dropdown instead of radio
            if (_tournamentType == TeamTournamentType.roundRobin) ...[
              DropdownButtonFormField<int>(
                value: _matchesPerPairing,
                style: const TextStyle(color: AppTheme.textLight),
                dropdownColor: AppTheme.getSurface(context),
                decoration: const InputDecoration(
                  labelText: 'Matches Per Team Pairing *',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 1,
                    child: Text('Single Match (Home only)'),
                  ),
                  DropdownMenuItem(
                    value: 2,
                    child: Text('Double Match (Home & Away)'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _matchesPerPairing = value);
                  }
                },
              ),
              const SizedBox(height: AppTheme.spacingMedium),
            ],

            // Sets per match
            DropdownButtonFormField<int>(
              value: _setsPerMatch,
              style: const TextStyle(color: AppTheme.textLight),
              dropdownColor: AppTheme.getSurface(context),
              decoration: const InputDecoration(
                labelText: 'Sets Per Match *',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 1, child: Text('Single Set')),
                DropdownMenuItem(value: 3, child: Text('Best of 3 Sets')),
                DropdownMenuItem(value: 5, child: Text('Best of 5 Sets')),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _setsPerMatch = value;
                    // Reset mixed format if sets changed
                    if (_gamesFormat == GamesFormat.mixed) {
                      _mixedFormatConfig.clear();
                    }
                  });
                }
              },
            ),
            const SizedBox(height: AppTheme.spacingMedium),

            // Games format
            DropdownButtonFormField<GamesFormat>(
              value: _gamesFormat,
              style: const TextStyle(color: AppTheme.textLight),
              dropdownColor: AppTheme.getSurface(context),
              decoration: const InputDecoration(
                labelText: 'Games Per Set Format *',
                border: OutlineInputBorder(),
              ),
              items: [
                DropdownMenuItem(
                  value: GamesFormat.firstTo4,
                  child: Text(GamesFormat.firstTo4.displayName),
                ),
                DropdownMenuItem(
                  value: GamesFormat.firstTo6,
                  child: Text(GamesFormat.firstTo6.displayName),
                ),
                DropdownMenuItem(
                  value: GamesFormat.bestOf3,
                  child: Text(GamesFormat.bestOf3.displayName),
                ),
                DropdownMenuItem(
                  value: GamesFormat.bestOf5,
                  child: Text(GamesFormat.bestOf5.displayName),
                ),
                if (_setsPerMatch > 1)
                  DropdownMenuItem(
                    value: GamesFormat.mixed,
                    child: Text(GamesFormat.mixed.displayName),
                  ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _gamesFormat = value;
                    if (value == GamesFormat.mixed) {
                      // Initialize mixed format config
                      _mixedFormatConfig = {
                        for (int i = 1; i <= _setsPerMatch; i++)
                          i: GamesFormat.firstTo6,
                      };
                    }
                  });
                }
              },
            ),

            // Mixed format configuration
            if (_gamesFormat == GamesFormat.mixed) ...[
              const SizedBox(height: AppTheme.spacingMedium),
              Container(
                padding: const EdgeInsets.all(AppTheme.spacingMedium),
                decoration: BoxDecoration(
                  color: AppTheme.getSurface(context),
                  borderRadius: BorderRadius.circular(
                    AppTheme.borderRadiusSmall,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Configure Each Set Format',
                      style: AppTheme.bodyText.copyWith(
                        color: AppTheme.textLight,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    ...List.generate(_setsPerMatch, (index) {
                      final setNumber = index + 1;
                      return Padding(
                        padding: const EdgeInsets.only(
                          bottom: AppTheme.spacingSmall,
                        ),
                        child: DropdownButtonFormField<GamesFormat>(
                          value: _mixedFormatConfig[setNumber],
                          style: const TextStyle(color: AppTheme.textLight),
                          dropdownColor: AppTheme.getSurface(context),
                          decoration: InputDecoration(
                            labelText: 'Set $setNumber Format',
                            border: const OutlineInputBorder(),
                          ),
                          items: [
                            DropdownMenuItem(
                              value: GamesFormat.firstTo4,
                              child: Text(GamesFormat.firstTo4.displayName),
                            ),
                            DropdownMenuItem(
                              value: GamesFormat.firstTo6,
                              child: Text(GamesFormat.firstTo6.displayName),
                            ),
                            DropdownMenuItem(
                              value: GamesFormat.bestOf3,
                              child: Text(GamesFormat.bestOf3.displayName),
                            ),
                            DropdownMenuItem(
                              value: GamesFormat.bestOf5,
                              child: Text(GamesFormat.bestOf5.displayName),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                _mixedFormatConfig[setNumber] = value;
                              });
                            }
                          },
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTeamsSection() {
    return Card(
      color: AppTheme.getCard(context),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                Text(
                  'Teams & Players',
                  style: AppTheme.titleText.copyWith(
                    color: AppTheme.textLight,
                    fontSize: 16,
                  ),
                ),
                const Spacer(),
                // Team count controls
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline, size: 22),
                  color: AppTheme.primaryTeal,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () {
                    final step = _tournamentType == TeamTournamentType.groupKnockout
                        ? GroupDistributionService.getTeamCountStep(_groupSizePreference)
                        : 1;
                    final minTeams = _tournamentType == TeamTournamentType.groupKnockout
                        ? GroupDistributionService.getMinTeamCount(_groupSizePreference)
                        : 3;
                    if (_numberOfTeams - step >= minTeams) {
                      _updateTeamCount(_numberOfTeams - step);
                    }
                  },
                ),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryTeal.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppTheme.primaryTeal.withOpacity(0.3)),
                  ),
                  child: Text(
                    '$_numberOfTeams',
                    style: const TextStyle(
                      color: AppTheme.primaryTeal,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline, size: 22),
                  color: AppTheme.primaryTeal,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () {
                    final step = _tournamentType == TeamTournamentType.groupKnockout
                        ? GroupDistributionService.getTeamCountStep(_groupSizePreference)
                        : 1;
                    if (_numberOfTeams + step <= 32) {
                      _updateTeamCount(_numberOfTeams + step);
                    }
                  },
                ),
              ],
            ),
            
            const SizedBox(height: 8),
            
            // Team naming option toggle
            InkWell(
              onTap: () => setState(() => _usePlayerNamesAsTeamName = !_usePlayerNamesAsTeamName),
              borderRadius: BorderRadius.circular(6),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.getSurface(context),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    Icon(
                      _usePlayerNamesAsTeamName ? Icons.check_box : Icons.check_box_outline_blank,
                      color: AppTheme.primaryTeal,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Use "P1 & P2" as team names',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Text(
                      _usePlayerNamesAsTeamName ? 'ON' : 'OFF',
                      style: TextStyle(
                        color: _usePlayerNamesAsTeamName ? AppTheme.successGreen : AppTheme.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Team input cards - compact layout
            ...List.generate(_numberOfTeams, (index) {
              return _buildTeamInputCard(index);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildTeamInputCard(int index) {
    const maxPlayerNameLength = 15;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.getSurface(context),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppTheme.primaryTeal.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Team badge (index)
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppTheme.primaryTeal.withOpacity(0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Center(
              child: Text(
                '${index + 1}',
                style: const TextStyle(
                  color: AppTheme.primaryTeal,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          
          // Player 1 field
          Expanded(
            child: SizedBox(
              height: 40,
              child: TextFormField(
                initialValue: _teams[index]['player1'],
                style: const TextStyle(color: AppTheme.textLight, fontSize: 13),
                maxLength: maxPlayerNameLength,
                decoration: InputDecoration(
                  hintText: 'P1',
                  hintStyle: TextStyle(color: AppTheme.textSecondary.withOpacity(0.5)),
                  counterText: '', // Hide counter
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: BorderSide(color: AppTheme.borderGray.withOpacity(0.3)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: BorderSide(color: AppTheme.borderGray.withOpacity(0.3)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: const BorderSide(color: AppTheme.primaryTeal),
                  ),
                  isDense: true,
                ),
                onChanged: (value) {
                  _teams[index]['player1'] = value;
                },
              ),
            ),
          ),
          
          // Separator
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              '&',
              style: TextStyle(
                color: AppTheme.textSecondary.withOpacity(0.6),
                fontSize: 12,
              ),
            ),
          ),
          
          // Player 2 field
          Expanded(
            child: SizedBox(
              height: 40,
              child: TextFormField(
                initialValue: _teams[index]['player2'],
                style: const TextStyle(color: AppTheme.textLight, fontSize: 13),
                maxLength: maxPlayerNameLength,
                decoration: InputDecoration(
                  hintText: 'P2',
                  hintStyle: TextStyle(color: AppTheme.textSecondary.withOpacity(0.5)),
                  counterText: '', // Hide counter
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: BorderSide(color: AppTheme.borderGray.withOpacity(0.3)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: BorderSide(color: AppTheme.borderGray.withOpacity(0.3)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: const BorderSide(color: AppTheme.primaryTeal),
                  ),
                  isDense: true,
                ),
                onChanged: (value) {
                  _teams[index]['player2'] = value;
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOnlineTournamentSection() {
    return Card(
      color: AppTheme.getCard(context),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Checkbox(
                  value: _createOnline,
                  onChanged: (value) {
                    if (value == true) {
                      final isPro = context.read<ProProvider>().isPro;
                      if (!isPro) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ProOfferScreen(),
                          ),
                        );
                        return;
                      }
                    }
                    setState(() {
                      _createOnline = value ?? false;
                    });
                  },
                ),
                Expanded(
                  child: Text(
                    'Create as Online Tournament',
                    style: AppTheme.bodyText.copyWith(
                      color: AppTheme.textLight,
                    ),
                  ),
                ),
              ],
            ),
            if (_createOnline) ...[
              const SizedBox(height: AppTheme.spacingMedium),
              Container(
                padding: const EdgeInsets.all(AppTheme.spacingMedium),
                decoration: BoxDecoration(
                  color: AppTheme.primaryTeal.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(
                    AppTheme.borderRadiusMedium,
                  ),
                  border: Border.all(
                    color: AppTheme.primaryTeal.withOpacity(0.3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Online Tournament Settings',
                      style: AppTheme.bodyText.copyWith(
                        color: AppTheme.primaryTeal,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    Text(
                      '• No password: Everyone who joins can edit\n'
                      '• With password: Correct password = Editor, No password = Viewer',
                      style: AppTheme.smallText.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingMedium),
                    TextFormField(
                      controller: _editorPasswordController,
                      style: const TextStyle(color: AppTheme.textLight),
                      decoration: const InputDecoration(
                        labelText: 'Editor Password (Optional)',
                        hintText: 'Leave empty for all editors',
                        border: OutlineInputBorder(),
                      ),
                      obscureText: true,
                      onChanged: (value) {
                        _editorPassword = value;
                      },
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _showCancelConfirmation,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: const BorderSide(color: AppTheme.textSecondary),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
          ),
        ),
        const SizedBox(width: AppTheme.spacingMedium),
        Expanded(
          flex: 2,
          child: ElevatedButton(
            onPressed: _createTournament,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryTeal,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Create Tournament',
              style: TextStyle(
                color: AppTheme.textLight,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Show confirmation dialog when user tries to cancel
  void _showCancelConfirmation() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.getCard(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: AppTheme.warningAmber),
                const SizedBox(width: 12),
                const Text(
                  'Discard Changes?',
                  style: TextStyle(color: AppTheme.textPrimary),
                ),
              ],
            ),
            content: const Text(
              'Are you sure you want to cancel? All your tournament setup will be lost.',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'Keep Editing',
                  style: TextStyle(color: AppTheme.primaryTeal),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context); // Close dialog
                  Navigator.pop(context); // Go back
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.errorRed,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Discard',
                  style: TextStyle(color: AppTheme.textLight),
                ),
              ),
            ],
          ),
    );
  }

  void _createTournament() async {
    // Validate form
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Create teams list
    final teams = <Team>[];
    for (int i = 0; i < _teams.length; i++) {
      final teamData = _teams[i];
      
      // Get raw player names (empty string if not provided)
      final p1Raw = teamData['player1']!.trim();
      final p2Raw = teamData['player2']!.trim();
      
      // Truncate player names to prevent overflow (max 15 chars)
      final p1Display = p1Raw.isEmpty ? '' : (p1Raw.length > 15 ? p1Raw.substring(0, 15) : p1Raw);
      final p2Display = p2Raw.isEmpty ? '' : (p2Raw.length > 15 ? p2Raw.substring(0, 15) : p2Raw);
      
      // Generate team name based on toggle and what's filled
      String teamName;
      final hasP1 = p1Display.isNotEmpty;
      final hasP2 = p2Display.isNotEmpty;
      
      if (_usePlayerNamesAsTeamName && (hasP1 || hasP2)) {
        if (hasP1 && hasP2) {
          // Both players: "P1 & P2"
          final combined = '$p1Display & $p2Display';
          teamName = combined.length > 35 ? combined.substring(0, 35) : combined;
        } else if (hasP1) {
          // Only P1: "Name +1"
          teamName = '$p1Display +1';
        } else {
          // Only P2: "Name +1"
          teamName = '$p2Display +1';
        }
      } else {
        // No players or toggle off: use "Team N" format
        teamName = 'Team ${i + 1}';
      }
      
      // For player fields, use display name or default
      final p1Final = p1Display.isEmpty ? 'P1' : p1Display;
      final p2Final = p2Display.isEmpty ? 'P2' : p2Display;
      
      teams.add(
        Team(
          teamId: i + 1,
          teamName: teamName,
          player1: p1Final,
          player2: p2Final,
          seedRank: i + 1, // Sequential seeding
        ),
      );
    }

    // Generate unique tournament ID (timestamp-based like mixer tournaments)
    final tournamentId = DateTime.now().millisecondsSinceEpoch;

    // Create tournament state
    final tournament = TeamTournamentState(
      tournamentId: tournamentId,
      tournamentName: _tournamentNameController.text.trim(),
      descriptionEn:
          _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
      tournamentType: _tournamentType,
      teams: teams,
      setsPerMatch: _setsPerMatch,
      gamesFormat: _gamesFormat,
      mixedFormatConfig:
          _gamesFormat == GamesFormat.mixed ? _mixedFormatConfig : null,
      matchesPerPairing: _matchesPerPairing,
      createdAt: DateTime.now(),
      groupSizePreference: _groupSizePreference,
      teamsAdvancePerGroup: _teamsAdvancePerGroup,
    );

    // Validate tournament
    final errors = TeamTournamentValidator.validateTournamentCreation(
      tournament,
    );
    if (errors.isNotEmpty) {
      showDialog(
        context: context,
        builder:
            (context) => AlertDialog(
              backgroundColor: AppTheme.getCard(context),
              title: const Text(
                'Validation Errors',
                style: TextStyle(color: AppTheme.textLight),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children:
                      errors
                          .map(
                            (error) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.error_outline,
                                    color: AppTheme.errorRed,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      error,
                                      style: const TextStyle(
                                        color: AppTheme.textLight,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            ),
      );
      return;
    }

    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      // Generate tournament schedule based on type
      TeamTournamentState generatedTournament;

      switch (_tournamentType) {
        case TeamTournamentType.roundRobin:
          final rounds = RoundRobinGenerator.generateRoundRobin(
            teams,
            doubleRound: _matchesPerPairing == 2,
          );
          generatedTournament = tournament.copyWith(
            rounds: rounds,
            status: 'draft',
            tournamentStatus: TournamentStatus.draft,
          );
          break;

        case TeamTournamentType.knockout:
          final stages = KnockoutGenerator.generateKnockoutBracket(
            teams,
            seeded: true,
          );
          generatedTournament = tournament.copyWith(
            stages: stages,
            status: 'draft',
            tournamentStatus: TournamentStatus.draft,
          );
          break;

        case TeamTournamentType.groupKnockout:
          // Calculate group sizes based on preference
          final groupSizes = GroupDistributionService.calculateGroupSizes(
            teams.length,
            _groupSizePreference,
          );
          final result = GroupKnockoutGenerator.generateGroupKnockoutWithSizes(
            teams,
            groupSizes: groupSizes,
            teamsAdvancePerGroup: _teamsAdvancePerGroup,
          );
          generatedTournament = tournament.copyWith(
            groups: result['groups'] as List<Group>,
            stages: result['knockout_stages'] as List<Stage>,
            status: 'draft',
            tournamentStatus: TournamentStatus.draft,
          );
          break;
      }

      // If online tournament, save to Firebase
      String? tournamentCode;
      if (_createOnline) {
        final firebaseService = TeamMixerFirebaseService();
        tournamentCode = await firebaseService.createTournament(
          tournamentData: generatedTournament,
          allowViewers: true,
          allowEditors: _editorPassword.isEmpty,
          editorPassword: _editorPassword.isEmpty ? null : _editorPassword,
        );

        // Add code to tournament
        generatedTournament = generatedTournament.copyWith(
          tournamentCode: tournamentCode,
        );
      }

      // Close loading dialog
      if (mounted) Navigator.pop(context);

      // Set user role to Admin for the creator
      generatedTournament = generatedTournament.copyWith(userRole: 'Admin');

      print(
        '🎯 Tournament created with ID: ${generatedTournament.tournamentId}',
      );
      print('🎯 Tournament name: ${generatedTournament.tournamentName}');
      print('🎯 Tournament code: ${generatedTournament.tournamentCode}');
      print('🎯 User role: ${generatedTournament.userRole}');

      // Save to history
      await TeamTournamentStorage().saveToHistory(generatedTournament);
      print('✅ Saved to history');

      // Save as active tournament
      await TeamTournamentStorage().saveActiveTournament(generatedTournament);
      print('✅ Saved as active tournament');

      // Show success message and navigate
      if (mounted) {
        // Build message text
        final message =
            _createOnline && tournamentCode != null
                ? 'Tournament created! Code: $tournamentCode'
                : 'Tournament created!';

        // Show fading snackbar
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: AppTheme.textLight, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(
                      color: AppTheme.textLight,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: AppTheme.successGreen,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 3),
          ),
        );

        // Navigate to tournament screen (now handles DRAFT mode internally)
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => _createOnline && tournamentCode != null
                ? LiveTeamTournamentScreen(
                    tournamentCode: tournamentCode,
                    userRole: 'Admin',
                    isCreator: true,
                  )
                : TeamTournamentScreen(
                    tournament: generatedTournament,
                    isOffline: true,
                    userRole: 'Admin',
                  ),
          ),
        );
      }
    } catch (e) {
      // Close loading dialog
      if (mounted) Navigator.pop(context);

      // Show error
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating tournament: $e'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    }
  }

  // Change 2: Info dialog method with better styling
  void _showInfoDialog(String title, String content) {
    // Split content by double newlines to get paragraphs
    final paragraphs = content.split('\n\n');

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.getCard(context),
            title: Text(
              title,
              style: const TextStyle(
                color: AppTheme.textLight,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children:
                    paragraphs.map((paragraph) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.getSurface(context),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppTheme.primaryTeal.withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          paragraph.trim(),
                          style: const TextStyle(
                            color: AppTheme.textLight,
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                      );
                    }).toList(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'Got it!',
                  style: TextStyle(
                    color: AppTheme.primaryTeal,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
    );
  }
}
