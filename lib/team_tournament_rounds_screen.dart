import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_theme.dart';
import 'models/team_tournament_models.dart';
import 'services/team_tournament_utils.dart';

/// Team Tournament Matches by Round Screen
class TeamTournamentRoundsScreen extends StatefulWidget {
  final String tournamentId;
  final String accessLevel;

  const TeamTournamentRoundsScreen({
    super.key,
    required this.tournamentId,
    required this.accessLevel,
  });

  @override
  State<TeamTournamentRoundsScreen> createState() =>
      _TeamTournamentRoundsScreenState();
}

class _TeamTournamentRoundsScreenState
    extends State<TeamTournamentRoundsScreen> {
  int _selectedRound = 1;
  final ScrollController _roundScrollController = ScrollController();

  @override
  void dispose() {
    _roundScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Matches by Round'),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('team_tournaments')
            .doc(widget.tournamentId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline,
                      size: 64, color: AppTheme.errorRed),
                  const SizedBox(height: AppTheme.spacingMedium),
                  Text('Error: ${snapshot.error}'),
                ],
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(
              child: Text('Tournament not found'),
            );
          }

          // Parse tournament data
          final data = snapshot.data!.data()!;
          final tournament = TeamTournament.fromJson(data);

          if (tournament.matches.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.sports, size: 64, color: AppTheme.textSecondary),
                  SizedBox(height: AppTheme.spacingMedium),
                  Text('No matches scheduled', style: AppTheme.titleText),
                ],
              ),
            );
          }

          // Group matches by round
          final matchesByRound = <int, List<TeamTournamentMatch>>{};
          for (var match in tournament.matches) {
            matchesByRound.putIfAbsent(match.roundNumber, () => []).add(match);
          }

          final rounds = matchesByRound.keys.toList()..sort();

          // Ensure selected round is valid
          if (_selectedRound > rounds.length) {
            _selectedRound = rounds.isNotEmpty ? rounds.first : 1;
          }

          return Column(
            children: [
              // Round selector
              _buildRoundSelector(rounds),

              // Matches list
              Expanded(
                child: _buildMatchesList(
                  tournament,
                  matchesByRound[_selectedRound] ?? [],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRoundSelector(List<int> rounds) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingSmall),
      child: ListView.builder(
        key: const PageStorageKey<String>('roundSelector'),
        controller: _roundScrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingMedium),
        itemCount: rounds.length,
        itemBuilder: (context, index) {
          final round = rounds[index];
          final isSelected = round == _selectedRound;

          return Padding(
            padding: const EdgeInsets.only(right: AppTheme.spacingSmall),
            child: ChoiceChip(
              label: Text('Round $round'),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  setState(() => _selectedRound = round);
                }
              },
              selectedColor: AppTheme.primaryTeal,
              backgroundColor: AppTheme.surfaceDark,
              labelStyle: TextStyle(
                color: isSelected ? AppTheme.textLight : AppTheme.textSecondary,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMatchesList(
    TeamTournament tournament,
    List<TeamTournamentMatch> matches,
  ) {
    if (matches.isEmpty) {
      return const Center(
        child: Text('No matches in this round', style: AppTheme.bodyTextSecondary),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMedium),
      itemCount: matches.length,
      itemBuilder: (context, index) {
        final match = matches[index];
        return _buildMatchCard(tournament, match);
      },
    );
  }

  Widget _buildMatchCard(TeamTournament tournament, TeamTournamentMatch match) {
    final homeTeam = tournament.teams.firstWhere(
      (t) => t.teamId == match.homeTeamId,
      orElse: () => TeamTournamentTeam(
        teamId: match.homeTeamId,
        teamNumber: 0,
        teamName: 'Unknown',
        player1Name: '',
        player2Name: '',
      ),
    );

    final awayTeam = tournament.teams.firstWhere(
      (t) => t.teamId == match.awayTeamId,
      orElse: () => TeamTournamentTeam(
        teamId: match.awayTeamId,
        teamNumber: 0,
        teamName: 'Unknown',
        player1Name: '',
        player2Name: '',
      ),
    );

    final location = tournament.locations.firstWhere(
      (l) => l.locationId == match.locationId,
      orElse: () => TournamentLocation(
        locationId: match.locationId,
        locationName: 'Unknown',
      ),
    );

    final canEdit = widget.accessLevel == 'admin' || widget.accessLevel == 'editor';
    
    // Format date
    String dateStr = '';
    if (match.matchDate != null) {
      dateStr = '${match.matchDate!.day}/${match.matchDate!.month}/${match.matchDate!.year}';
    }
    
    String timeStr = match.matchTime.isNotEmpty ? match.matchTime : 'TBD';

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMedium),
      child: Column(
        children: [
          // Header: Match index, Court, Date, Time
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            decoration: BoxDecoration(
              color: AppTheme.surfaceDark,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(AppTheme.borderRadiusMedium),
                topRight: Radius.circular(AppTheme.borderRadiusMedium),
              ),
            ),
            child: Row(
              children: [
                Text(
                  'Match ${match.matchNumber}',
                  style: AppTheme.labelText.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryTeal,
                  ),
                ),
                const SizedBox(width: AppTheme.spacingMedium),
                Icon(Icons.location_on, size: 14, color: AppTheme.textSecondary),
                const SizedBox(width: 4),
                Text(location.locationName, style: AppTheme.labelText),
                const Spacer(),
                if (dateStr.isNotEmpty) ...[
                  Icon(Icons.calendar_today, size: 14, color: AppTheme.textSecondary),
                  const SizedBox(width: 4),
                  Text(dateStr, style: AppTheme.labelText),
                ],
                if (timeStr.isNotEmpty) ...[
                  const SizedBox(width: AppTheme.spacingSmall),
                  Icon(Icons.access_time, size: 14, color: AppTheme.textSecondary),
                  const SizedBox(width: 4),
                  Text(timeStr, style: AppTheme.labelText),
                ],
              ],
            ),
          ),
          
          const Divider(height: 1),
          
          // Teams section
          Padding(
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            child: Column(
              children: [
                // Team names
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        homeTeam.teamName,
                        style: AppTheme.bodyText.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingMedium),
                      child: Text(
                        'vs',
                        style: AppTheme.labelText.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        awayTeam.teamName,
                        style: AppTheme.bodyText.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.spacingSmall),
                
                // Player names
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${homeTeam.player1Name}, ${homeTeam.player2Name}',
                        style: AppTheme.labelText,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppTheme.spacingMedium),
                    Expanded(
                      child: Text(
                        '${awayTeam.player1Name}, ${awayTeam.player2Name}',
                        style: AppTheme.labelText,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                
                // Sets display (if results entered)
                if (match.set1 != null || match.set2 != null || match.set3 != null) ...[
                  const SizedBox(height: AppTheme.spacingMedium),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (match.set1 != null) ...[
                        _buildSetScore(match.set1!.home, match.set1!.away),
                        const SizedBox(width: AppTheme.spacingSmall),
                      ],
                      if (match.set2 != null) ...[
                        _buildSetScore(match.set2!.home, match.set2!.away),
                        const SizedBox(width: AppTheme.spacingSmall),
                      ],
                      if (match.set3 != null) ...[
                        _buildSetScore(match.set3!.home, match.set3!.away),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
          
          const Divider(height: 1),
          
          // Action buttons
          if (canEdit)
            Padding(
              padding: const EdgeInsets.all(AppTheme.spacingMedium),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showEditDetailsDialog(tournament, match),
                      icon: const Icon(Icons.edit, size: 18),
                      label: const Text('Edit Details'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacingMedium),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _showAddResultsDialog(tournament, match, homeTeam, awayTeam),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add Results'),
                      style: AppTheme.primaryButton().copyWith(
                        padding: const MaterialStatePropertyAll(
                          EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSetScore(int home, int away) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spacingSmall,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
        border: Border.all(color: AppTheme.textSecondary.withOpacity(0.3)),
      ),
      child: Text(
        '$home - $away',
        style: AppTheme.bodyText.copyWith(
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
    );
  }

  Future<void> _showEditDetailsDialog(
    TeamTournament tournament,
    TeamTournamentMatch match,
  ) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _EditDetailsDialog(
        match: match,
        locations: tournament.locations,
      ),
    );

    if (result != null && mounted) {
      await _updateMatchDetails(tournament, match, result);
    }
  }

  Future<void> _showAddResultsDialog(
    TeamTournament tournament,
    TeamTournamentMatch match,
    TeamTournamentTeam homeTeam,
    TeamTournamentTeam awayTeam,
  ) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _AddResultsDialog(
        match: match,
        homeTeam: homeTeam,
        awayTeam: awayTeam,
      ),
    );

    if (result != null && mounted) {
      await _updateMatchResults(tournament, match, result);
    }
  }

  Future<void> _updateMatchDetails(
    TeamTournament tournament,
    TeamTournamentMatch match,
    Map<String, dynamic> details,
  ) async {
    try {
      final updatedMatch = TeamTournamentMatch(
        matchId: match.matchId,
        matchNumber: match.matchNumber,
        roundNumber: match.roundNumber,
        homeTeamId: match.homeTeamId,
        awayTeamId: match.awayTeamId,
        matchType: match.matchType,
        locationId: details['locationId'] ?? match.locationId,
        matchDate: details['matchDate'] ?? match.matchDate,
        matchTime: details['matchTime']?.isNotEmpty == true ? details['matchTime'] : match.matchTime,
        status: match.status,
        set1: match.set1,
        set2: match.set2,
        set3: match.set3,
        winnerTeamId: match.winnerTeamId,
        setsWon: match.setsWon,
        notes: match.notes,
      );

      final updatedMatches = tournament.matches.map((m) {
        return m.matchId == match.matchId ? updatedMatch : m;
      }).toList();

      await FirebaseFirestore.instance
          .collection('team_tournaments')
          .doc(widget.tournamentId)
          .update({
        'matches': updatedMatches.map((m) => m.toJson()).toList(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Match details updated!'),
            backgroundColor: AppTheme.successGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    }
  }

  Future<void> _updateMatchResults(
    TeamTournament tournament,
    TeamTournamentMatch match,
    Map<String, dynamic> scores,
  ) async {
    try {
      // Parse scores (allow partial/incremental entry)
      final set1Home = scores['set1Home'] as int?;
      final set1Away = scores['set1Away'] as int?;
      final set2Home = scores['set2Home'] as int?;
      final set2Away = scores['set2Away'] as int?;
      final set3Home = scores['set3Home'] as int?;
      final set3Away = scores['set3Away'] as int?;

      // Create set scores (only if both values present)
      SetScore? set1;
      SetScore? set2;
      SetScore? set3;
      
      if (set1Home != null && set1Away != null) {
        set1 = SetScore(home: set1Home, away: set1Away);
      }
      if (set2Home != null && set2Away != null) {
        set2 = SetScore(home: set2Home, away: set2Away);
      }
      if (set3Home != null && set3Away != null) {
        set3 = SetScore(home: set3Home, away: set3Away);
      }

      // Determine winner (only if at least 2 sets complete)
      String? winnerTeamId;
      Map<String, int>? setsWon;
      String status = 'scheduled';
      
      if (set1 != null && set2 != null) {
        int homeSets = 0;
        int awaySets = 0;
        
        if (set1.home > set1.away) {
          homeSets++;
        } else {
          awaySets++;
        }
        if (set2.home > set2.away) {
          homeSets++;
        } else {
          awaySets++;
        }
        if (set3 != null) {
          if (set3.home > set3.away) {
            homeSets++;
          } else {
            awaySets++;
          }
        }
        
        // Check if match is complete (one team has 2 sets)
        if (homeSets >= 2 || awaySets >= 2) {
          status = 'completed';
          winnerTeamId = homeSets > awaySets ? match.homeTeamId : match.awayTeamId;
          setsWon = {'home': homeSets, 'away': awaySets};
        }
      }

      // Update match
      final updatedMatch = TeamTournamentMatch(
        matchId: match.matchId,
        matchNumber: match.matchNumber,
        roundNumber: match.roundNumber,
        homeTeamId: match.homeTeamId,
        awayTeamId: match.awayTeamId,
        matchType: match.matchType,
        locationId: match.locationId,
        matchDate: match.matchDate,
        matchTime: match.matchTime,
        status: status,
        set1: set1,
        set2: set2,
        set3: set3,
        winnerTeamId: winnerTeamId,
        setsWon: setsWon,
        notes: match.notes,
      );

      // Update matches list
      final updatedMatches = tournament.matches.map((m) {
        return m.matchId == match.matchId ? updatedMatch : m;
      }).toList();

      // Recalculate standings
      final updatedStandings = TeamTournamentUtils.recalculateStandings(
        updatedMatches,
        tournament.teams,
        tournament.settings.pointsForWin,
        tournament.settings.pointsForDraw,
        tournament.settings.pointsForLoss,
      );

      // Calculate stats
      final completedMatches =
          updatedMatches.where((m) => m.status == 'completed').length;
      final completionPercentage =
          (completedMatches / tournament.stats.totalMatches) * 100;

      final updatedStats = TournamentStats(
        totalMatches: tournament.stats.totalMatches,
        completedMatches: completedMatches,
        totalRounds: tournament.stats.totalRounds,
        currentRound: tournament.stats.currentRound,
        completionPercentage: completionPercentage,
      );

      // Update Firestore
      await FirebaseFirestore.instance
          .collection('team_tournaments')
          .doc(widget.tournamentId)
          .update({
        'matches': updatedMatches.map((m) => m.toJson()).toList(),
        'standings': updatedStandings.map((s) => s.toJson()).toList(),
        'stats': updatedStats.toJson(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Match updated successfully!'),
            backgroundColor: AppTheme.successGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating match: $e'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    }
  }
}

/// Edit Details Dialog (Date/Time/Court only)
class _EditDetailsDialog extends StatefulWidget {
  final TeamTournamentMatch match;
  final List<TournamentLocation> locations;

  const _EditDetailsDialog({
    required this.match,
    required this.locations,
  });

  @override
  State<_EditDetailsDialog> createState() => _EditDetailsDialogState();
}

class _EditDetailsDialogState extends State<_EditDetailsDialog> {
  late final TextEditingController _timeController;
  DateTime? _selectedDate;
  String? _selectedLocationId;

  @override
  void initState() {
    super.initState();
    _timeController = TextEditingController(text: widget.match.matchTime);
    _selectedDate = widget.match.matchDate;
    _selectedLocationId = widget.match.locationId;
  }

  @override
  void dispose() {
    _timeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Match Details'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Date picker
            const Text('Date:', style: AppTheme.labelText),
            const SizedBox(height: AppTheme.spacingSmall),
            InkWell(
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _selectedDate ?? DateTime.now(),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2030),
                );
                if (date != null) {
                  setState(() => _selectedDate = date);
                }
              },
              child: Container(
                padding: const EdgeInsets.all(AppTheme.spacingMedium),
                decoration: BoxDecoration(
                  border: Border.all(color: AppTheme.textSecondary.withOpacity(0.3)),
                  borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today, size: 20),
                    const SizedBox(width: AppTheme.spacingSmall),
                    Text(
                      _selectedDate != null
                          ? '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}'
                          : 'Select date',
                      style: AppTheme.bodyText,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacingMedium),
            
            // Time input
            const Text('Time:', style: AppTheme.labelText),
            const SizedBox(height: AppTheme.spacingSmall),
            TextField(
              controller: _timeController,
              decoration: AppTheme.inputDecoration(hint: 'HH:MM'),
              keyboardType: TextInputType.datetime,
            ),
            const SizedBox(height: AppTheme.spacingMedium),
            
            // Location dropdown
            const Text('Court:', style: AppTheme.labelText),
            const SizedBox(height: AppTheme.spacingSmall),
            DropdownButtonFormField<String>(
              value: _selectedLocationId,
              decoration: AppTheme.inputDecoration(hint: 'Select court'),
              items: widget.locations.map((location) {
                return DropdownMenuItem(
                  value: location.locationId,
                  child: Text(location.locationName),
                );
              }).toList(),
              onChanged: (value) => setState(() => _selectedLocationId = value),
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
          onPressed: () {
            Navigator.pop(context, {
              'matchDate': _selectedDate,
              'matchTime': _timeController.text.trim(),
              'locationId': _selectedLocationId,
            });
          },
          style: AppTheme.primaryButton(),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

/// Add Results Dialog (Incremental result entry)
class _AddResultsDialog extends StatefulWidget {
  final TeamTournamentMatch match;
  final TeamTournamentTeam homeTeam;
  final TeamTournamentTeam awayTeam;

  const _AddResultsDialog({
    required this.match,
    required this.homeTeam,
    required this.awayTeam,
  });

  @override
  State<_AddResultsDialog> createState() => _AddResultsDialogState();
}

class _AddResultsDialogState extends State<_AddResultsDialog> {
  late final TextEditingController _set1HomeController;
  late final TextEditingController _set1AwayController;
  late final TextEditingController _set2HomeController;
  late final TextEditingController _set2AwayController;
  late final TextEditingController _set3HomeController;
  late final TextEditingController _set3AwayController;

  @override
  void initState() {
    super.initState();
    _set1HomeController = TextEditingController(text: widget.match.set1?.home.toString() ?? '');
    _set1AwayController = TextEditingController(text: widget.match.set1?.away.toString() ?? '');
    _set2HomeController = TextEditingController(text: widget.match.set2?.home.toString() ?? '');
    _set2AwayController = TextEditingController(text: widget.match.set2?.away.toString() ?? '');
    _set3HomeController = TextEditingController(text: widget.match.set3?.home.toString() ?? '');
    _set3AwayController = TextEditingController(text: widget.match.set3?.away.toString() ?? '');
  }

  @override
  void dispose() {
    _set1HomeController.dispose();
    _set1AwayController.dispose();
    _set2HomeController.dispose();
    _set2AwayController.dispose();
    _set3HomeController.dispose();
    _set3AwayController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Match Results'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.homeTeam.teamName} vs ${widget.awayTeam.teamName}',
              style: AppTheme.bodyText.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppTheme.spacingLarge),
            _buildSetInput('Set 1', _set1HomeController, _set1AwayController),
            const SizedBox(height: AppTheme.spacingMedium),
            _buildSetInput('Set 2', _set2HomeController, _set2AwayController),
            const SizedBox(height: AppTheme.spacingMedium),
            _buildSetInput('Set 3 (optional)', _set3HomeController, _set3AwayController),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saveResults,
          style: AppTheme.primaryButton(),
          child: const Text('Save'),
        ),
      ],
    );
  }

  Widget _buildSetInput(
    String label,
    TextEditingController homeController,
    TextEditingController awayController,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTheme.labelText),
        const SizedBox(height: AppTheme.spacingSmall),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: homeController,
                decoration: AppTheme.inputDecoration(hint: widget.homeTeam.teamName),
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingSmall),
              child: Text('-', style: AppTheme.titleText),
            ),
            Expanded(
              child: TextField(
                controller: awayController,
                decoration: AppTheme.inputDecoration(hint: widget.awayTeam.teamName),
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _saveResults() {
    final set1Home = int.tryParse(_set1HomeController.text);
    final set1Away = int.tryParse(_set1AwayController.text);
    final set2Home = int.tryParse(_set2HomeController.text);
    final set2Away = int.tryParse(_set2AwayController.text);
    final set3Home = int.tryParse(_set3HomeController.text);
    final set3Away = int.tryParse(_set3AwayController.text);

    // Allow partial results (don't require all sets)
    Navigator.pop(context, {
      'set1Home': set1Home,
      'set1Away': set1Away,
      'set2Home': set2Home,
      'set2Away': set2Away,
      'set3Home': set3Home,
      'set3Away': set3Away,
    });
  }
}
