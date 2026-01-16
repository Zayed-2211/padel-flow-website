import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../main.dart';
import '../models/mixer_tournament_models.dart';
import '../app_theme.dart';
import 'mixer_player_stats_screen.dart';
import '../services/firebase_service.dart';
import '../services/debounced_mixer_firebase_service.dart';
import '../services/mixer_sorting_engine.dart';
import '../services/dynamic_mixer_generator.dart';
import '../widgets/mixer/match_filter_dialog.dart';
import '../widgets/mixer/add_set_dialog.dart';
import '../widgets/mixer/match_card.dart';
import '../widgets/mixer/rankings_dialog.dart';
import '../widgets/mixer/share_dialog.dart';
import 'mixer_settings_screen.dart';

class MixerTournamentScreen extends StatefulWidget {
  const MixerTournamentScreen({super.key});

  @override
  State<MixerTournamentScreen> createState() => _MixerTournamentScreenState();
}

class _MixerTournamentScreenState extends State<MixerTournamentScreen>
    with SingleTickerProviderStateMixin {
  TournamentState? state;
  bool isLoading = true;
  bool isSyncing = false;
  String? _syncError; // Track sync errors
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _firebaseListener;
  int?
  _previousCurrentSetIndex; // Track previous current set for remote change detection

  // Debounced Firebase service for cost optimization
  late final DebouncedMixerFirebaseService _debouncedFirebaseService;

  // Filter state
  List<String> _filterTeam1 = [];
  List<String> _filterTeam2 = [];
  List<String> _filterSittingOut = [];
  bool _isFilterActive = false;

  // Scroll controller for auto-scroll to top
  final ScrollController _scrollController = ScrollController();

  // New current set visual effect
  bool _showNewCurrentSetEffect = false;

  @override
  void initState() {
    super.initState();
    _debouncedFirebaseService = DebouncedMixerFirebaseService(
      onSyncStatusChanged: (hasUnsyncedChanges) {
        if (mounted) {
          setState(() {
            isSyncing = hasUnsyncedChanges;
          });
        }
      },
      onWriteFailure: (message) {
        if (mounted) {
          setState(() {
            _syncError = message;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message),
              backgroundColor: AppTheme.errorRed,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      },
    );
    _loadState();
  }

  @override
  void dispose() {
    // Cancel Firebase listener
    _firebaseListener?.cancel();
    // Flush pending writes and dispose debounced service
    _debouncedFirebaseService.disposeAndFlush();
    _scrollController.dispose();
    super.dispose();
  }

  // Trigger visual effect for new current set
  void _triggerNewCurrentSetEffect() {
    setState(() {
      _showNewCurrentSetEffect = true;
    });

    // Hide effect after 2 seconds
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _showNewCurrentSetEffect = false;
        });
      }
    });
  }

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    final stateStr = prefs.getString('padelTournamentState');
    if (stateStr != null) {
      setState(() {
        state = TournamentState.fromJson(jsonDecode(stateStr));
        isLoading = false;

        // Re-sort schedule on load
        _resortSchedule();

        // Calculate serving order for current match if it doesn't have one
        if (state != null &&
            state!.currentSetIndex >= 0 &&
            state!.currentSetIndex < state!.schedule.length) {
          final currentMatch = state!.schedule[state!.currentSetIndex];
          if (currentMatch.status == 'current' &&
              (currentMatch.servingOrder == null ||
                  currentMatch.servingOrder!.isEmpty)) {
            currentMatch.servingOrder = _calculateServingOrder(currentMatch);
          }
        }
      });

      // Set up Firebase listener for online tournaments
      _setupFirebaseListener();
    } else {
      setState(() {
        isLoading = false;
      });
    }
  }

  // Set up real-time Firebase listener
  void _setupFirebaseListener() {
    if (state == null || state!.gameCode == null) return;
    if (!FirebaseService().isInitialized) return;

    // Store initial current set index
    _previousCurrentSetIndex = state!.currentSetIndex;

    // Cancel existing listener if any
    _firebaseListener?.cancel();

    // Listen to tournament changes
    _firebaseListener = _debouncedFirebaseService
        .listenToTournament(state!.gameCode!)
        .listen(
          (snapshot) {
            if (!snapshot.exists || !mounted) return;

            final data = snapshot.data();
            if (data == null) return;

            final tournamentData =
                data['tournamentData'] as Map<String, dynamic>?;
            if (tournamentData == null) return;

            // Parse new state from Firebase
            final newState = TournamentState.fromJson(tournamentData);
            newState.gameCode = state!.gameCode; // Preserve game code

            // Check if current set changed (remote user changed it)
            final currentSetChanged =
                _previousCurrentSetIndex != null &&
                _previousCurrentSetIndex != newState.currentSetIndex;

            // Update state if different
            setState(() {
              state = newState;
              // DON'T re-sort on Firebase reads - sorting should only happen when
              // an editor makes changes locally. This prevents double-trigger:
              // 1. Editor sorts and writes to Firebase
              // 2. Other devices read and would re-sort (wrong!)
              // The editor's sorted state is already in Firebase, so just use it.

              // Update previous index
              _previousCurrentSetIndex = newState.currentSetIndex;
            });

            // If current set changed remotely, trigger visual feedback
            if (currentSetChanged) {
              _handleRemoteCurrentSetChange();
            }

            // Save to local storage
            _saveStateLocally();
          },
          onError: (error) {
            print('⚠️ Firebase listener error: $error');
          },
        );
  }

  // Handle when another user changes the current set
  void _handleRemoteCurrentSetChange() {
    // Scroll to top
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOut,
      );
    }

    // Trigger glow effect
    _triggerNewCurrentSetEffect();
  }

  // Save state locally without syncing to Firebase
  Future<void> _saveStateLocally() async {
    if (state != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'padelTournamentState',
        jsonEncode(state!.toJson()),
      );
    }
  }

  Future<void> _saveState({bool immediate = false}) async {
    if (state != null) {
      final prefs = await SharedPreferences.getInstance();

      // Save active tournament state locally
      await prefs.setString(
        'padelTournamentState',
        jsonEncode(state!.toJson()),
      );

      // Sync to Firebase if this is an online tournament
      if (state!.gameCode != null && FirebaseService().isInitialized) {
        try {
          if (immediate) {
            // Immediate write for critical updates (match results, tournament completion)
            await _debouncedFirebaseService.immediateUpdate(
              gameCode: state!.gameCode!,
              tournamentData: state!,
            );
            print('✅ Immediate sync to Firebase: ${state!.gameCode}');
          } else {
            // Debounced write for non-critical updates (status changes, settings)
            _debouncedFirebaseService.debouncedUpdate(
              gameCode: state!.gameCode!,
              tournamentData: state!,
            );
            print('🔄 Debounced sync scheduled: ${state!.gameCode}');
          }
        } catch (e) {
          print('⚠️ Firebase sync failed: $e');
          if (mounted) {
            setState(() {
              _syncError = e.toString();
            });
          }
          // Continue anyway - local save is more important
        }
      }
    }
  }

  // Manual sync method for cloud icon - syncs both ways
  Future<void> _manualSync() async {
    if (state == null || state!.gameCode == null) return;

    if (!FirebaseService().isInitialized) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Firebase not initialized'),
          backgroundColor: AppTheme.errorRed,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    setState(() {
      isSyncing = true;
      _syncError = null;
    });

    try {
      // Push local changes to Firebase (single write operation)
      await _debouncedFirebaseService.immediateUpdate(
        gameCode: state!.gameCode!,
        tournamentData: state!,
      );

      // Save to local storage
      await _saveStateLocally();

      // Note: We don't pull from Firebase here because:
      // 1. We just pushed our state, so Firebase has our latest data
      // 2. The Firebase listener will automatically sync any remote changes
      // 3. This avoids an unnecessary read operation (saves costs)

      if (mounted) {
        setState(() {
          isSyncing = false;
          _syncError = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Synced successfully'),
            backgroundColor: AppTheme.successGreen,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isSyncing = false;
          _syncError = e.toString();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Sync failed: $e'),
            backgroundColor: AppTheme.errorRed,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  void _updatePlayerWins() {
    if (state == null) return;

    // Reset wins and losses
    for (var player in state!.players) {
      player.wins = 0;
      player.losses = 0;
    }

    // Calculate wins and losses from completed matches
    for (var match in state!.schedule) {
      if (match.status == 'done' && match.winner != null) {
        final winningTeam = match.winner == 1 ? match.team1 : match.team2;
        final losingTeam = match.winner == 1 ? match.team2 : match.team1;

        for (var playerName in winningTeam) {
          final player = state!.players.firstWhere((p) => p.name == playerName);
          player.wins++;
        }

        for (var playerName in losingTeam) {
          final player = state!.players.firstWhere((p) => p.name == playerName);
          player.losses++;
        }
      }
    }
  }

  // Ensure there's always a current set (unless all are finished)
  void _ensureCurrentSet() {
    if (state == null) return;

    // Check if there's already a current set
    final hasCurrentSet = state!.schedule.any(
      (match) => match.status == 'current',
    );

    if (!hasCurrentSet) {
      // Find first upcoming set and make it current
      final firstUpcoming = state!.schedule.firstWhere(
        (match) => match.status == 'upcoming',
        orElse: () => state!.schedule.first, // Fallback
      );

      if (firstUpcoming.status == 'upcoming') {
        firstUpcoming.status = 'current';
        // Trigger visual effect
        _triggerNewCurrentSetEffect();
      }
    }
  }

  // Re-sort the schedule using the new sorting algorithm
  void _resortSchedule() {
    if (state == null) return;

    // Don't sort if auto-sort is disabled
    if (!state!.autoSort) return;

    // Don't sort if filter is active - filter has its own display order
    if (_isFilterActive) return;

    // Get current set (if any)
    PadelMatch? forcedCurrent;
    for (final match in state!.schedule) {
      if (match.status == 'current') {
        forcedCurrent = match;
        break;
      }
    }

    // Get all players
    final allPlayers = state!.players.map((p) => p.name).toList();

    // Initialize sit-out queue if empty (for 5-player tournaments)
    if (state!.sitOutQueue.isEmpty && allPlayers.length == 5) {
      state!.sitOutQueue = List<String>.from(allPlayers);
    }

    // Run new sorting algorithm with persisted sit-out queue
    try {
      final sortingResult = MixerSortingEngine.sortSchedule(
        allSets: state!.schedule,
        allPlayers: allPlayers,
        forcedCurrentSet: forcedCurrent,
        persistedSitOutQueue:
            state!.sitOutQueue.isNotEmpty ? state!.sitOutQueue : null,
      );

      // Update schedule with sorted version
      state!.schedule = sortingResult.sortedSchedule;

      // CRITICAL FIX: Sync the updated sit-out queue from sorting engine
      state!.sitOutQueue = sortingResult.updatedSitOutQueue;

      // Ensure current set is still properly set
      _ensureCurrentSet();
    } catch (e) {
      print('⚠️ Error sorting schedule: $e');
      // Continue without sorting rather than crashing
    }
  }

  /// Move a set to next up in the queue by setting its priority
  void _moveSetToNextUp(int index) {
    if (state == null) return;

    final match = state!.schedule[index];

    // Only allow for upcoming sets
    if (match.status != 'upcoming') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Can only prioritize upcoming sets'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return;
    }

    setState(() {
      // CRITICAL FIX: Reset all other priorities to default (0)
      // This ensures only ONE set is "next up"
      for (var m in state!.schedule) {
        if (m.status == 'upcoming') {
          m.queuePriority = 0;
        }
      }

      // Set THIS match's priority to 1000 (high priority)
      match.queuePriority = 1000;

      // Re-sort schedule
      _resortSchedule();

      // Save state
      _saveState();

      // Show confirmation
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Set moved to next up! ⭐'),
          backgroundColor: AppTheme.successGreen,
          duration: const Duration(seconds: 2),
        ),
      );
    });
  }

  /// Hold a player - pause them temporarily
  void _holdPlayer(String playerName) {
    if (state == null) return;

    final player = state!.players.firstWhere((p) => p.name == playerName);

    // Check if player is in current set
    final currentSet = state!.schedule.firstWhere(
      (s) => s.status == 'current',
      orElse: () => state!.schedule.first,
    );

    final playersInCurrentSet = [...currentSet.team1, ...currentSet.team2];
    if (playersInCurrentSet.contains(playerName)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Cannot hold player during their active set'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return;
    }

    setState(() {
      // Mark player as on hold
      player.isOnHold = true;

      // Find all future sets where this player is scheduled
      for (var match in state!.schedule) {
        if (match.status == 'upcoming') {
          final playersInSet = [...match.team1, ...match.team2];
          if (playersInSet.contains(playerName)) {
            match.isOnHoldForPlayer = true;
            match.onHoldPlayerName = playerName;
          }
        }
      }

      _saveState();

      print('⏸️ Player $playerName put on hold');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$playerName is now on hold ⏸️'),
          backgroundColor: AppTheme.primaryTeal,
          duration: const Duration(seconds: 2),
        ),
      );
    });
  }

  /// Unhold a player - bring them back with smart balancing
  void _unholdPlayer(String playerName) {
    if (state == null) return;

    final player = state!.players.firstWhere((p) => p.name == playerName);

    setState(() {
      // Calculate minimum counts among ACTIVE players only
      final activePlayers =
          state!.players
              .where((p) => !p.isOnHold && p.name != playerName)
              .toList();

      if (activePlayers.isEmpty) {
        // Player is alone, reset hidden counts
        player.hiddenGamesPlayed = 0;
        player.hiddenTimesServed = 0;
      } else {
        // Get serving counts for active players
        final servingCounts = _calculateServingCounts();

        // Find minimum games played
        int minGames = activePlayers
            .map(
              (p) =>
                  state!.schedule
                      .where((s) => s.status == 'done' || s.status == 'current')
                      .where((s) => [...s.team1, ...s.team2].contains(p.name))
                      .length,
            )
            .reduce((a, b) => a < b ? a : b);

        // Find minimum serves
        int minServes = activePlayers
            .map((p) => servingCounts[p.name] ?? 0)
            .reduce((a, b) => a < b ? a : b);

        // Set hidden counts to minimum (THIS IS THE KEY!)
        player.hiddenGamesPlayed = minGames;
        player.hiddenTimesServed = minServes;

        print(
          '✅ Player $playerName unhold. Hidden counts: $minGames games, $minServes serves',
        );
      }

      // Unhold player
      player.isOnHold = false;

      // Clear on-hold flags from sets
      for (var match in state!.schedule) {
        if (match.onHoldPlayerName == playerName) {
          match.isOnHoldForPlayer = false;
          match.onHoldPlayerName = null;
        }
      }

      _saveState();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$playerName is back! Counts balanced ✅'),
          backgroundColor: AppTheme.successGreen,
          duration: const Duration(seconds: 2),
        ),
      );
    });
  }

  // Scroll to top and show message
  void _scrollToTopWithMessage(String message) {
    // Scroll to top
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }

    // Show message at top
    if (mounted) {
      final screenHeight = MediaQuery.of(context).size.height;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.only(
            top: 80, // Below AppBar
            left: 16,
            right: 16,
            bottom: screenHeight - 160, // Near top
          ),
          backgroundColor: AppTheme.primaryTeal,
        ),
      );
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
      if (match.status == 'done' &&
          match.servingOrder != null &&
          match.servingOrder!.isNotEmpty) {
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
      if (match.status == 'done' &&
          match.servingOrder != null &&
          match.servingOrder!.isNotEmpty) {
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

    // Sort by serving count (asc), then by custom name rules
    playerServingData.sort((a, b) {
      final countCompare = (a['servingCount'] as int).compareTo(
        b['servingCount'] as int,
      );
      if (countCompare != 0) return countCompare;

      // Tiebreaker: Custom Name Rules
      // 1. "hazem" always first
      // 2. Descending alphabetical (Z->A)
      final nameA = (a['name'] as String).toLowerCase();
      final nameB = (b['name'] as String).toLowerCase();
      
      if (nameA == 'hazem') return -1; // A comes first
      if (nameB == 'hazem') return 1;  // B comes first
      
      // Descending sort: B compareTo A
      return nameB.compareTo(nameA);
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
    final team1Players =
        playerServingData
            .where((d) => d['team'] == 1)
            .map((d) => d['name'] as String)
            .toList();
    final team2Players =
        playerServingData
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
    final currentIndex = state!.schedule.indexWhere(
      (s) => s.status == 'current',
    );
    if (currentIndex != -1) {
      state!.schedule[currentIndex].status = 'upcoming';
    }

    // Find next upcoming
    final nextIndex = state!.schedule.indexWhere((s) => s.status == 'upcoming');
    state!.currentSetIndex = nextIndex;
    if (nextIndex != -1) {
      state!.schedule[nextIndex].status = 'current';
      state!.schedule[nextIndex].queuePriority =
          0; // Reset priority when becoming current
      // Calculate serving order for the new current match
      state!.schedule[nextIndex].servingOrder = _calculateServingOrder(
        state!.schedule[nextIndex],
      );
      // Trigger visual effect for new current set
      _triggerNewCurrentSetEffect();
    }
  }

  Future<void> _handleMatchAction(int index, String action, {int? team}) async {
    if (state == null) return;

    // If tournament was finished, mark it as active again when any change is made
    if (state!.isFinished) {
      state!.isFinished = false;
    }

    final match = state!.schedule[index];

    if (action == 'skip') {
      setState(() {
        match.status = 'skipped';
        match.finishedAt =
            null; // Clear finish time so it resets if played later
        // ... (existing logic)
      });
    } else if (action == 'reset') {
      setState(() {
        match.status = 'upcoming'; // Or whatever reset does
        match.finishedAt = null;
        match.winner = null;
        match.gamesCount = 0;
      });
    } else if (action == 'win') {
      // Show dialog to select games count (2-13)
      // Get available game counts based on format
      final availableGameCounts = getAvailableGameCounts(state!.gameFormat);
      int selectedGames =
          availableGameCounts.contains(2) ? 2 : availableGameCounts.first;
      final gamesCount = await showDialog<int>(
        context: context,
        builder:
            (context) => StatefulBuilder(
              builder:
                  (context, setDialogState) => AlertDialog(
                    backgroundColor: AppTheme.getSurface(context),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppTheme.borderRadiusMedium,
                      ),
                    ),
                    title: const Text(
                      'Games Played',
                      style: AppTheme.titleText,
                    ),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'How many games were played in this set?',
                          style: TextStyle(
                            color: AppTheme.getTextPrimary(context),
                          ),
                        ),
                        const SizedBox(height: AppTheme.spacingMedium),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTheme.spacingSmall,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.getCard(context),
                            borderRadius: BorderRadius.circular(
                              AppTheme.borderRadiusSmall,
                            ),
                            border: Border.all(
                              color: AppTheme.primaryTeal.withOpacity(0.3),
                              width: 1,
                            ),
                          ),
                          child: DropdownButton<int>(
                            value: selectedGames,
                            isExpanded: true,
                            underline: const SizedBox(),
                            dropdownColor: AppTheme.getCard(context),
                            style: TextStyle(
                              color: AppTheme.getTextPrimary(context),
                            ),
                            items:
                                availableGameCounts
                                    .map(
                                      (games) => DropdownMenuItem(
                                        value: games,
                                        child: Text('$games Games'),
                                      ),
                                    )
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

      final wasCurrentSet = match.status == 'current';

      setState(() {
        match.gamesCount = gamesCount;
        match.status = 'done';
        match.winner = team;

        // Set finish time if not already set (preserves original finish time on edits)
        match.finishedAt ??= DateTime.now();

        // Ensure serving order is calculated if not already
        if (match.servingOrder == null || match.servingOrder!.isEmpty) {
          match.servingOrder = _calculateServingOrder(match);
        }

        // Recalculate serving history order from all matches
        _recalculateServingHistoryOrder();

        // REMOVED: Duplicate queue update logic - queue is now managed by sorting engine

        // Note: Serving counts are now calculated dynamically, no need to update

        // Move done match forward
        final firstNonDoneIndex = state!.schedule.indexWhere(
          (s) => s.status != 'done',
        );
        if (firstNonDoneIndex != -1 && index > firstNonDoneIndex) {
          state!.schedule.removeAt(index);
          state!.schedule.insert(firstNonDoneIndex, match);
        }

        _updatePlayerWins();
        _updateCurrentSet();

        // Re-sort schedule after completing a set
        _resortSchedule();

        // If this was the current set, scroll to top
        if (wasCurrentSet) {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              0,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        }
      });
    } else {
      setState(() {
        switch (action) {
          case 'skip':
            final wasCurrentSet = match.status == 'current';
            match.status = 'skipped';

            if (wasCurrentSet) {
              _updateCurrentSet();

              // Re-sort schedule after skipping
              _resortSchedule();

              // Find the new current set
              final newCurrent = state!.schedule.firstWhere(
                (m) => m.status == 'current',
                orElse: () => match,
              );

              if (newCurrent != match) {
                _scrollToTopWithMessage(
                  'Set skipped. Now playing: ${newCurrent.team1.join(" & ")} vs ${newCurrent.team2.join(" & ")}',
                );
              }
            }
            break;

          case 'play':
            // Set old current to upcoming
            for (var m in state!.schedule) {
              if (m.status == 'current') {
                m.status = 'upcoming';
              }
            }
            match.status = 'current';
            match.queuePriority = 0; // Reset priority when becoming current
            state!.currentSetIndex = index;

            // Calculate serving order for this match
            match.servingOrder = _calculateServingOrder(match);

            // Trigger visual effect for new current set
            _triggerNewCurrentSetEffect();

            // Re-sort schedule after changing current set
            _resortSchedule();

            // Scroll to top and show message
            _scrollToTopWithMessage(
              'Now playing: ${match.team1.join(" & ")} vs ${match.team2.join(" & ")}',
            );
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
            // Toggle winner (handle null case for skipped matches)
            match.winner = (match.winner ?? 0) == 1 ? 2 : 1;
            // If was skipped, change to done since we now have a winner
            if (match.status == 'skipped') {
              match.status = 'done';
            }
            match.isEditing = false;
            _updatePlayerWins();
            break;

          case 'change-games':
            // Toggle between 2 and 3 games (kept for backward compatibility)
            match.gamesCount = match.gamesCount == 2 ? 3 : 2;
            break;

          case 'prioritize':
            _moveSetToNextUp(index);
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
    // Use immediate sync for match results (critical data)
    await _saveState(immediate: true);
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
      builder:
          (context) => MixerRankingsDialog(
            sortedPlayers: sortedPlayers,
            servingCounts: servingCounts,
            allMatches: state!.schedule,
            allPlayers: state!.players,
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
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.getSurface(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
            ),
            title: Text(
              'Extend Tournament?',
              style: AppTheme.titleText.copyWith(color: AppTheme.primaryTeal),
            ),
            content: Text(
              'This will add $originalSetCount more sets to the tournament with the same optimized order. Are you sure?',
              style: TextStyle(color: AppTheme.getTextPrimary(context)),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                style: AppTheme.secondaryButtonThemed(context),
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
        final currentMaxIndex = state!.schedule
            .map((m) => m.originalIndex)
            .reduce((a, b) => a > b ? a : b);

        // Check if there's a current set before extending
        final hasCurrentSet = state!.schedule.any((m) => m.status == 'current');

        final newMatches = <PadelMatch>[];

        // Always use dynamic generation for extension
        int blockSize = 15; // Default for 5 & 6 players
        if (state!.players.length == 7) blockSize = 14;
        if (state!.players.length == 4) blockSize = 3; // 3 unique matches

        final nextBlock = DynamicMixerGenerator.generateNextBlock(
          state!.schedule,
          state!.players.map((p) => p.name).toList(),
          blockSize,
        );
        newMatches.addAll(nextBlock);

        state!.schedule.addAll(newMatches);

        // Re-sort schedule after extending
        _resortSchedule();

        // If we set first new match as current, scroll to top and show message
        if (!hasCurrentSet && newMatches.isNotEmpty) {
          final groupMsg =
              (state!.players.length == 6 || state!.players.length == 7)
                  ? ' (Group ${state!.currentRotationGroup + 1})'
                  : '';
          _scrollToTopWithMessage(
            'Tournament extended$groupMsg! Now playing: ${newMatches[0].team1.join(" & ")} vs ${newMatches[0].team2.join(" & ")}',
          );
        }
      });

      // Save state (includes history backup)
      // Use immediate sync for undo operations (critical data)
      await _saveState(immediate: true);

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
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.getSurface(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
            ),
            title: Text(
              'End Tournament?',
              style: AppTheme.titleText.copyWith(color: AppTheme.errorRed),
            ),
            content: Text(
              'This will finish the tournament and save it to your history. Are you sure?',
              style: TextStyle(color: AppTheme.getTextPrimary(context)),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                style: AppTheme.secondaryButtonThemed(context),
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

  void _showGameCodeDialog(BuildContext context) async {
    if (state?.gameCode == null) return;

    // Fetch tournament access settings from Firebase
    Map<String, dynamic>? accessSettings;
    try {
      final doc =
          await FirebaseFirestore.instance
              .collection('tournaments')
              .doc(state!.gameCode!)
              .get();
      if (doc.exists) {
        accessSettings = doc.data();
      }
    } catch (e) {
      print('Error fetching access settings: $e');
    }

    if (!mounted) return;

    showDialog(
      context: context,
      builder:
          (context) => MixerShareDialog(
            gameCode: state!.gameCode!,
            accessSettings: accessSettings,
          ),
    );
  }

  // Add Set methods
  void _showAddSetDialog() async {
    // Clear filter before adding new set
    if (_isFilterActive) {
      setState(() {
        _filterTeam1 = [];
        _filterTeam2 = [];
        _filterSittingOut = [];
        _isFilterActive = false;
      });
    }

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder:
          (context) => AddSetDialog(
            allPlayers: state!.players.map((p) => p.name).toList(),
            totalPlayers: state!.players.length,
          ),
    );

    if (result != null) {
      setState(() {
        final newMatch = PadelMatch(
          team1: List<String>.from(result['team1']),
          team2: List<String>.from(result['team2']),
          sittingOut: result['sittingOut'],
          status: result['makeCurrent'] ? 'current' : 'upcoming',
          originalIndex: state!.schedule.length,
        );

        // 🔥 FIX: Calculate serving order for the new set immediately
        newMatch.servingOrder = _calculateServingOrder(newMatch);
        print(
          '✅ Calculated serving order for new set: ${newMatch.servingOrder}',
        );

        // If making current, set all other matches to upcoming
        if (result['makeCurrent']) {
          for (var match in state!.schedule) {
            if (match.status == 'current') {
              match.status = 'upcoming';
            }
          }
        }

        state!.schedule.add(newMatch);

        // Re-sort schedule after adding new set
        _resortSchedule();

        if (result['makeCurrent']) {
          // Scroll to top and show message
          _scrollToTopWithMessage('New set added and set as current!');
        }

        _saveState();
      });
    }
  }

  // Filter methods
  void _showFilterDialog() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder:
          (context) => MatchFilterDialog(
            allPlayers: state!.players.map((p) => p.name).toList(),
            totalPlayers: state!.players.length,
            initialTeam1: _filterTeam1,
            initialTeam2: _filterTeam2,
            initialSittingOut: _filterSittingOut,
          ),
    );

    if (result != null) {
      setState(() {
        _filterTeam1 = List<String>.from(result['team1'] ?? []);
        _filterTeam2 = List<String>.from(result['team2'] ?? []);
        _filterSittingOut = List<String>.from(result['sittingOut'] ?? []);
        _isFilterActive =
            _filterTeam1.isNotEmpty ||
            _filterTeam2.isNotEmpty ||
            _filterSittingOut.isNotEmpty;

        // If user chose to skip non-matching sets
        final skipOthers = result['skipOthers'] as bool? ?? false;
        if (skipOthers && _isFilterActive) {
          int skippedCount = 0;
          for (int i = 0; i < state!.schedule.length; i++) {
            final match = state!.schedule[i];
            // Only skip upcoming sets that don't match the filter
            if (match.status == 'upcoming' && !_matchesFilter(match)) {
              match.status = 'skipped';
              skippedCount++;
            }
          }

          // Show feedback
          if (skippedCount > 0) {
            _updatePlayerWins();
            _updateCurrentSet();
            _resortSchedule();
            _saveState();

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '$skippedCount sets skipped. Continue with filtered players only.',
                ),
                backgroundColor: AppTheme.warningAmber,
                duration: const Duration(seconds: 3),
              ),
            );
          }
        }
      });
    }
  }

  void _clearFilter() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Clear Filter'),
            content: const Text(
              'Are you sure you want to clear the current filter?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: AppTheme.primaryButton(),
                child: const Text('Clear'),
              ),
            ],
          ),
    );

    if (confirm == true) {
      setState(() {
        _filterTeam1 = [];
        _filterTeam2 = [];
        _filterSittingOut = [];
        _isFilterActive = false;

        // Re-sort schedule after clearing filter
        _resortSchedule();
      });
    }
  }

  bool _matchesFilter(PadelMatch match) {
    if (!_isFilterActive) return true;

    // Helper to check if a list contains all items from another list (order-independent)
    bool containsAll(List<String> list, List<String> items) {
      return items.every((item) => list.contains(item));
    }

    // Check sitting out filter
    if (_filterSittingOut.isNotEmpty) {
      final matchSittingOut =
          match.sittingOut?.split(',').map((s) => s.trim()).toList() ?? [];
      if (!containsAll(matchSittingOut, _filterSittingOut)) {
        return false;
      }
    }

    // If only sitting out filter is active, we're done
    if (_filterTeam1.isEmpty && _filterTeam2.isEmpty) {
      return true;
    }

    // Check team filters (order-independent, team1/team2 interchangeable)
    final hasTeam1Filter = _filterTeam1.isNotEmpty;
    final hasTeam2Filter = _filterTeam2.isNotEmpty;

    if (hasTeam1Filter && hasTeam2Filter) {
      // Both teams specified - check both combinations
      final match1 =
          containsAll(match.team1, _filterTeam1) &&
          containsAll(match.team2, _filterTeam2);
      final match2 =
          containsAll(match.team1, _filterTeam2) &&
          containsAll(match.team2, _filterTeam1);
      return match1 || match2;
    } else if (hasTeam1Filter) {
      // Only team1 filter - check if either team contains these players
      return containsAll(match.team1, _filterTeam1) ||
          containsAll(match.team2, _filterTeam1);
    } else if (hasTeam2Filter) {
      // Only team2 filter - check if either team contains these players
      return containsAll(match.team1, _filterTeam2) ||
          containsAll(match.team2, _filterTeam2);
    }

    return true;
  }

  /// Check if user has editing permissions (Admin or Editor)
  bool get _canEdit {
    // If no role set (offline tournament or owner), allow editing
    // Also treat empty string as null
    if (state?.userRole == null || state!.userRole!.isEmpty) return true;
    // Only allow editing for Admin and Editor roles
    return state!.userRole == 'Admin' || state!.userRole == 'Editor';
  }

  @override
  Widget build(BuildContext context) {
    // Only block if we have NO data. If we have data, we just show it (maybe with a progress bar in app bar)
    if (isLoading && state == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (state == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Tournament')),
        body: const Center(child: Text('No tournament found')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        elevation: 2,
        shadowColor: Colors.black.withOpacity(0.1),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSyncing) ...[
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    AppTheme.primaryTeal,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            if (_isFilterActive)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primaryTeal,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppTheme.primaryTeal.withOpacity(0.5),
                    width: 1,
                  ),
                ),
                child: Text(
                  'FILTERED',
                  style: AppTheme.smallText.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    fontSize: 11,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined, size: 24),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder:
                      (context) => MixerSettingsScreen(
                        state: state!,
                        onAutoSortChanged: (value) async {
                          setState(() {
                            state!.autoSort = value;
                          });
                          await _saveState();
                        },
                        onGameFormatChanged: (format) async {
                          setState(() {
                            state!.gameFormat = format;
                          });
                          await _saveState();
                        },
                      ),
                ),
              );
            },
            tooltip: 'Tournament Settings',
          ),
          if (state!.gameCode != null) ...[
            // Interactive cloud sync icon
            IconButton(
              icon: Icon(
                isSyncing
                    ? Icons.cloud_sync
                    : _syncError != null
                    ? Icons.cloud_off_outlined
                    : Icons.cloud_done_outlined,
                size: 24,
                color:
                    isSyncing
                        ? AppTheme.primaryTeal
                        : _syncError != null
                        ? AppTheme.errorRed
                        : AppTheme.successGreen,
              ),
              onPressed: isSyncing ? null : _manualSync,
              tooltip:
                  isSyncing
                      ? 'Syncing...'
                      : _syncError != null
                      ? 'Sync failed - tap to retry'
                      : 'Tap to sync/reload',
            ),
            IconButton(
              icon: const Icon(Icons.share_outlined, size: 24),
              onPressed: () => _showGameCodeDialog(context),
              tooltip: 'Share game code',
            ),
          ],
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // Info Bar - Enhanced with gradient background
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                margin: const EdgeInsets.all(AppTheme.spacingMedium),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.primaryTeal.withOpacity(0.15),
                      AppTheme.primaryTeal.withOpacity(0.05),
                    ],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.primaryTeal.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Builder(
                  builder: (context) {
                    // Calculate remaining sets
                    final remainingSets =
                        state!.schedule
                            .where(
                              (m) =>
                                  m.status == 'upcoming' ||
                                  m.status == 'current',
                            )
                            .length;

                    // Calculate filtered count if filter is active
                    final filteredCount =
                        _isFilterActive
                            ? state!.schedule
                                .where((m) => _matchesFilter(m))
                                .length
                            : state!.schedule.length;

                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.sports_tennis,
                          color: AppTheme.primaryTeal,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _isFilterActive
                              ? '$filteredCount Sets (filtered)'
                              : '${state!.schedule.length} Total • $remainingSets Remaining',
                          style: const TextStyle(
                            color: AppTheme.primaryTeal,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            shadows: [
                              Shadow(
                                color: Colors.black26,
                                blurRadius: 2,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              Expanded(
                child: Builder(
                  builder: (context) {
                    // Apply filter first
                    final filteredMatches =
                        state!.schedule
                            .asMap()
                            .entries
                            .where((entry) => _matchesFilter(entry.value))
                            .toList();

                    // Sort matches: current (top), upcoming, skipped, finished (bottom)
                    // Within each group, maintain sorted algorithm order (schedule index)
                    final sortedMatches = List<MapEntry<int, PadelMatch>>.from(
                      filteredMatches,
                    );

                    sortedMatches.sort((a, b) {
                      final aMatch = a.value;
                      final bMatch = b.value;

                      // Priority: current (4) > upcoming (3) > skipped (2) > done (1)
                      int getPriority(String status) {
                        if (status == 'current') return 4;
                        if (status == 'upcoming') return 3;
                        if (status == 'skipped') return 2;
                        if (status == 'done') return 1;
                        return 0;
                      }

                      final aPriority = getPriority(aMatch.status);
                      final bPriority = getPriority(bMatch.status);

                      if (aPriority != bPriority) {
                        return bPriority.compareTo(
                          aPriority,
                        ); // Higher priority first
                      }

                      // Within same priority, maintain schedule order (from sorting algorithm)
                      return a.key.compareTo(
                        b.key,
                      ); // Use schedule index, not originalIndex
                    });

                    // Show message if no matches after filtering
                    if (sortedMatches.isEmpty && _isFilterActive) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.filter_alt_off,
                              size: 64, // Large icon for empty state
                              color: AppTheme.getTextSecondary(context),
                            ),
                            const SizedBox(height: AppTheme.spacingMedium),
                            Text(
                              'No sets match the current filter',
                              style: AppTheme.bodyText.copyWith(
                                color: AppTheme.getTextSecondary(context),
                              ),
                            ),
                            const SizedBox(height: AppTheme.spacingSmall),
                            ElevatedButton(
                              onPressed: _clearFilter,
                              style: AppTheme.primaryButton(),
                              child: const Text('Clear Filter'),
                            ),
                          ],
                        ),
                      );
                    }

                    return LayoutBuilder(
                      builder: (context, constraints) {
                        return ListView.builder(
                          controller: _scrollController,
                          padding: EdgeInsets.all(
                            constraints.maxWidth < 400
                                ? AppTheme.spacingSmall
                                : AppTheme.spacingMedium,
                          ),
                          itemCount: sortedMatches.length,
                          itemBuilder: (context, displayIndex) {
                            final originalIndex =
                                sortedMatches[displayIndex].key;
                            final match = state!.schedule[originalIndex];

                            // Calculate isNextUp: first upcoming match in display order
                            bool isNextUp = false;
                            if (match.status == 'upcoming') {
                              // Check if any match before this one in display order is 'upcoming'
                              isNextUp =
                                  !sortedMatches
                                      .sublist(0, displayIndex)
                                      .any(
                                        (entry) =>
                                            state!.schedule[entry.key].status ==
                                            'upcoming',
                                      );
                            }

                            // Check if manually prioritized (has priority and is upcoming)
                            final isPrioritized =
                                match.queuePriority > 0 &&
                                match.status == 'upcoming';

                            return MixerMatchCard(
                              match: match,
                              index: originalIndex,
                              onAction: _handleMatchAction,
                              isNextUp: isNextUp,
                              isPrioritized: isPrioritized,
                              onGameCountChanged: (games) {
                                setState(() {
                                  state!.schedule[originalIndex].gamesCount =
                                      games;
                                });
                              },
                              availableGameCounts: getAvailableGameCounts(
                                state!.gameFormat,
                              ),
                              canEdit: _canEdit,
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingSmall,
                  vertical: AppTheme.spacingSmall,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return Row(
                      children: [
                        // Rankings - Outlined secondary action
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(
                              Icons.emoji_events_outlined,
                              size: 18,
                            ),
                            label: const Text(
                              'RANKINGS',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                            onPressed: _showRankings,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.primaryTeal,
                              side: const BorderSide(
                                color: AppTheme.primaryTeal,
                                width: 2,
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                        // Only show Extend/End buttons for Admin/Editor
                        if (_canEdit) ...[
                          const SizedBox(width: AppTheme.spacingSmall),
                          // Extend - Gradient primary action with outline
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: AppTheme.winGradient(
                                  AppTheme.primaryTeal,
                                ),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: AppTheme.primaryTeal.withOpacity(0.5),
                                  width: 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.primaryTeal.withOpacity(
                                      0.25,
                                    ),
                                    blurRadius: 6,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: ElevatedButton.icon(
                                icon: const Icon(
                                  Icons.add_circle_outline,
                                  size: 18,
                                ),
                                label: const Text(
                                  'EXTEND',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black26,
                                        blurRadius: 2,
                                        offset: Offset(0, 1),
                                      ),
                                    ],
                                  ),
                                ),
                                onPressed: _confirmExtendTournament,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppTheme.spacingSmall),
                          // End - Outlined destructive action
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(
                                Icons.stop_circle_outlined,
                                size: 18,
                              ),
                              label: const Text(
                                'END',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              onPressed: _confirmEndTournament,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.errorRed,
                                side: const BorderSide(
                                  color: AppTheme.errorRed,
                                  width: 2,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
          // Floating Action Buttons positioned above bottom bar on the right
          // Only show for Admin/Editor roles AND when no match is being edited
          if (_canEdit && !(state?.schedule.any((m) => m.isEditing) ?? false))
            Positioned(
              right: 16,
              bottom: 96, // Above the bottom button bar with more spacing
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Add Set button - with outline
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withOpacity(0.3),
                        width: 2,
                      ),
                    ),
                    child: FloatingActionButton(
                      heroTag: 'addSet',
                      onPressed: _showAddSetDialog,
                      backgroundColor: AppTheme.primaryTeal,
                      foregroundColor: Colors.white,
                      elevation: 6,
                      tooltip: 'Add new set',
                      child: const Icon(
                        Icons.add_rounded,
                        size: 28,
                        shadows: [
                          Shadow(
                            color: Colors.black54,
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacingMedium),
                  // Filter button - with outline
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color:
                            _isFilterActive
                                ? AppTheme.primaryTeal.withOpacity(0.5)
                                : Colors.white.withOpacity(0.3),
                        width: 2,
                      ),
                    ),
                    child: FloatingActionButton(
                      heroTag: 'filter',
                      onPressed:
                          _isFilterActive ? _clearFilter : _showFilterDialog,
                      backgroundColor:
                          _isFilterActive ? Colors.white : AppTheme.primaryTeal,
                      foregroundColor:
                          _isFilterActive ? AppTheme.primaryTeal : Colors.white,
                      elevation: 6,
                      tooltip: _isFilterActive ? 'Clear filter' : 'Filter sets',
                      child: Icon(
                        _isFilterActive
                            ? Icons.filter_alt_off_rounded
                            : Icons.filter_alt_rounded,
                        shadows: const [
                          Shadow(
                            color: Colors.black54,
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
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
}
