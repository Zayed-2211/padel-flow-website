import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'main.dart';
import 'app_theme.dart';
import 'player_stats_screen.dart';
import 'services/firebase_service.dart';
import 'services/tournament_firebase_service.dart';

class TournamentScreen extends StatefulWidget {
  const TournamentScreen({super.key});

  @override
  State<TournamentScreen> createState() => _TournamentScreenState();
}

class _TournamentScreenState extends State<TournamentScreen> {
  TournamentState? state;
  bool isLoading = true;
  bool isSyncing = false;

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  @override
  void dispose() {
    // Save state on dispose (when leaving screen)
    _saveState();
    super.dispose();
  }

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    final stateStr = prefs.getString('padelTournamentState');
    if (stateStr != null) {
      setState(() {
        state = TournamentState.fromJson(jsonDecode(stateStr));
        isLoading = false;
        
        // Calculate serving order for current match if it doesn't have one
        if (state != null && state!.currentSetIndex >= 0 && state!.currentSetIndex < state!.schedule.length) {
          final currentMatch = state!.schedule[state!.currentSetIndex];
          if (currentMatch.status == 'current' && (currentMatch.servingOrder == null || currentMatch.servingOrder!.isEmpty)) {
            currentMatch.servingOrder = _calculateServingOrder(currentMatch);
          }
        }
      });
    } else {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _saveState() async {
    if (state != null) {
      final prefs = await SharedPreferences.getInstance();
      
      // Save active tournament state locally
      await prefs.setString('padelTournamentState', jsonEncode(state!.toJson()));
      
      // Sync to Firebase if this is an online tournament
      if (state!.gameCode != null && FirebaseService().isInitialized) {
        setState(() => isSyncing = true);
        try {
          await TournamentFirebaseService().updateTournament(
            gameCode: state!.gameCode!,
            tournamentData: state!,
          );
          print('✅ Synced to Firebase: ${state!.gameCode}');
          if (mounted) {
            setState(() => isSyncing = false);
          }
        } catch (e) {
          print('⚠️ Firebase sync failed: $e');
          if (mounted) {
            setState(() => isSyncing = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Sync failed: $e'),
                backgroundColor: AppTheme.errorRed,
                duration: const Duration(seconds: 2),
              ),
            );
          }
          // Continue anyway - local save is more important
        }
      }
    }
  }

  void _updatePlayerWins() {
    if (state == null) return;
    
    for (var player in state!.players) {
      player.wins = 0;
    }

    for (var match in state!.schedule) {
      if (match.status == 'done' && match.winner != null) {
        final winningTeam = match.winner == 1 ? match.team1 : match.team2;
        for (var playerName in winningTeam) {
          final player = state!.players.firstWhere((p) => p.name == playerName);
          player.wins++;
        }
      }
    }
  }

  // Calculate serving counts dynamically from all completed matches
  Map<String, int> _calculateServingCounts() {
    if (state == null) return {};
    
    final servingCounts = <String, int>{};
    
    // Initialize all players with 0
    for (var player in state!.players) {
      servingCounts[player.name] = 0;
    }
    
    // Count serves from all completed matches with cycling
    for (var match in state!.schedule) {
      if (match.status == 'done' && match.servingOrder != null && match.servingOrder!.isNotEmpty) {
        // Add serves based on games played (with cycling for games > 4)
        final orderLength = match.servingOrder!.length;
        final gamesCount = match.gamesCount;
        
        for (var i = 0; i < gamesCount; i++) {
          // Use modulo to cycle through serving order
          final playerName = match.servingOrder![i % orderLength];
          servingCounts[playerName] = (servingCounts[playerName] ?? 0) + 1;
        }
      }
    }
    
    return servingCounts;
  }

