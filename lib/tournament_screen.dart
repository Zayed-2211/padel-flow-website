import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'main.dart';
import 'app_theme.dart';
import 'player_stats_screen.dart';
import 'services/firebase_service.dart';
import 'services/tournament_firebase_service.dart';
import 'services/tournament_sorting_engine.dart';
import 'widgets/match_filter_dialog.dart';
import 'widgets/add_set_dialog.dart';
import 'tournament_settings_screen.dart';

class TournamentScreen extends StatefulWidget {
  const TournamentScreen({super.key});

  @override
  State<TournamentScreen> createState() => _TournamentScreenState();
}

class _TournamentScreenState extends State<TournamentScreen>
    with SingleTickerProviderStateMixin {
  TournamentState? state;
  bool isLoading = true;
  bool isSyncing = false;
  String? _syncError; // Track sync errors
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _firebaseListener;
  int?
  _previousCurrentSetIndex; // Track previous current set for remote change detection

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
    _loadState();
  }

  @override
  void dispose() {
    // Cancel Firebase listener
    _firebaseListener?.cancel();
    // Save state on dispose (when leaving screen)
    _saveState();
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
    _firebaseListener = TournamentFirebaseService()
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
              // Re-sort after receiving updates
              _resortSchedule();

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

  Future<void> _saveState() async {
    if (state != null) {
      final prefs = await SharedPreferences.getInstance();

      // Save active tournament state locally
      await prefs.setString(
        'padelTournamentState',
        jsonEncode(state!.toJson()),
      );

      // Sync to Firebase if this is an online tournament
      if (state!.gameCode != null && FirebaseService().isInitialized) {
        if (mounted) {
          setState(() {
            isSyncing = true;
            _syncError = null;
          });
        }
        try {
          await TournamentFirebaseService().updateTournament(
            gameCode: state!.gameCode!,
            tournamentData: state!,
          );
          print('✅ Synced to Firebase: ${state!.gameCode}');
          if (mounted) {
            setState(() {
              isSyncing = false;
              _syncError = null;
            });
          }
        } catch (e) {
          print('⚠️ Firebase sync failed: $e');
          if (mounted) {
            setState(() {
              isSyncing = false;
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
      // First, push local changes to Firebase
      await TournamentFirebaseService().updateTournament(
        gameCode: state!.gameCode!,
        tournamentData: state!,
      );

      // Then, pull latest from Firebase to ensure we're in sync
      final doc =
          await FirebaseFirestore.instance
              .collection('tournaments')
              .doc(state!.gameCode!)
              .get();

      if (doc.exists && mounted) {
        final data = doc.data();
        if (data != null) {
          final tournamentData =
              data['tournamentData'] as Map<String, dynamic>?;
          if (tournamentData != null) {
            final newState = TournamentState.fromJson(tournamentData);
            newState.gameCode = state!.gameCode;

            setState(() {
              state = newState;
              _resortSchedule();
            });

            await _saveStateLocally();
          }
        }
      }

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

  /// Get 6-player group matchups (0, 1, or 2)
  List<Map<String, dynamic>> _get6PlayerGroupMatchups(
    List<String> playerNames,
    int groupIndex,
  ) {
    final p = playerNames;

    // Group 0: 15 sets
    final group0 = [
      {
        'team1': [p[0], p[1]],
        'team2': [p[2], p[3]],
        'sitting': '${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[0], p[1]],
        'team2': [p[4], p[5]],
        'sitting': '${p[2]}, ${p[3]}',
      },
      {
        'team1': [p[2], p[3]],
        'team2': [p[4], p[5]],
        'sitting': '${p[0]}, ${p[1]}',
      },
      {
        'team1': [p[0], p[2]],
        'team2': [p[3], p[5]],
        'sitting': '${p[1]}, ${p[4]}',
      },
      {
        'team1': [p[0], p[2]],
        'team2': [p[1], p[4]],
        'sitting': '${p[3]}, ${p[5]}',
      },
      {
        'team1': [p[1], p[4]],
        'team2': [p[3], p[5]],
        'sitting': '${p[0]}, ${p[2]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[1], p[5]],
        'sitting': '${p[2]}, ${p[4]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[2], p[4]],
        'sitting': '${p[1]}, ${p[5]}',
      },
      {
        'team1': [p[1], p[5]],
        'team2': [p[2], p[4]],
        'sitting': '${p[0]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[4]],
        'team2': [p[1], p[3]],
        'sitting': '${p[2]}, ${p[5]}',
      },
      {
        'team1': [p[0], p[4]],
        'team2': [p[2], p[5]],
        'sitting': '${p[1]}, ${p[3]}',
      },
      {
        'team1': [p[1], p[3]],
        'team2': [p[2], p[5]],
        'sitting': '${p[0]}, ${p[4]}',
      },
      {
        'team1': [p[0], p[5]],
        'team2': [p[1], p[2]],
        'sitting': '${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[0], p[5]],
        'team2': [p[3], p[4]],
        'sitting': '${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[1], p[2]],
        'team2': [p[3], p[4]],
        'sitting': '${p[0]}, ${p[5]}',
      },
    ];

    // Group 1: 15 sets
    final group1 = [
      {
        'team1': [p[0], p[1]],
        'team2': [p[3], p[2]],
        'sitting': '${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[0], p[1]],
        'team2': [p[4], p[5]],
        'sitting': '${p[3]}, ${p[2]}',
      },
      {
        'team1': [p[3], p[2]],
        'team2': [p[4], p[5]],
        'sitting': '${p[0]}, ${p[1]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[2], p[5]],
        'sitting': '${p[1]}, ${p[4]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[1], p[4]],
        'sitting': '${p[2]}, ${p[5]}',
      },
      {
        'team1': [p[1], p[4]],
        'team2': [p[2], p[5]],
        'sitting': '${p[0]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[2]],
        'team2': [p[1], p[5]],
        'sitting': '${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[0], p[2]],
        'team2': [p[3], p[4]],
        'sitting': '${p[1]}, ${p[5]}',
      },
      {
        'team1': [p[1], p[5]],
        'team2': [p[3], p[4]],
        'sitting': '${p[0]}, ${p[2]}',
      },
      {
        'team1': [p[0], p[4]],
        'team2': [p[1], p[2]],
        'sitting': '${p[3]}, ${p[5]}',
      },
      {
        'team1': [p[0], p[4]],
        'team2': [p[2], p[3]],
        'sitting': '${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[1], p[2]],
        'team2': [p[3], p[5]],
        'sitting': '${p[0]}, ${p[4]}',
      },
      {
        'team1': [p[0], p[5]],
        'team2': [p[1], p[3]],
        'sitting': '${p[2]}, ${p[4]}',
      },
      {
        'team1': [p[0], p[5]],
        'team2': [p[2], p[4]],
        'sitting': '${p[1]}, ${p[3]}',
      },
      {
        'team1': [p[1], p[3]],
        'team2': [p[2], p[4]],
        'sitting': '${p[0]}, ${p[5]}',
      },
    ];

    // Group 2: 15 sets
    final group2 = [
      {
        'team1': [p[1], p[2]],
        'team2': [p[0], p[3]],
        'sitting': '${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[1], p[2]],
        'team2': [p[4], p[5]],
        'sitting': '${p[0]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[4], p[5]],
        'sitting': '${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[1], p[0]],
        'team2': [p[3], p[5]],
        'sitting': '${p[2]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[0]],
        'team2': [p[2], p[4]],
        'sitting': '${p[3]}, ${p[5]}',
      },
      {
        'team1': [p[2], p[4]],
        'team2': [p[3], p[5]],
        'sitting': '${p[1]}, ${p[0]}',
      },
      {
        'team1': [p[1], p[3]],
        'team2': [p[2], p[5]],
        'sitting': '${p[0]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[3]],
        'team2': [p[0], p[4]],
        'sitting': '${p[2]}, ${p[5]}',
      },
      {
        'team1': [p[2], p[5]],
        'team2': [p[0], p[4]],
        'sitting': '${p[1]}, ${p[3]}',
      },
      {
        'team1': [p[1], p[4]],
        'team2': [p[2], p[3]],
        'sitting': '${p[0]}, ${p[5]}',
      },
      {
        'team1': [p[1], p[4]],
        'team2': [p[0], p[5]],
        'sitting': '${p[2]}, ${p[3]}',
      },
      {
        'team1': [p[2], p[3]],
        'team2': [p[0], p[5]],
        'sitting': '${p[1]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[5]],
        'team2': [p[2], p[0]],
        'sitting': '${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[5]],
        'team2': [p[3], p[4]],
        'sitting': '${p[2]}, ${p[0]}',
      },
      {
        'team1': [p[2], p[0]],
        'team2': [p[3], p[4]],
        'sitting': '${p[1]}, ${p[5]}',
      },
    ];

    // Return the requested group (cycle through 0, 1, 2)
    final selectedGroupIndex = groupIndex % 3;
    if (selectedGroupIndex == 1) return group1;
    if (selectedGroupIndex == 2) return group2;
    return group0;
  }

  /// Get 7-player group matchups (0, 1, or 2)
  List<Map<String, dynamic>> _get7PlayerGroupMatchups(
    List<String> playerNames,
    int groupIndex,
  ) {
    final p = playerNames; // p[0..6] = Player1..Player7

    // GROUP 1: Sets 1-14
    final group0 = [
      {
        'team1': [p[3], p[5]],
        'team2': [p[4], p[6]],
        'sitting': '${p[0]}, ${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[0], p[1]],
        'team2': [p[2], p[6]],
        'sitting': '${p[3]}, ${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[2], p[5]],
        'team2': [p[3], p[4]],
        'sitting': '${p[6]}, ${p[0]}, ${p[1]}',
      },
      {
        'team1': [p[0], p[5]],
        'team2': [p[1], p[6]],
        'sitting': '${p[2]}, ${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[3]],
        'team2': [p[2], p[4]],
        'sitting': '${p[5]}, ${p[6]}, ${p[0]}',
      },
      {
        'team1': [p[0], p[4]],
        'team2': [p[5], p[6]],
        'sitting': '${p[1]}, ${p[2]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[1], p[2]],
        'sitting': '${p[4]}, ${p[5]}, ${p[6]}',
      },
      {
        'team1': [p[3], p[6]],
        'team2': [p[4], p[5]],
        'sitting': '${p[0]}, ${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[0], p[2]],
        'team2': [p[1], p[6]],
        'sitting': '${p[3]}, ${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[2], p[4]],
        'team2': [p[3], p[5]],
        'sitting': '${p[6]}, ${p[0]}, ${p[1]}',
      },
      {
        'team1': [p[0], p[6]],
        'team2': [p[1], p[5]],
        'sitting': '${p[2]}, ${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[4]],
        'team2': [p[2], p[3]],
        'sitting': '${p[5]}, ${p[6]}, ${p[0]}',
      },
      {
        'team1': [p[0], p[5]],
        'team2': [p[4], p[6]],
        'sitting': '${p[1]}, ${p[2]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[1], p[2]],
        'sitting': '${p[4]}, ${p[5]}, ${p[6]}',
      },
    ];

    // GROUP 2: Sets 15-28
    final group1 = [
      {
        'team1': [p[3], p[6]],
        'team2': [p[4], p[5]],
        'sitting': '${p[0]}, ${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[0], p[1]],
        'team2': [p[2], p[6]],
        'sitting': '${p[3]}, ${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[2], p[5]],
        'team2': [p[3], p[4]],
        'sitting': '${p[6]}, ${p[0]}, ${p[1]}',
      },
      {
        'team1': [p[0], p[6]],
        'team2': [p[1], p[5]],
        'sitting': '${p[2]}, ${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[4]],
        'team2': [p[2], p[3]],
        'sitting': '${p[5]}, ${p[6]}, ${p[0]}',
      },
      {
        'team1': [p[0], p[4]],
        'team2': [p[5], p[6]],
        'sitting': '${p[1]}, ${p[2]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[2]],
        'team2': [p[1], p[3]],
        'sitting': '${p[4]}, ${p[5]}, ${p[6]}',
      },
      {
        'team1': [p[3], p[5]],
        'team2': [p[4], p[6]],
        'sitting': '${p[0]}, ${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[0], p[2]],
        'team2': [p[1], p[6]],
        'sitting': '${p[3]}, ${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[2], p[5]],
        'team2': [p[3], p[4]],
        'sitting': '${p[6]}, ${p[0]}, ${p[1]}',
      },
      {
        'team1': [p[0], p[6]],
        'team2': [p[1], p[5]],
        'sitting': '${p[2]}, ${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[3]],
        'team2': [p[2], p[4]],
        'sitting': '${p[5]}, ${p[6]}, ${p[0]}',
      },
      {
        'team1': [p[0], p[4]],
        'team2': [p[5], p[6]],
        'sitting': '${p[1]}, ${p[2]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[1], p[2]],
        'sitting': '${p[4]}, ${p[5]}, ${p[6]}',
      },
    ];

    // GROUP 3: Sets 29-42
    final group2 = [
      {
        'team1': [p[3], p[6]],
        'team2': [p[4], p[5]],
        'sitting': '${p[0]}, ${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[0], p[1]],
        'team2': [p[2], p[6]],
        'sitting': '${p[3]}, ${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[2], p[4]],
        'team2': [p[3], p[5]],
        'sitting': '${p[6]}, ${p[0]}, ${p[1]}',
      },
      {
        'team1': [p[0], p[5]],
        'team2': [p[1], p[6]],
        'sitting': '${p[2]}, ${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[4]],
        'team2': [p[2], p[3]],
        'sitting': '${p[5]}, ${p[6]}, ${p[0]}',
      },
      {
        'team1': [p[0], p[4]],
        'team2': [p[5], p[6]],
        'sitting': '${p[1]}, ${p[2]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[2]],
        'team2': [p[1], p[3]],
        'sitting': '${p[4]}, ${p[5]}, ${p[6]}',
      },
      {
        'team1': [p[3], p[6]],
        'team2': [p[4], p[5]],
        'sitting': '${p[0]}, ${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[0], p[1]],
        'team2': [p[2], p[6]],
        'sitting': '${p[3]}, ${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[2], p[5]],
        'team2': [p[3], p[4]],
        'sitting': '${p[6]}, ${p[0]}, ${p[1]}',
      },
      {
        'team1': [p[0], p[6]],
        'team2': [p[1], p[5]],
        'sitting': '${p[2]}, ${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[4]],
        'team2': [p[2], p[3]],
        'sitting': '${p[5]}, ${p[6]}, ${p[0]}',
      },
      {
        'team1': [p[0], p[5]],
        'team2': [p[4], p[6]],
        'sitting': '${p[1]}, ${p[2]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[1], p[2]],
        'sitting': '${p[4]}, ${p[5]}, ${p[6]}',
      },
    ];

    // Return the requested group (cycle through 0, 1, 2)
    final selectedGroupIndex = groupIndex % 3;
    if (selectedGroupIndex == 1) return group1;
    if (selectedGroupIndex == 2) return group2;
    return group0;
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

    // Run new sorting algorithm
    try {
      final sortedSchedule = TournamentSortingEngine.sortSchedule(
        allSets: state!.schedule,
        allPlayers: allPlayers,
        forcedCurrentSet: forcedCurrent,
      );

      // Update schedule with sorted version
      state!.schedule = sortedSchedule;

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
      // Set priority to 1000 (high priority)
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
      final activePlayers = state!.players.where((p) => !p.isOnHold && p.name != playerName).toList();
      
      if (activePlayers.isEmpty) {
        // Player is alone, reset hidden counts
        player.hiddenGamesPlayed = 0;
        player.hiddenTimesServed = 0;
      } else {
        // Get serving counts for active players
        final servingCounts = _calculateServingCounts();
        
        // Find minimum games played
        int minGames = activePlayers
            .map((p) => state!.schedule
                .where((s) => s.status == 'done' || s.status == 'current')
                .where((s) => [...s.team1, ...s.team2].contains(p.name))
                .length)
            .reduce((a, b) => a < b ? a : b);
        
        // Find minimum serves
        int minServes = activePlayers
            .map((p) => servingCounts[p.name] ?? 0)
            .reduce((a, b) => a < b ? a : b);
        
        // Set hidden counts to minimum (THIS IS THE KEY!)
        player.hiddenGamesPlayed = minGames;
        player.hiddenTimesServed = minServes;
        
        print('✅ Player $playerName unhold. Hidden counts: $minGames games, $minServes serves');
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

    // Sort by serving count (asc), then by serving history order
    playerServingData.sort((a, b) {
      final countCompare = (a['servingCount'] as int).compareTo(
        b['servingCount'] as int,
      );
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

    if (action == 'win') {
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
                    backgroundColor: AppTheme.surfaceDark,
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
                        const Text(
                          'How many games were played in this set?',
                          style: AppTheme.bodyText,
                        ),
                        const SizedBox(height: AppTheme.spacingMedium),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTheme.spacingSmall,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.cardDark,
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
                            dropdownColor: AppTheme.cardDark,
                            style: AppTheme.bodyText,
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

        // Ensure serving order is calculated if not already
        if (match.servingOrder == null || match.servingOrder!.isEmpty) {
          match.servingOrder = _calculateServingOrder(match);
        }

        // Recalculate serving history order from all matches
        _recalculateServingHistoryOrder();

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

        // If this was the current set, scroll to top and show new current
        if (wasCurrentSet) {
          final newCurrent = state!.schedule.firstWhere(
            (m) => m.status == 'current',
            orElse: () => match,
          );

          if (newCurrent != match) {
            _scrollToTopWithMessage(
              'Set completed! Now playing: ${newCurrent.team1.join(" & ")} vs ${newCurrent.team2.join(" & ")}',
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
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.surfaceDark,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
            ),
            title: const Text('Player Rankings', style: AppTheme.titleText),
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
                          builder:
                              (context) => PlayerStatsScreen(
                                playerName: player.name,
                                allMatches: state!.schedule,
                                allPlayers: state!.players,
                              ),
                        ),
                      );
                    },
                    child: Container(
                      margin: const EdgeInsets.only(
                        bottom: AppTheme.spacingSmall,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingMedium,
                        vertical: AppTheme.spacingSmall,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.cardDark,
                        borderRadius: BorderRadius.circular(
                          AppTheme.borderRadiusSmall,
                        ),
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
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                                const SizedBox(height: AppTheme.spacingXSmall),
                                Row(
                                  children: [
                                    Text(
                                      '${player.wins}',
                                      style: AppTheme.smallText.copyWith(
                                        color: AppTheme.successGreen,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      ' | ',
                                      style: AppTheme.smallText.copyWith(
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                    Text(
                                      '${player.losses}',
                                      style: AppTheme.smallText.copyWith(
                                        color: AppTheme.errorRed,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      ' (Serving: ',
                                      style: AppTheme.smallText.copyWith(
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                    Text(
                                      '${servingCounts[player.name] ?? 0}',
                                      style: AppTheme.smallText.copyWith(
                                        color: AppTheme.warningAmber,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      ')',
                                      style: AppTheme.smallText.copyWith(
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios,
                            size: AppTheme.fontSizeBody,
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
      builder:
          (context) => AlertDialog(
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
        final currentMaxIndex = state!.schedule
            .map((m) => m.originalIndex)
            .reduce((a, b) => a > b ? a : b);

        // Check if there's a current set before extending
        final hasCurrentSet = state!.schedule.any((m) => m.status == 'current');

        final newMatches = <PadelMatch>[];

        // For 6-player and 7-player tournaments: use next group rotation
        if (state!.players.length == 6 || state!.players.length == 7) {
          // Move to next group
          state!.currentRotationGroup = (state!.currentRotationGroup + 1) % 3;

          // Generate new sets from the next group
          final playerNames = state!.players.map((p) => p.name).toList();
          final nextGroupSets =
              state!.players.length == 6
                  ? _get6PlayerGroupMatchups(
                    playerNames,
                    state!.currentRotationGroup,
                  )
                  : _get7PlayerGroupMatchups(
                    playerNames,
                    state!.currentRotationGroup,
                  );

          for (var i = 0; i < nextGroupSets.length; i++) {
            final matchup = nextGroupSets[i];
            newMatches.add(
              PadelMatch(
                team1: List<String>.from(matchup['team1'] as List),
                team2: List<String>.from(matchup['team2'] as List),
                sittingOut: matchup['sitting'] as String,
                status: (i == 0 && !hasCurrentSet) ? 'current' : 'upcoming',
                originalIndex: currentMaxIndex + 1 + i,
              ),
            );
          }
        } else {
          // For other formats: duplicate existing sets
          for (var i = 0; i < originalSetCount; i++) {
            final originalMatch = state!.schedule[i];
            newMatches.add(
              PadelMatch(
                team1: List<String>.from(originalMatch.team1),
                team2: List<String>.from(originalMatch.team2),
                sittingOut: originalMatch.sittingOut,
                status: (i == 0 && !hasCurrentSet) ? 'current' : 'upcoming',
                originalIndex: currentMaxIndex + 1 + i,
              ),
            );
          }
        }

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
      builder:
          (context) => AlertDialog(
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
          (context) => _ShareTournamentDialog(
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
        print('✅ Calculated serving order for new set: ${newMatch.servingOrder}');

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
    final result = await showDialog<Map<String, List<String>>>(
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
        _filterTeam1 = result['team1'] ?? [];
        _filterTeam2 = result['team2'] ?? [];
        _filterSittingOut = result['sittingOut'] ?? [];
        _isFilterActive =
            _filterTeam1.isNotEmpty ||
            _filterTeam2.isNotEmpty ||
            _filterSittingOut.isNotEmpty;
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

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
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
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSyncing) ...[
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white70),
                ),
              ),
              const SizedBox(width: 8),
            ],
            if (_isFilterActive)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryTeal,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'FILTERED',
                  style: AppTheme.smallText.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textLight,
                    fontSize: 10,
                  ),
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder:
                      (context) => TournamentSettingsScreen(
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
                    ? Icons.cloud_off
                    : Icons.cloud_done,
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
              icon: const Icon(Icons.share),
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
              Padding(
                padding: const EdgeInsets.all(AppTheme.spacingMedium),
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

                    return Text(
                      _isFilterActive
                          ? '$filteredCount Sets (filtered)'
                          : '${state!.schedule.length} Total Sets ($remainingSets remaining)',
                      style: AppTheme.bodyTextSecondary,
                      textAlign: TextAlign.center,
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
                            const Icon(
                              Icons.filter_alt_off,
                              size: 64, // Large icon for empty state
                              color: AppTheme.textSecondary,
                            ),
                            const SizedBox(height: AppTheme.spacingMedium),
                            Text(
                              'No sets match the current filter',
                              style: AppTheme.bodyText.copyWith(
                                color: AppTheme.textSecondary,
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
                            return _buildMatchCard(originalIndex);
                          },
                        );
                      },
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppTheme.spacingMedium),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return Row(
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
                    );
                  },
                ),
              ),
            ],
          ),
          // Floating Action Buttons positioned above bottom bar on the right
          Positioned(
            right: 16,
            bottom: 96, // Above the bottom button bar with more spacing
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Add Set button
                FloatingActionButton(
                  heroTag: 'addSet',
                  onPressed: _showAddSetDialog,
                  backgroundColor: AppTheme.primaryTeal,
                  tooltip: 'Add new set',
                  child: const Icon(Icons.add, color: AppTheme.textLight),
                ),
                const SizedBox(height: AppTheme.spacingMedium),
                // Filter button
                FloatingActionButton(
                  heroTag: 'filter',
                  onPressed: _isFilterActive ? _clearFilter : _showFilterDialog,
                  backgroundColor:
                      _isFilterActive
                          ? AppTheme.errorRed
                          : AppTheme.warningAmber,
                  tooltip: _isFilterActive ? 'Clear filter' : 'Filter sets',
                  child: Icon(
                    _isFilterActive ? Icons.close : Icons.filter_alt,
                    color: AppTheme.textLight,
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
          height: AppTheme.buttonHeightStandard,
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: ElevatedButton(
                  onPressed: () => _handleMatchAction(index, 'change-winner'),
                  style: AppTheme.primaryButton(
                    fontSize: AppTheme.fontSizeSmall,
                  ),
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
                  style: AppTheme.warningButton(
                    fontSize: AppTheme.fontSizeMedium,
                  ),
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
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingSmall,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.cardDark,
                  borderRadius: BorderRadius.circular(
                    AppTheme.borderRadiusSmall,
                  ),
                  border: Border.all(
                    color: AppTheme.primaryTeal.withOpacity(0.3),
                    width: AppTheme.borderWidthThin,
                  ),
                ),
                child: DropdownButton<int>(
                  value: match.gamesCount,
                  isExpanded: true,
                  underline: const SizedBox(),
                  dropdownColor: AppTheme.cardDark,
                  style: AppTheme.bodyText,
                  items:
                      getAvailableGameCounts(state!.gameFormat)
                          .map(
                            (games) => DropdownMenuItem(
                              value: games,
                              child: Text('$games Games'),
                            ),
                          )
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
                style: AppTheme.primaryButton(
                  fontSize: AppTheme.fontSizeMedium,
                ),
                child: const Text('Done'),
              ),
            ),
            const SizedBox(width: AppTheme.spacingSmall),
            Expanded(
              child: TextButton(
                onPressed: () => _handleMatchAction(index, 'cancel-edit'),
                style: AppTheme.secondaryButton(
                  fontSize: AppTheme.fontSizeMedium,
                ),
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
              style: AppTheme.secondaryButton(
                fontSize: AppTheme.fontSizeMedium,
              ),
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
              height: AppTheme.buttonHeightStandard,
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: ElevatedButton(
                      onPressed:
                          () => _handleMatchAction(index, 'win', team: 1),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.team1Bg,
                        foregroundColor: AppTheme.textLight,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppTheme.borderRadiusSmall,
                          ),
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
                      style: AppTheme.secondaryButton(
                        fontSize: AppTheme.fontSizeMedium,
                      ),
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
                      onPressed:
                          () => _handleMatchAction(index, 'win', team: 2),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.team2Bg,
                        foregroundColor: AppTheme.textLight,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppTheme.borderRadiusSmall,
                          ),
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
                width: AppTheme.buttonWidthNarrow,
                child: ElevatedButton(
                  onPressed: () => _handleMatchAction(index, 'play'),
                  style: AppTheme.primaryButton(
                    fontSize: AppTheme.fontSizeMedium,
                  ),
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
                width: AppTheme.buttonWidthNarrow,
                child: ElevatedButton(
                  onPressed: () => _handleMatchAction(index, 'play'),
                  style: AppTheme.secondaryButton(
                    fontSize: AppTheme.fontSizeMedium,
                  ),
                  child: const Text('Play Now', textAlign: TextAlign.center),
                ),
              ),
            ),
          ];
      }
    }

    // Check if this is the new current set with visual effect
    // Apply effect to current set (which is always at top after sorting)
    final bool showEffect =
        _showNewCurrentSetEffect && match.status == 'current';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMedium),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        border: Border.all(
          color: borderColor,
          width: AppTheme.borderWidthMedium,
        ),
        // Add glowing shadow effect for new current set
        boxShadow:
            showEffect
                ? [
                  BoxShadow(
                    color: AppTheme.primaryTeal.withOpacity(0.6),
                    blurRadius: 20,
                    spreadRadius: 5,
                  ),
                ]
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
                  child: Row(
                    children: [
                      // Priority indicator
                      if (match.queuePriority > 0)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Icon(
                            Icons.star,
                            size: 16,
                            color: Colors.amber,
                          ),
                        ),
                      Flexible(
                        child: Text(
                          match.setName ?? 'Set ${match.originalIndex + 1}',
                          style: AppTheme.labelText,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (statusWidget != null) statusWidget,
                    // 3-dot menu for upcoming sets only
                    if (match.status == 'upcoming') ...[
                      const SizedBox(width: 8),
                      PopupMenuButton<String>(
                        icon: Icon(
                          Icons.more_vert,
                          color: AppTheme.textSecondary,
                          size: 20,
                        ),
                        color: AppTheme.cardDark,
                        onSelected: (value) {
                          if (value == 'move_to_next') {
                            _moveSetToNextUp(index);
                          }
                        },
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            value: 'move_to_next',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.arrow_upward,
                                  size: 18,
                                  color: AppTheme.primaryTeal,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Move to Next Up',
                                  style: AppTheme.bodyText,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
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
                  overflow: TextOverflow.visible,
                  softWrap: true,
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
                      borderRadius: BorderRadius.circular(
                        AppTheme.borderRadiusSmall,
                      ),
                      border:
                          match.status == 'done' && match.winner == 1
                              ? Border.all(
                                color: AppTheme.successGreen,
                                width: AppTheme.borderWidthThick,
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spacingSmall,
                  ),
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
                      borderRadius: BorderRadius.circular(
                        AppTheme.borderRadiusSmall,
                      ),
                      border:
                          match.status == 'done' && match.winner == 2
                              ? Border.all(
                                color: AppTheme.successGreen,
                                width: AppTheme.borderWidthThick,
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
            if (match.servingOrder != null &&
                match.servingOrder!.isNotEmpty) ...[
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
                    width: AppTheme.borderWidthThin,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.sports_tennis,
                      size: AppTheme.fontSizeBody,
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
    return Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spacingSmall,
          vertical: AppTheme.spacingXSmall,
        ),
        decoration: BoxDecoration(
          color: color.withOpacity(0.2),
          borderRadius: BorderRadius.circular(AppTheme.spacingXSmall),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            text,
            style: AppTheme.smallText.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}

/// Share Tournament Dialog with Access Settings Display
class _ShareTournamentDialog extends StatefulWidget {
  final String gameCode;
  final Map<String, dynamic>? accessSettings;

  const _ShareTournamentDialog({required this.gameCode, this.accessSettings});

  @override
  State<_ShareTournamentDialog> createState() => _ShareTournamentDialogState();
}

class _ShareTournamentDialogState extends State<_ShareTournamentDialog> {
  bool _isPasswordVisible = false;

  String _getAccessModeText() {
    if (widget.accessSettings == null) return 'Loading...';

    final allowViewers =
        widget.accessSettings!['allowViewers'] as bool? ?? false;
    final allowEditors =
        widget.accessSettings!['allowEditors'] as bool? ?? false;

    if (allowViewers && allowEditors) {
      return 'Mix (Viewers & Editors)';
    } else if (allowEditors) {
      return 'Editors Only';
    } else if (allowViewers) {
      return 'Viewers Only';
    }
    return 'Unknown';
  }

  IconData _getAccessIcon() {
    if (widget.accessSettings == null) return Icons.help_outline;

    final allowViewers =
        widget.accessSettings!['allowViewers'] as bool? ?? false;
    final allowEditors =
        widget.accessSettings!['allowEditors'] as bool? ?? false;

    if (allowViewers && allowEditors) {
      return Icons.people;
    } else if (allowEditors) {
      return Icons.edit;
    } else if (allowViewers) {
      return Icons.visibility;
    }
    return Icons.help_outline;
  }

  @override
  Widget build(BuildContext context) {
    final editorPassword = widget.accessSettings?['editorPassword'] as String?;
    final hasPassword = editorPassword != null && editorPassword.isNotEmpty;

    return AlertDialog(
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

          // Game Code Display
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingLarge),
            decoration: BoxDecoration(
              color: AppTheme.surfaceDark,
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
              border: Border.all(color: AppTheme.primaryTeal, width: 2),
            ),
            child: Text(
              widget.gameCode,
              style: AppTheme.heroText.copyWith(
                color: AppTheme.primaryTeal,
                letterSpacing: AppTheme.spacingSmall,
              ),
            ),
          ),

          const SizedBox(height: AppTheme.spacingLarge),

          // Access Mode Display
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            decoration: BoxDecoration(
              color: AppTheme.surfaceDark,
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
              border: Border.all(color: AppTheme.borderGray),
            ),
            child: Row(
              children: [
                Icon(_getAccessIcon(), color: AppTheme.primaryTeal, size: 20),
                const SizedBox(width: AppTheme.spacingSmall),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Access Mode', style: AppTheme.labelText),
                      Text(
                        _getAccessModeText(),
                        style: AppTheme.bodyText.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Editor Password Display (if exists)
          if (hasPassword) ...[
            const SizedBox(height: AppTheme.spacingMedium),
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingMedium),
              decoration: BoxDecoration(
                color: AppTheme.warningAmber.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                border: Border.all(color: AppTheme.warningAmber),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.lock,
                    color: AppTheme.warningAmber,
                    size: 20,
                  ),
                  const SizedBox(width: AppTheme.spacingSmall),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Editor Password',
                          style: AppTheme.labelText,
                        ),
                        Text(
                          _isPasswordVisible ? editorPassword : '••••••••',
                          style: AppTheme.bodyText.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      _isPasswordVisible
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: AppTheme.warningAmber,
                    ),
                    onPressed: () {
                      setState(() {
                        _isPasswordVisible = !_isPasswordVisible;
                      });
                    },
                    tooltip:
                        _isPasswordVisible ? 'Hide password' : 'Show password',
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: AppTheme.spacingLarge),

          // Copy Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: widget.gameCode));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Game code ${widget.gameCode} copied!'),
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
    );
  }
}
