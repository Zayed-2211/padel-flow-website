import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../app_theme.dart';
import 'mixer_tournament_screen.dart';
import '../services/firebase_service.dart';
import '../services/mixer_firebase_service.dart';
import '../services/mixer_sorting_engine.dart';
import '../services/auth_service.dart';
import '../models/mixer_tournament_models.dart';
import 'package:provider/provider.dart';
import '../providers/pro_provider.dart';
import '../services/dynamic_mixer_generator.dart';

class MixerSetupScreen extends StatefulWidget {
  final TournamentType tournamentType;

  const MixerSetupScreen({
    super.key,
    this.tournamentType = TournamentType.mixer,
  });

  @override
  State<MixerSetupScreen> createState() => _MixerSetupScreenState();
}

class _MixerSetupScreenState extends State<MixerSetupScreen> {
  int playerCount = 4;
  List<TextEditingController> controllers = [];
  bool autoSortSets = true; // Default: Automatically sort sets
  GameFormat selectedGameFormat = GameFormat.mix; // Default: Mix format
  bool createOnline = false; // Default: Offline tournament
  bool _isCreatingTournament = false; // Prevent double-tap during creation

  // Editor password for online tournaments
  final TextEditingController _editorPasswordController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    _updateControllers();
  }

  void _updateControllers() {
    final oldControllers = controllers;
    final newControllers = <TextEditingController>[];

    // Preserve existing values or create empty controllers
    for (var i = 0; i < playerCount; i++) {
      if (i < oldControllers.length) {
        // Keep existing controller
        newControllers.add(oldControllers[i]);
      } else {
        // Create new empty controller
        newControllers.add(TextEditingController());
      }
    }

    // Dispose controllers that are no longer needed
    for (var i = playerCount; i < oldControllers.length; i++) {
      oldControllers[i].dispose();
    }

    controllers = newControllers;
  }

  void _incrementPlayers() {
    if (playerCount < 7) {
      setState(() {
        playerCount++;
        _updateControllers();
      });
    }
  }

  void _decrementPlayers() {
    if (playerCount > 4) {
      setState(() {
        playerCount--;
        _updateControllers();
      });
    }
  }

  @override
  void dispose() {
    for (var controller in controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _startTournament() async {
    // Prevent double-tap
    if (_isCreatingTournament) return;

    setState(() => _isCreatingTournament = true);

    try {
      print('🎾 Starting tournament creation...');

      // Use entered names, or fallback to "Player X" if empty
      final playerNames =
          controllers.asMap().entries.map((entry) {
            final text = entry.value.text.trim();
            return text.isNotEmpty ? text : 'Player ${entry.key + 1}';
          }).toList();

      print('👥 Players: $playerNames');

      if (playerNames.length < 4 || playerNames.length > 7) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tournament requires 4-7 players!')),
        );
        return;
      }

      print('📋 Generating tournament...');
      final state = _generateTournament(
        playerNames,
        autoSort: autoSortSets,
        gameFormat: selectedGameFormat,
      );
      print('✅ Tournament generated with ${state.schedule.length} matches');

      // Save existing active tournament to history before replacing it
      print('💾 Checking for existing active tournament...');
      final prefs = await SharedPreferences.getInstance();
      final existingStateStr = prefs.getString('padelTournamentState');
      if (existingStateStr != null) {
        try {
          print('📦 Found existing tournament, saving to history...');
          final existingJson = jsonDecode(existingStateStr);
          final existingTournament = TournamentState.fromJson(existingJson);

          // Load existing history
          final historyStr = prefs.getString('padelTournamentsHistory');
          List<Map<String, dynamic>> history = [];
          if (historyStr != null) {
            final historyJson = jsonDecode(historyStr) as List;
            history =
                historyJson.map((h) => h as Map<String, dynamic>).toList();
          }

          // Add existing tournament to history (avoid duplicates by ID)
          final existingId = existingTournament.id;
          if (existingId != null) {
            // Remove any existing entry with same ID
            history.removeWhere((item) {
              try {
                final t = TournamentState.fromJson(item);
                return t.id == existingId;
              } catch (e) {
                return false;
              }
            });
          }

          // Add to history
          history.add(existingTournament.toJson());
          await prefs.setString('padelTournamentsHistory', jsonEncode(history));
          print('✅ Existing tournament saved to history');
        } catch (e) {
          print('⚠️ Error saving existing tournament to history: $e');
        }
      }

      // Save new tournament as active
      print('💾 Saving new tournament locally...');
      await prefs.setString('padelTournamentState', jsonEncode(state.toJson()));
      print('✅ New tournament saved locally');

      // Create tournament in Firebase only if user chose online mode
      if (createOnline && FirebaseService().isInitialized) {
        print('🔥 Creating online tournament...');

        // Show loading dialog
        if (mounted) {
          // Check for monthly limit first
          final proProvider = Provider.of<ProProvider>(context, listen: false);
          final maxTournaments = proProvider.getMaxTournaments();

          if (maxTournaments != -1) {
            // -1 is unlimited
            // Count tournaments created this month
            final userTournaments = await AuthService().getUserTournaments();
            final now = DateTime.now();
            int currentMonthCount = 0;

            for (final t in userTournaments) {
              if (t['joinedAt'] is Timestamp) {
                final joinedAt = (t['joinedAt'] as Timestamp).toDate();
                if (joinedAt.year == now.year && joinedAt.month == now.month) {
                  // Only count tournaments where they are 'admin' (creator) and it is online type (mixer or team)
                  // AuthService only stores if role is present.
                  if (t['role'] == 'Admin') {
                    currentMonthCount++;
                  }
                }
              }
            }

            if (currentMonthCount >= maxTournaments) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Limit reached: You can only create $maxTournaments online tournaments per month.',
                    ),
                    backgroundColor: AppTheme.errorRed,
                  ),
                );
              }
              setState(() => _isCreatingTournament = false);
              return;
            }
          }

          showDialog(
            context: context,
            barrierDismissible: false,
            builder:
                (context) => WillPopScope(
                  onWillPop: () async => false,
                  child: Center(
                    child: Card(
                      color: AppTheme.getSurface(context),
                      child: Padding(
                        padding: const EdgeInsets.all(AppTheme.spacingLarge),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircularProgressIndicator(
                              color: AppTheme.primaryTeal,
                            ),
                            const SizedBox(height: AppTheme.spacingMedium),
                            Text(
                              'Creating online tournament...',
                              style: TextStyle(
                                color: AppTheme.getTextPrimary(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
          );
        }

        try {
          final tournamentService = MixerFirebaseService();

          // New simplified logic:
          // - If password is empty: everyone joins as editor (allowViewers=false, allowEditors=true, no password)
          // - If password is set: no password = viewer, with password = editor (allowViewers=true, allowEditors=true, password set)
          final String? editorPassword =
              _editorPasswordController.text.trim().isNotEmpty
                  ? _editorPasswordController.text.trim()
                  : null;

          final bool allowViewers =
              editorPassword != null; // Only allow viewers if password is set
          final bool allowEditors = true; // Always allow editors

          // Set creator role and store in userRoles map
          final currentUser = FirebaseService().auth?.currentUser;
          state.userRole = 'Admin'; // Creator is always Admin

          // 💡 Store creator's role in userRoles map for persistence
          if (currentUser != null) {
            state.userRoles = {...state.userRoles, currentUser.uid: 'Admin'};
            print(
              '💾 Stored creator role in userRoles map: Admin for ${currentUser.uid}',
            );
          }

          final gameCode = await tournamentService.createTournament(
            tournamentData: state,
            allowViewers: allowViewers,
            allowEditors: allowEditors,
            editorPassword: editorPassword,
          );

          // Store game code and role in state
          state.gameCode = gameCode;
          state.creatorEmail = currentUser?.email;
          state.creatorName = currentUser?.displayName ?? currentUser?.email;

          // Save state with userRoles included
          await prefs.setString(
            'padelTournamentState',
            jsonEncode(state.toJson()),
          );

          print('✅ Online tournament created with game code: $gameCode');

          // Sync to User Profile
          try {
            print('🔄 Syncing tournament to user profile...');
            await AuthService().addTournamentToUser(
              gameCode,
              'Admin', // Creator is admin
              'mixer',
            );
            print('✅ Synced to user profile');
          } catch (e) {
            print('⚠️ Error syncing to user profile: $e');
            // Non-blocking error
          }

          // Close loading dialog
          if (mounted) Navigator.pop(context);

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Tournament created! Code: $gameCode',
                        style: const TextStyle(
                          color: Colors.white,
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
                margin: const EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 16,
                  bottom: 80,
                ),
                duration: const Duration(seconds: 3),
              ),
            );
          }
        } catch (e) {
          print('❌ Error creating Firebase tournament: $e');

          // Close loading dialog on error
          if (mounted) Navigator.pop(context);

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(Icons.warning, color: Colors.white, size: 20),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Failed to create online. Created offline instead.',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                backgroundColor: AppTheme.warningAmber,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                margin: const EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 16,
                  bottom: 80,
                ),
                duration: const Duration(seconds: 3),
              ),
            );
          }
        }
      } else {
        // Offline tournament
        print('📱 Creating offline tournament (no game code)');
        state.userRole = 'Admin'; // Offline tournaments: user is Admin
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: const [
                  Icon(Icons.check_circle, color: Colors.white, size: 20),
                  SizedBox(width: 12),
                  Text(
                    'Tournament created!',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              backgroundColor: AppTheme.successGreen,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              margin: const EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: 80,
              ),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }

      print('🚀 Navigating to tournament screen...');
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const MixerTournamentScreen(),
          ),
        );
      }
      print('✅ Navigation complete');
    } catch (e, stackTrace) {
      print('💥 CRITICAL ERROR in _startTournament: $e');

      // Close loading dialog if it's open
      if (mounted) {
        try {
          Navigator.pop(context);
        } catch (_) {
          // Dialog might not be open
        }
      }
      print('Stack trace: $stackTrace');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating tournament: $e'),
            backgroundColor: AppTheme.errorRed,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      // Always reset loading state
      if (mounted) {
        setState(() => _isCreatingTournament = false);
      }
    }
  }

  TournamentState _generate5PlayerTournament(
    List<String> playerNames, {
    bool autoSort = true,
    GameFormat gameFormat = GameFormat.mix,
  }) {
    final players = playerNames.map((name) => Player(name: name)).toList();

    // Use dynamic generator for balanced matchups
    final schedule = DynamicMixerGenerator.generateMixerSchedule(
      players: playerNames,
      existingMatches: [],
      blockSize: 15, // 15 matches for 5 players (C(5,4) * 3 = 15)
    );

    // Set first match as current
    if (schedule.isNotEmpty) {
      schedule[0].status = 'current';
      schedule[0].servingOrder = _calculateServingOrderForNewTournament(
        schedule[0],
        playerNames,
      );
    }

    // Assign set names
    for (var i = 0; i < schedule.length; i++) {
      schedule[i].setName = 'Set ${i + 1}';
    }

    return TournamentState(
      players: players,
      schedule: schedule,
      currentSetIndex: 0,
      isTournamentActive: true,
      id: DateTime.now().millisecondsSinceEpoch,
      servingHistoryOrder: List<String>.from(playerNames),
      autoSort: autoSort,
      gameFormat: gameFormat,
      isDynamic: true,
      sitOutQueue:
          playerNames.length == 5 ? List<String>.from(playerNames) : [],
    );
  }

  /// Calculate serving order for new tournament (all players have 0 serves)
  List<String> _calculateServingOrderForNewTournament(
    PadelMatch match,
    List<String> allPlayers,
  ) {
    // For new tournament, use alphabetical order as tiebreaker
    final allMatchPlayers = [...match.team1, ...match.team2];
    allMatchPlayers.sort(); // Alphabetical order

    final team1Players =
        allMatchPlayers.where((p) => match.team1.contains(p)).toList();
    final team2Players =
        allMatchPlayers.where((p) => match.team2.contains(p)).toList();

    // Team 1 serves first in new tournament
    return [team1Players[0], team2Players[0], team1Players[1], team2Players[1]];
  }

  TournamentState _generate6PlayerTournament(
    List<String> playerNames, {
    int groupIndex = 0,
    bool autoSort = true,
    GameFormat gameFormat = GameFormat.mix,
  }) {
    final players = playerNames.map((name) => Player(name: name)).toList();

    // Use dynamic generator for 6 players (Block size 15)
    final schedule = DynamicMixerGenerator.generateMixerSchedule(
      players: playerNames,
      existingMatches: [],
      blockSize: 15,
    );

    if (schedule.isNotEmpty) schedule[0].status = 'current';

    for (var i = 0; i < schedule.length; i++) {
      schedule[i].setName = 'Set ${i + 1}';
    }

    return TournamentState(
      players: players,
      schedule: schedule,
      currentSetIndex: 0,
      isTournamentActive: true,
      id: DateTime.now().millisecondsSinceEpoch,
      servingHistoryOrder: List<String>.from(playerNames),
      currentRotationGroup: 0,
      autoSort: autoSort,
      gameFormat: gameFormat,
      isDynamic: true,
      sitOutQueue: [],
    );
  }

  TournamentState _generate7PlayerTournament(
    List<String> playerNames, {
    int groupIndex = 0,
    bool autoSort = true,
    GameFormat gameFormat = GameFormat.mix,
  }) {
    final players = playerNames.map((name) => Player(name: name)).toList();

    // Use dynamic generator for 7 players (Block size 14)
    final schedule = DynamicMixerGenerator.generateMixerSchedule(
      players: playerNames,
      existingMatches: [],
      blockSize: 14,
    );

    if (schedule.isNotEmpty) schedule[0].status = 'current';

    for (var i = 0; i < schedule.length; i++) {
      schedule[i].setName = 'Set ${i + 1}';
    }

    return TournamentState(
      players: players,
      schedule: schedule,
      currentSetIndex: 0,
      isTournamentActive: true,
      id: DateTime.now().millisecondsSinceEpoch,
      servingHistoryOrder: List<String>.from(playerNames),
      currentRotationGroup: 0,
      autoSort: autoSort,
      gameFormat: gameFormat,
      isDynamic: true,
      sitOutQueue: [],
    );
  }

  /// Get matchups for a specific 6-player group (0, 1, or 2)
  List<Map<String, dynamic>> _get6PlayerGroup(
    List<String> playerNames,
    int groupIndex,
  ) {
    final p = playerNames; // p[0..5] = Player1..Player6

    // Group 0 (Initial): 15 sets - based on your spec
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

    // Group 1: 15 sets - based on your spec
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

    // Group 2: 15 sets - based on your spec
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
    return group0; // Default to group 0
  }

  TournamentState _generateTournament(
    List<String> playerNames, {
    bool autoSort = true,
    GameFormat gameFormat = GameFormat.mix,
  }) {
    // Special handling for 5, 6, and 7 players
    if (playerNames.length == 5) {
      return _generate5PlayerTournament(
        playerNames,
        autoSort: autoSort,
        gameFormat: gameFormat,
      );
    }
    if (playerNames.length == 6) {
      return _generate6PlayerTournament(
        playerNames,
        autoSort: autoSort,
        gameFormat: gameFormat,
      );
    }
    if (playerNames.length == 7) {
      return _generate7PlayerTournament(
        playerNames,
        autoSort: autoSort,
        gameFormat: gameFormat,
      );
    }

    final players = playerNames.map((name) => Player(name: name)).toList();

    // Generate all combinations of 4 players
    final fourPlayerGroups = _getCombinations(playerNames, 4);
    final allPossibleSets = <Map<String, dynamic>>[];

    for (var group in fourPlayerGroups) {
      allPossibleSets.add({
        'team1': [group[0], group[1]],
        'team2': [group[2], group[3]],
        'playersInSet': {...group},
      });
      allPossibleSets.add({
        'team1': [group[0], group[2]],
        'team2': [group[1], group[3]],
        'playersInSet': {...group},
      });
      allPossibleSets.add({
        'team1': [group[0], group[3]],
        'team2': [group[1], group[2]],
        'playersInSet': {...group},
      });
    }

    // Add sitting out players for each set
    for (var set in allPossibleSets) {
      final playersInSet = set['playersInSet'] as Set<String>;
      final sittingOutList =
          playerNames.where((p) => !playersInSet.contains(p)).toList();
      set['sittingOut'] =
          sittingOutList.isEmpty ? '' : sittingOutList.join(', ');
      set['sittingOutList'] = sittingOutList;
    }

    // Progressive balanced scheduling algorithm
    // Ensures players sit out fairly even in partial tournaments
    final sitOutCount = <String, int>{};
    final playCount = <String, int>{};
    for (var p in playerNames) {
      sitOutCount[p] = 0;
      playCount[p] = 0;
    }

    final balancedSchedule = <Map<String, dynamic>>[];
    final availableSets = List<Map<String, dynamic>>.from(allPossibleSets);

    for (var setIndex = 0; setIndex < allPossibleSets.length; setIndex++) {
      // Sort by:
      // 1. Players who have sat out least
      // 2. Players who have played least
      // 3. Balance both sitting and playing
      availableSets.sort((a, b) {
        final aSittingOut = a['sittingOutList'] as List<String>;
        final bSittingOut = b['sittingOutList'] as List<String>;
        final aPlayersInSet = a['playersInSet'] as Set<String>;
        final bPlayersInSet = b['playersInSet'] as Set<String>;

        // Calculate total sit out count for players sitting in this set
        var aTotalSitOut = 0;
        for (var p in aSittingOut) {
          aTotalSitOut += sitOutCount[p] ?? 0;
        }
        var bTotalSitOut = 0;
        for (var p in bSittingOut) {
          bTotalSitOut += sitOutCount[p] ?? 0;
        }

        // Calculate total play count for players playing in this set
        var aTotalPlay = 0;
        for (var p in aPlayersInSet) {
          aTotalPlay += playCount[p] ?? 0;
        }
        var bTotalPlay = 0;
        for (var p in bPlayersInSet) {
          bTotalPlay += playCount[p] ?? 0;
        }

        // Prioritize giving players with fewer sit outs a chance to sit
        // and players with fewer plays a chance to play
        final aDiff = aTotalSitOut * 2 + aTotalPlay;
        final bDiff = bTotalSitOut * 2 + bTotalPlay;

        return aDiff.compareTo(bDiff);
      });

      final chosenSet = availableSets.removeAt(0);
      balancedSchedule.add(chosenSet);

      // Update counts
      final sittingOut = chosenSet['sittingOutList'] as List<String>;
      for (var p in sittingOut) {
        sitOutCount[p] = (sitOutCount[p] ?? 0) + 1;
      }
      final playersInSet = chosenSet['playersInSet'] as Set<String>;
      for (var p in playersInSet) {
        playCount[p] = (playCount[p] ?? 0) + 1;
      }
    }

    final schedule =
        balancedSchedule
            .asMap()
            .entries
            .map(
              (entry) => PadelMatch(
                team1: List<String>.from(entry.value['team1']),
                team2: List<String>.from(entry.value['team2']),
                sittingOut: entry.value['sittingOut'] as String?,
                originalIndex: entry.key,
                status: 'upcoming',
              ),
            )
            .toList();

    // Use new sorting algorithm for optimal initial order
    // Initialize sit-out queue for 5-player tournaments
    final sitOutQueue =
        playerNames.length == 5 ? List<String>.from(playerNames) : <String>[];

    final sortingResult = MixerSortingEngine.sortSchedule(
      allSets: schedule,
      allPlayers: playerNames,
      forcedCurrentSet: null,
      persistedSitOutQueue: sitOutQueue.isNotEmpty ? sitOutQueue : null,
    );

    final sortedSchedule = sortingResult.sortedSchedule;
    final updatedQueue = sortingResult.updatedSitOutQueue;

    // Set first match as current
    if (sortedSchedule.isNotEmpty) {
      sortedSchedule[0].status = 'current';
    }

    // Assign set names after sorting: "Set 1", "Set 2", etc.
    for (var i = 0; i < sortedSchedule.length; i++) {
      sortedSchedule[i].setName = 'Set ${i + 1}';
    }

    return TournamentState(
      players: players,
      schedule: sortedSchedule,
      currentSetIndex: 0,
      isTournamentActive: true,
      id: DateTime.now().millisecondsSinceEpoch,
      servingHistoryOrder: List<String>.from(playerNames),
      autoSort: autoSort,
      gameFormat: gameFormat,
      sitOutQueue: updatedQueue,
    );
  }

  List<List<T>> _getCombinations<T>(List<T> list, int k) {
    final result = <List<T>>[];

    void backtrack(List<T> combination, int start) {
      if (combination.length == k) {
        result.add(List.from(combination));
        return;
      }
      for (var i = start; i < list.length; i++) {
        combination.add(list[i]);
        backtrack(combination, i + 1);
        combination.removeLast();
      }
    }

    backtrack([], 0);
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final String title =
        widget.tournamentType == TournamentType.mixer
            ? 'New Mixer Tournament'
            : 'New Team Tournament';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SingleChildScrollView(
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 500),
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.spacingLarge),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Number of Players', style: AppTheme.labelText),
                    const SizedBox(height: AppTheme.spacingSmall),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingMedium,
                        vertical: AppTheme.spacingSmall,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.getSurface(context),
                        borderRadius: BorderRadius.circular(
                          AppTheme.borderRadiusSmall,
                        ),
                        border: Border.all(
                          color: AppTheme.getBorder(context),
                          width: AppTheme.borderWidthThin,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            onPressed: _decrementPlayers,
                            icon: const Icon(Icons.remove_circle_outline),
                            color:
                                playerCount > 4
                                    ? AppTheme.primaryTeal
                                    : AppTheme.getTextSecondary(context),
                            iconSize: 32,
                          ),
                          Text(
                            '$playerCount Players',
                            style: AppTheme.titleText.copyWith(
                              fontSize: AppTheme.fontSizeLarge,
                            ),
                          ),
                          IconButton(
                            onPressed: _incrementPlayers,
                            icon: const Icon(Icons.add_circle_outline),
                            color:
                                playerCount < 7
                                    ? AppTheme.primaryTeal
                                    : AppTheme.getTextSecondary(context),
                            iconSize: 32,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingLarge),
                    const Text('Player Names', style: AppTheme.labelText),
                    const SizedBox(height: AppTheme.spacingSmall),
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: controllers.length,
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppTheme.spacingSmall,
                          ),
                          child: TextField(
                            controller: controllers[index],
                            decoration: AppTheme.inputDecorationThemed(
                              context,
                              hint: 'Player ${index + 1}',
                            ),
                            style: TextStyle(
                              color: AppTheme.getTextPrimary(context),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: AppTheme.spacingLarge),
                    const Text('Game Format', style: AppTheme.labelText),
                    const SizedBox(height: AppTheme.spacingSmall),
                    // Game Format dropdown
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
                      child: DropdownButton<GameFormat>(
                        value: selectedGameFormat,
                        isExpanded: true,
                        underline: const SizedBox(),
                        dropdownColor: AppTheme.getCard(context),
                        style: TextStyle(
                          color: AppTheme.getTextPrimary(context),
                        ),
                        items:
                            GameFormat.values.map((format) {
                              return DropdownMenuItem(
                                value: format,
                                child: Text(
                                  getGameFormatDisplayName(format),
                                  style: TextStyle(
                                    color: AppTheme.getTextPrimary(context),
                                  ),
                                ),
                              );
                            }).toList(),
                        onChanged: (value) {
                          setState(() {
                            selectedGameFormat = value!;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingLarge),
                    // Dynamic Generation Toggle (Beta)
                    Card(
                      color: AppTheme.getCard(context),
                      margin: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppTheme.borderRadiusSmall,
                        ),
                        side: BorderSide(
                          color: AppTheme.primaryTeal.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: Column(children: [


                        ],
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    // Allow guests to edit checkbox
                    Card(
                      color: AppTheme.getCard(context),
                      margin: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppTheme.borderRadiusSmall,
                        ),
                        side: BorderSide(
                          color: AppTheme.primaryTeal.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: CheckboxListTile(
                        title: Text(
                          'Automatically reorder sets for optimal balance',
                          style: TextStyle(
                            color: AppTheme.getTextPrimary(context),
                          ),
                          overflow: TextOverflow.visible,
                          softWrap: true,
                        ),
                        value: autoSortSets,
                        onChanged: (value) {
                          setState(() {
                            autoSortSets = value ?? true;
                          });
                        },
                        activeColor: AppTheme.primaryTeal,
                        checkColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    // Online tournament container - only for Pro/Admin users
                    if (context.watch<ProProvider>().canCreateOnlineTournament)
                      Card(
                        color: AppTheme.getCard(context),
                        margin: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppTheme.borderRadiusSmall,
                          ),
                          side: BorderSide(
                            color: AppTheme.primaryTeal.withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            CheckboxListTile(
                              title: Text(
                                'Create as online tournament',
                                style: TextStyle(
                                  color: AppTheme.getTextPrimary(context),
                                ),
                                overflow: TextOverflow.visible,
                                softWrap: true,
                              ),
                              subtitle: const Text(
                                'Enable sharing with game code and real-time sync',
                                style: AppTheme.smallText,
                                overflow: TextOverflow.visible,
                                softWrap: true,
                              ),
                              value: createOnline,
                              onChanged: (value) {
                                setState(() {
                                  createOnline = value ?? false;
                                });
                              },
                              activeColor: AppTheme.primaryTeal,
                              checkColor: Colors.white,
                            ),

                            // Access Mode Selection (conditional - only for online)
                            if (createOnline) ...[
                              // Divider line
                              Container(
                                height: 1,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                color: AppTheme.getBorder(
                                  context,
                                ).withOpacity(0.3),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Editor Password (Optional)',
                                      style: AppTheme.titleText,
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      'Leave empty: Everyone joins as editor\nSet password: Guests need password to edit, otherwise they join as viewer',
                                      style: AppTheme.smallText,
                                    ),
                                    const SizedBox(height: 12),
                                    TextField(
                                      controller: _editorPasswordController,
                                      decoration: const InputDecoration(
                                        labelText: 'Password',
                                        hintText:
                                            'Optional - for editor access',
                                        border: OutlineInputBorder(),
                                        prefixIcon: Icon(Icons.lock_outline),
                                      ),
                                      obscureText: true,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    const SizedBox(height: AppTheme.spacingLarge),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => Navigator.pop(context),
                            style: AppTheme.secondaryButton(),
                            child: const Text('Back'),
                          ),
                        ),
                        const SizedBox(width: AppTheme.spacingMedium),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed:
                                widget.tournamentType == TournamentType.mixer
                                    ? _startTournament
                                    : () {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Team Tournament coming soon!',
                                          ),
                                          backgroundColor:
                                              AppTheme.warningAmber,
                                          duration: Duration(seconds: 2),
                                        ),
                                      );
                                    },
                            style: AppTheme.primaryButton(),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                widget.tournamentType == TournamentType.mixer
                                    ? 'Start Tournament'
                                    : 'Coming Soon',
                              ),
                            ),
                          ),
                        ),
                      ],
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
}