  // Recalculate serving history order from all completed matches
  void _recalculateServingHistoryOrder() {
    if (state == null) return;
    
    // Start with initial player order
    final newOrder = <String>[];
    final served = <String>{};
    
    // Process all completed matches in chronological order (with cycling)
    for (var match in state!.schedule) {
      if (match.status == 'done' && match.servingOrder != null && match.servingOrder!.isNotEmpty) {
        final orderLength = match.servingOrder!.length;
        final gamesCount = match.gamesCount;
        
        for (var i = 0; i < gamesCount; i++) {
          // Use modulo to cycle through serving order
          final server = match.servingOrder![i % orderLength];
          if (!served.contains(server)) {
            newOrder.add(server);
            served.add(server);
          }
        }
      }
    }
    
    // Add players who haven't served yet (from original order)
    for (var player in state!.players) {
      if (!served.contains(player.name)) {
        newOrder.add(player.name);
      }
    }
    
    state!.servingHistoryOrder = newOrder;
  }

  List<String> _calculateServingOrder(PadelMatch match) {
    if (state == null) return [];
    
    // Get current serving counts from all completed matches
    final servingCounts = _calculateServingCounts();
    
    // Get all players in this match
    final allMatchPlayers = [...match.team1, ...match.team2];
    
    // Get serving counts for these players
    final playerServingData = <Map<String, dynamic>>[];
    for (var playerName in allMatchPlayers) {
      playerServingData.add({
        'name': playerName,
        'servingCount': servingCounts[playerName] ?? 0,
        'team': match.team1.contains(playerName) ? 1 : 2,
      });
    }
    
    // Sort by serving count (asc), then by serving history order
    playerServingData.sort((a, b) {
      final countCompare = (a['servingCount'] as int).compareTo(b['servingCount'] as int);
      if (countCompare != 0) return countCompare;
      
      // Tiebreaker: use position in servingHistoryOrder
      // Earlier in history = serves first (lower index)
      final aIndex = state!.servingHistoryOrder.indexOf(a['name'] as String);
      final bIndex = state!.servingHistoryOrder.indexOf(b['name'] as String);
      return aIndex.compareTo(bIndex);
    });
    
    // Calculate team totals
    int team1Total = 0;
    int team2Total = 0;
    for (var data in playerServingData) {
      if (data['team'] == 1) {
        team1Total += data['servingCount'] as int;
      } else {
        team2Total += data['servingCount'] as int;
      }
    }
    
    // Determine which team serves first (team with lower total)
    final firstTeam = team1Total <= team2Total ? 1 : 2;
    
    // Get players from each team in sorted order
    final team1Players = playerServingData
        .where((d) => d['team'] == 1)
        .map((d) => d['name'] as String)
        .toList();
    final team2Players = playerServingData
        .where((d) => d['team'] == 2)
        .map((d) => d['name'] as String)
        .toList();
    
    // Build serving order: all 4 players for counting, display only first 2 in UI
    final servingOrder = <String>[];
    if (firstTeam == 1) {
      servingOrder.add(team1Players[0]); // 1st server: Team 1 first player
      servingOrder.add(team2Players[0]); // 2nd server: Team 2 first player
      servingOrder.add(team1Players[1]); // 3rd server: Team 1 second player
      servingOrder.add(team2Players[1]); // 4th server: Team 2 second player
    } else {
      servingOrder.add(team2Players[0]); // 1st server: Team 2 first player
      servingOrder.add(team1Players[0]); // 2nd server: Team 1 first player
      servingOrder.add(team2Players[1]); // 3rd server: Team 2 second player
      servingOrder.add(team1Players[1]); // 4th server: Team 1 second player
    }
    
    return servingOrder;
  }

  void _updateCurrentSet() {
    if (state == null) return;

    // Find current and set to upcoming
    final currentIndex = state!.schedule.indexWhere((s) => s.status == 'current');
    if (currentIndex != -1) {
      state!.schedule[currentIndex].status = 'upcoming';
    }

    // Find next upcoming
    final nextIndex = state!.schedule.indexWhere((s) => s.status == 'upcoming');
    state!.currentSetIndex = nextIndex;
    if (nextIndex != -1) {
      state!.schedule[nextIndex].status = 'current';
      // Calculate serving order for the new current match
      state!.schedule[nextIndex].servingOrder = _calculateServingOrder(state!.schedule[nextIndex]);
    }
  }

  Future<void> _handleMatchAction(int index, String action, {int? team}) async {
    if (state == null) return;
    
    // If tournament was finished, mark it as active again when any change is made
    if (state!.isFinished) {
      state!.isFinished = false;
    }
    
    final match = state!.schedule[index];

    if (action == 'win') {
      // Show dialog to select games count (2-13)
      int selectedGames = 2;
      final gamesCount = await showDialog<int>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            backgroundColor: AppTheme.surfaceDark,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
            ),
            title: const Text('Games Played', style: AppTheme.titleText),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'How many games were played in this set?',
                  style: AppTheme.bodyText,
                ),
                const SizedBox(height: AppTheme.spacingMedium),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingSmall),
                  decoration: BoxDecoration(
                    color: AppTheme.cardDark,
                    borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                    border: Border.all(
                      color: AppTheme.primaryTeal.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: DropdownButton<int>(
                    value: selectedGames,
                    isExpanded: true,
                    underline: const SizedBox(),
                    dropdownColor: AppTheme.cardDark,
                    style: AppTheme.bodyText,
                    items: List.generate(12, (index) => index + 2)
                        .map((games) => DropdownMenuItem(
                              value: games,
                              child: Text('$games Games'),
                            ))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() {
                          selectedGames = value;
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.pop(context, selectedGames),
                style: AppTheme.primaryButton(),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      );
      
      if (gamesCount == null) return; // User cancelled
      
      setState(() {
        match.gamesCount = gamesCount;
        match.status = 'done';
        match.winner = team;
        
        // Ensure serving order is calculated if not already
        if (match.servingOrder == null || match.servingOrder!.isEmpty) {
          match.servingOrder = _calculateServingOrder(match);
        }
        
        // Recalculate serving history order from all matches
        _recalculateServingHistoryOrder();
        
        // Note: Serving counts are now calculated dynamically, no need to update
        
        // Move done match forward
        final firstNonDoneIndex = state!.schedule.indexWhere((s) => s.status != 'done');
        if (firstNonDoneIndex != -1 && index > firstNonDoneIndex) {
          state!.schedule.removeAt(index);
          state!.schedule.insert(firstNonDoneIndex, match);
        }
        
        _updatePlayerWins();
        _updateCurrentSet();
      });
    } else {
      setState(() {
        switch (action) {
          case 'skip':
            match.status = 'skipped';
            if (index == state!.currentSetIndex) {
              _updateCurrentSet();
            }
            break;

          case 'play':
            if (state!.currentSetIndex != -1 && state!.currentSetIndex < state!.schedule.length) {
              state!.schedule[state!.currentSetIndex].status = 'upcoming';
            }
            match.status = 'current';
            state!.currentSetIndex = index;
            
            // Calculate serving order for this match
            match.servingOrder = _calculateServingOrder(match);
            break;

        case 'start-edit':
          for (var m in state!.schedule) {
            m.isEditing = false;
          }
          match.isEditing = true;
          break;

        case 'cancel-edit':
          match.isEditing = false;
          break;

        case 'done-edit':
          match.isEditing = false;
          _updatePlayerWins();
          break;

        case 'change-winner':
          match.winner = match.winner == 1 ? 2 : 1;
          match.isEditing = false;
          _updatePlayerWins();
          break;

          case 'change-games':
            // Toggle between 2 and 3 games (kept for backward compatibility)
            match.gamesCount = match.gamesCount == 2 ? 3 : 2;
            break;

          case 'mark-skipped':
            match.status = 'skipped';
            match.winner = null;
            match.isEditing = false;
            _updatePlayerWins();
            _updateCurrentSet();
            break;
        }
      });
    }
    
    // Save state (includes history backup) after every action to prevent data loss
    await _saveState();
  }

  void _showRankings() {
    if (state == null) return;

    _updatePlayerWins();
    final sortedPlayers = List<Player>.from(state!.players)
      ..sort((a, b) => b.wins.compareTo(a.wins));
    
    // Get serving counts dynamically
    final servingCounts = _calculateServingCounts();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        ),
        title: const Text(
          'Player Rankings',
          style: AppTheme.titleText,
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: sortedPlayers.length,
            itemBuilder: (context, index) {
              final player = sortedPlayers[index];
              return InkWell(
                onTap: () {
                  Navigator.pop(context); // Close rankings dialog
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => PlayerStatsScreen(
                        playerName: player.name,
                        allMatches: state!.schedule,
                        allPlayers: state!.players,
                      ),
                    ),
                  );
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: AppTheme.spacingSmall),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spacingMedium,
                    vertical: AppTheme.spacingSmall,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.cardDark,
                    borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                    border: Border.all(
                      color: AppTheme.primaryTeal.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${index + 1}. ${player.name}',
                              style: AppTheme.bodyText.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: AppTheme.spacingXSmall),
                            Row(
                              children: [
                                Text(
                                  '${player.wins} Wins',
                                  style: AppTheme.smallText.copyWith(
                                    color: AppTheme.successGreen,
                                  ),
                                ),
                                const SizedBox(width: AppTheme.spacingSmall),
                                Container(
                                  width: 1,
                                  height: 12,
                                  color: AppTheme.textSecondary.withOpacity(0.3),
                                ),
                                const SizedBox(width: AppTheme.spacingSmall),
                                Icon(
                                  Icons.sports_tennis,
                                  size: 14,
                                  color: AppTheme.primaryTeal,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${servingCounts[player.name] ?? 0} Serves',
                                  style: AppTheme.smallText.copyWith(
                                    color: AppTheme.primaryTeal,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios,
                        size: 16,
                        color: AppTheme.textSecondary,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: AppTheme.primaryButton(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmExtendTournament() async {
    if (state == null) return;
    
    // If tournament was finished, mark it as active again
    if (state!.isFinished) {
      state!.isFinished = false;
    }
    
    final originalSetCount = state!.schedule.length;
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        ),
        title: Text(
          'Extend Tournament?',
          style: AppTheme.titleText.copyWith(color: AppTheme.primaryTeal),
        ),
        content: Text(
          'This will add $originalSetCount more sets to the tournament with the same optimized order. Are you sure?',
          style: AppTheme.bodyText,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: AppTheme.secondaryButton(),
            child: const Text('Cancel'),
          ),
          const SizedBox(width: AppTheme.spacingSmall),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: AppTheme.primaryButton(),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        final currentMaxIndex = state!.schedule.map((m) => m.originalIndex).reduce((a, b) => a > b ? a : b);
        
        // Create copies of all existing matches with new indices
        final newMatches = <PadelMatch>[];
        for (var i = 0; i < originalSetCount; i++) {
          final originalMatch = state!.schedule[i];
          newMatches.add(PadelMatch(
            team1: List<String>.from(originalMatch.team1),
            team2: List<String>.from(originalMatch.team2),
            sittingOut: originalMatch.sittingOut,
            status: 'upcoming',
            originalIndex: currentMaxIndex + 1 + i,
          ));
        }
        
        state!.schedule.addAll(newMatches);
      });
      
      // Save state (includes history backup)
      await _saveState();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Added $originalSetCount more sets!'),
            backgroundColor: AppTheme.successGreen,
          ),
        );
      }
    }
  }

  Future<void> _confirmEndTournament() async {
    if (state == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error: Tournament data not loaded')),
        );
      }
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        ),
        title: Text(
          'End Tournament?',
          style: AppTheme.titleText.copyWith(color: AppTheme.errorRed),
        ),
        content: const Text(
          'This will finish the tournament and save it to your history. Are you sure?',
          style: AppTheme.bodyText,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: AppTheme.secondaryButton(),
            child: const Text('Cancel'),
          ),
          const SizedBox(width: AppTheme.spacingSmall),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: AppTheme.dangerButton(),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      // Mark tournament as finished and save to history
      state!.isFinished = true;
      
      // Save to history
      final prefs = await SharedPreferences.getInstance();
      final historyStr = prefs.getString('padelTournamentsHistory');
      List<Map<String, dynamic>> history = [];
      if (historyStr != null) {
        final historyJson = jsonDecode(historyStr) as List;
        history = historyJson.map((h) => h as Map<String, dynamic>).toList();
      }
      
      // Add finished tournament to history
      history.add(state!.toJson());
      await prefs.setString('padelTournamentsHistory', jsonEncode(history));
      
      // Clear active tournament - remove saved state completely
      await prefs.remove('padelTournamentState');

      if (mounted) {
        Navigator.popUntil(context, (route) => route.isFirst);
      }
    }
  }

  void _showGameCodeDialog(BuildContext context) {
    if (state?.gameCode == null) return;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        title: const Row(
          children: [
            Icon(Icons.share, color: AppTheme.primaryTeal),
            SizedBox(width: 8),
            Text('Share Tournament', style: AppTheme.titleText),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Share this code with other players to let them join:',
              style: AppTheme.bodyText,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingLarge),
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingLarge),
              decoration: BoxDecoration(
                color: AppTheme.surfaceDark,
                borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
                border: Border.all(
                  color: AppTheme.primaryTeal,
                  width: 2,
                ),
              ),
              child: Text(
                state!.gameCode!,
                style: AppTheme.heroText.copyWith(
                  color: AppTheme.primaryTeal,
                  letterSpacing: 8,
                  fontSize: 32,
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacingLarge),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: state!.gameCode!));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Game code ${state!.gameCode!} copied!'),
                      backgroundColor: AppTheme.successGreen,
                      duration: const Duration(seconds: 2),
                    ),
                  );
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.copy),
                label: const Text('Copy Code'),
                style: AppTheme.primaryButton(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (state == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Tournament')),
        body: const Center(child: Text('No tournament found')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Text('Tournament Schedule'),
            if (isSyncing) ...[
              const SizedBox(width: 12),
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white70),
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (state!.gameCode != null) ...[
            if (!isSyncing)
              const Padding(
                padding: EdgeInsets.only(right: 8),
                child: Icon(Icons.cloud_done, color: Colors.white70, size: 20),
              ),
            IconButton(
              icon: const Icon(Icons.share),
              onPressed: () => _showGameCodeDialog(context),
              tooltip: 'Share game code',
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            child: Text(
              '${state!.players.length} Players · ${state!.schedule.length} Total Sets',
              style: AppTheme.bodyTextSecondary,
            ),
          ),
          Expanded(
            child: Builder(
              builder: (context) {
                // Sort matches: done/skipped first, then current, then upcoming
                // But maintain within each group their original order
                final sortedMatches = List<MapEntry<int, PadelMatch>>.from(
                  state!.schedule.asMap().entries,
                );
                
                sortedMatches.sort((a, b) {
                  final aMatch = a.value;
                  final bMatch = b.value;
                  
                  // Priority: done/skipped (2) > upcoming/current (0)
                  // Don't separate current from upcoming - only move completed to top
                  int getPriority(String status) {
                    if (status == 'done' || status == 'skipped') return 2;
                    return 0; // Both current and upcoming stay in original order
                  }
                  
                  final aPriority = getPriority(aMatch.status);
                  final bPriority = getPriority(bMatch.status);
                  
                  if (aPriority != bPriority) {
                    return bPriority.compareTo(aPriority); // Higher priority first
                  }
                  
                  // Within same priority, maintain original order
                  return aMatch.originalIndex.compareTo(bMatch.originalIndex);
                });
                
                return ListView.builder(
                  padding: const EdgeInsets.all(AppTheme.spacingMedium),
                  itemCount: sortedMatches.length,
                  itemBuilder: (context, displayIndex) {
                    final originalIndex = sortedMatches[displayIndex].key;
                    return _buildMatchCard(originalIndex);
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _showRankings,
                    style: AppTheme.secondaryButton(),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Rankings'),
                    ),
                  ),
                ),
                const SizedBox(width: AppTheme.spacingSmall),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _confirmExtendTournament,
                    style: AppTheme.primaryButton(),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Extend'),
                    ),
                  ),
                ),
                const SizedBox(width: AppTheme.spacingSmall),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _confirmEndTournament,
                    style: AppTheme.dangerButton(),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('End'),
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

  Widget _buildMatchCard(int index) {
    final match = state!.schedule[index];
    
    Color cardColor;
    Color? borderColor;
    Widget? statusWidget;
    List<Widget> actionButtons = [];

    if (match.isEditing) {
      cardColor = AppTheme.cardDark;
      borderColor = AppTheme.primaryTeal;
      statusWidget = _buildStatusChip('EDITING', AppTheme.primaryTeal);
      
      final otherTeam = match.winner == 1 ? match.team2 : match.team1;
      actionButtons = [
        const SizedBox(height: AppTheme.spacingMedium),
        SizedBox(
          height: 52,
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: ElevatedButton(
                  onPressed: () => _handleMatchAction(index, 'change-winner'),
                  style: AppTheme.primaryButton(fontSize: AppTheme.fontSizeSmall),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Winner: ${otherTeam[0]} & ${otherTeam[1]}'),
                  ),
                ),
              ),
              const SizedBox(width: AppTheme.spacingSmall),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () => _handleMatchAction(index, 'mark-skipped'),
                  style: AppTheme.warningButton(fontSize: AppTheme.fontSizeMedium),
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Skip', textAlign: TextAlign.center),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTheme.spacingSmall),
        Row(
          children: [
            const Expanded(
              flex: 2,
              child: Text(
                'Games:',
                style: AppTheme.bodyText,
                textAlign: TextAlign.right,
              ),
            ),
            const SizedBox(width: AppTheme.spacingSmall),
            Expanded(
              flex: 3,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingSmall),
                decoration: BoxDecoration(
                  color: AppTheme.cardDark,
                  borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                  border: Border.all(
                    color: AppTheme.primaryTeal.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: DropdownButton<int>(
                  value: match.gamesCount,
                  isExpanded: true,
                  underline: const SizedBox(),
                  dropdownColor: AppTheme.cardDark,
                  style: AppTheme.bodyText,
                  items: List.generate(12, (index) => index + 2)
                      .map((games) => DropdownMenuItem(
                            value: games,
                            child: Text('$games Games'),
                          ))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        match.gamesCount = value;
                      });
                    }
                  },
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingMedium),
        Row(
          children: [
            Expanded(
              child: ElevatedButton(
                onPressed: () => _handleMatchAction(index, 'done-edit'),
                style: AppTheme.primaryButton(fontSize: AppTheme.fontSizeMedium),
                child: const Text('Done'),
              ),
            ),
            const SizedBox(width: AppTheme.spacingSmall),
            Expanded(
              child: TextButton(
                onPressed: () => _handleMatchAction(index, 'cancel-edit'),
                style: AppTheme.secondaryButton(fontSize: AppTheme.fontSizeMedium),
                child: const Text('Cancel'),
              ),
            ),
          ],
        ),
      ];
    } else {
      switch (match.status) {
        case 'done':
          cardColor = AppTheme.successGreen.withOpacity(0.15);
          borderColor = AppTheme.successGreen;
          statusWidget = _buildStatusChip(
            '${match.winner == 1 ? 'TEAM 1 WON' : 'TEAM 2 WON'} (${match.gamesCount} games)',
            AppTheme.successGreen,
          );
          actionButtons = [
            const SizedBox(height: AppTheme.spacingMedium),
            TextButton(
              onPressed: () => _handleMatchAction(index, 'start-edit'),
              style: AppTheme.secondaryButton(fontSize: AppTheme.fontSizeMedium),
              child: const Text('Edit'),
            ),
          ];
          break;

        case 'current':
          cardColor = AppTheme.surfaceDark;
          borderColor = AppTheme.warningAmber;
          statusWidget = _buildStatusChip('NOW PLAYING', AppTheme.warningAmber);
          actionButtons = [
            const SizedBox(height: AppTheme.spacingMedium),
            SizedBox(
              height: 52,
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: ElevatedButton(
                      onPressed: () => _handleMatchAction(index, 'win', team: 1),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.team1Bg,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                        ),
                      ),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Team 1 Won', textAlign: TextAlign.center),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacingSmall),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () => _handleMatchAction(index, 'skip'),
                      style: AppTheme.secondaryButton(fontSize: AppTheme.fontSizeMedium),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Skip', textAlign: TextAlign.center),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacingSmall),
                  Expanded(
                    flex: 3,
                    child: ElevatedButton(
                      onPressed: () => _handleMatchAction(index, 'win', team: 2),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.team2Bg,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                        ),
                      ),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Team 2 Won', textAlign: TextAlign.center),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ];
          break;

        case 'skipped':
          cardColor = AppTheme.surfaceDark.withOpacity(0.5);
          borderColor = AppTheme.borderGray;
          statusWidget = _buildStatusChip('SKIPPED', AppTheme.textSecondary);
          actionButtons = [
            const SizedBox(height: AppTheme.spacingMedium),
            Center(
              child: SizedBox(
                width: 200,
                child: ElevatedButton(
                  onPressed: () => _handleMatchAction(index, 'play'),
                  style: AppTheme.primaryButton(fontSize: AppTheme.fontSizeMedium),
                  child: const Text('Play Now', textAlign: TextAlign.center),
                ),
              ),
            ),
          ];
          break;

        default: // upcoming
          cardColor = AppTheme.surfaceDark;
          borderColor = AppTheme.borderGray;
          actionButtons = [
            const SizedBox(height: AppTheme.spacingMedium),
            Center(
              child: SizedBox(
                width: 200,
                child: ElevatedButton(
                  onPressed: () => _handleMatchAction(index, 'play'),
                  style: AppTheme.secondaryButton(fontSize: AppTheme.fontSizeMedium),
                  child: const Text('Play Now', textAlign: TextAlign.center),
                ),
              ),
            ),
          ];
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMedium),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        border: borderColor != null 
            ? Border.all(color: borderColor, width: AppTheme.borderWidthMedium)
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'Set ${match.originalIndex + 1}',
                    style: AppTheme.labelText,
                  ),
                ),
                if (statusWidget != null) statusWidget,
              ],
            ),
            if (match.sittingOut != null && match.sittingOut!.isNotEmpty) ...[
              const SizedBox(height: AppTheme.spacingXSmall),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingSmall,
                  vertical: AppTheme.spacingXSmall,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.cardDark,
                  borderRadius: BorderRadius.circular(AppTheme.spacingXSmall),
                ),
                child: Text(
                  'Sitting out: ${match.sittingOut}',
                  style: AppTheme.smallText.copyWith(
                    color: AppTheme.textSecondary,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppTheme.spacingMedium),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(AppTheme.spacingSmall),
                    decoration: BoxDecoration(
                      color: AppTheme.team1Bg.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                      border: match.status == 'done' && match.winner == 1
                          ? Border.all(
                              color: AppTheme.successGreen,
                              width: 3,
                            )
                          : null,
                    ),
                    child: Column(
                      children: [
                        Text(
                          match.team1[0],
                          style: AppTheme.bodyText.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.team1Color,
                          ),
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AppTheme.spacingXSmall),
                        Text(
                          match.team1[1],
                          style: AppTheme.bodyText.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.team1Color,
                          ),
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingSmall),
                  child: Text(
                    'VS',
                    style: AppTheme.bodyText.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(AppTheme.spacingSmall),
                    decoration: BoxDecoration(
                      color: AppTheme.team2Bg.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                      border: match.status == 'done' && match.winner == 2
                          ? Border.all(
                              color: AppTheme.successGreen,
                              width: 3,
                            )
                          : null,
                    ),
                    child: Column(
                      children: [
                        Text(
                          match.team2[0],
                          style: AppTheme.bodyText.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.team2Color,
                          ),
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AppTheme.spacingXSmall),
                        Text(
                          match.team2[1],
                          style: AppTheme.bodyText.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.team2Color,
                          ),
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (match.servingOrder != null && match.servingOrder!.isNotEmpty) ...[
              const SizedBox(height: AppTheme.spacingSmall),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingSmall,
                  vertical: AppTheme.spacingXSmall,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primaryTeal.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppTheme.spacingXSmall),
                  border: Border.all(
                    color: AppTheme.primaryTeal.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.sports_tennis,
                      size: 16,
                      color: AppTheme.primaryTeal,
                    ),
                    const SizedBox(width: AppTheme.spacingXSmall),
                    Text(
                      'Serving order: ${match.servingOrder!.take(2).join(' → ')}',
                      style: AppTheme.smallText.copyWith(
                        color: AppTheme.primaryTeal,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            ...actionButtons,
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spacingSmall,
        vertical: AppTheme.spacingXSmall,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(AppTheme.spacingXSmall),
      ),
      child: Text(
        text,
        style: AppTheme.smallText.copyWith(
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
