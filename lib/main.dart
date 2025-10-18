import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'app_theme.dart';
import 'theme_provider.dart';
import 'tournament_screen.dart';
import 'join_tournament_screen.dart';
import 'continue_tournament_screen.dart';
import 'services/firebase_service.dart';
import 'services/tournament_firebase_service.dart';

void main() async {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase in background (non-blocking)
  // If Firebase fails, app will work in offline-only mode
  _initializeFirebaseInBackground();
  
  // Initialize theme provider
  final themeProvider = ThemeProvider();
  await themeProvider.loadTheme();
  
  runApp(
    ChangeNotifierProvider.value(
      value: themeProvider,
      child: const PadelManagerApp(),
    ),
  );
}

/// Initialize Firebase in background without blocking app startup
void _initializeFirebaseInBackground() async {
  try {
    await FirebaseService().initialize().timeout(
      const Duration(seconds: 10),
      onTimeout: () {
        print('Firebase initialization timed out - continuing in offline mode');
      },
    );
    print('Firebase initialized successfully');
  } catch (e) {
    print('Firebase initialization failed: $e');
    print('App will work in offline-only mode');
    // App continues to work without Firebase
  }
}

// Models
class Player {
  String name;
  int wins;

  Player({required this.name, this.wins = 0});

  Map<String, dynamic> toJson() => {
    'name': name,
    'wins': wins,
  };
  
  factory Player.fromJson(Map<String, dynamic> json) => Player(
    name: json['name'],
    wins: json['wins'] ?? 0,
  );
}

class PadelMatch {
  List<String> team1;
  List<String> team2;
  String? sittingOut; // Comma-separated list of sitting out players
  String status; // 'upcoming', 'current', 'done', 'skipped'
  int? winner; // 1 or 2
  int gamesCount; // Number of games played (2 or 3)
  List<String>? servingOrder; // Order of serving for this match
  bool isEditing;
  int originalIndex; // Maintain original set number

  PadelMatch({
    required this.team1,
    required this.team2,
    this.sittingOut,
    this.status = 'upcoming',
    this.winner,
    this.gamesCount = 2,
    this.servingOrder,
    this.isEditing = false,
    this.originalIndex = 0,
  });

  Map<String, dynamic> toJson() => {
        'team1': team1,
        'team2': team2,
        'sittingOut': sittingOut,
        'status': status,
        'winner': winner,
        'gamesCount': gamesCount,
        'servingOrder': servingOrder,
        'isEditing': isEditing,
        'originalIndex': originalIndex,
      };

  factory PadelMatch.fromJson(Map<String, dynamic> json) => PadelMatch(
        team1: List<String>.from(json['team1']),
        team2: List<String>.from(json['team2']),
        sittingOut: json['sittingOut'],
        status: json['status'] ?? 'upcoming',
        winner: json['winner'],
        gamesCount: json['gamesCount'] ?? 2,
        servingOrder: json['servingOrder'] != null 
            ? List<String>.from(json['servingOrder'])
            : null,
        isEditing: json['isEditing'] ?? false,
        originalIndex: json['originalIndex'] ?? 0,
      );
}

class TournamentState {
  List<Player> players;
  List<PadelMatch> schedule;
  int currentSetIndex;
  bool isTournamentActive;
  bool isFinished; // True if tournament was ended by user
  int? id;
  List<String> servingHistoryOrder; // Order players served (for tiebreaker)
  String? gameCode; // Firebase game code for sharing
  bool? allowEditsByJoiners; // Whether others can edit (null for offline tournaments)
  String? userRole; // User's role: 'Admin', 'Editor', or 'Viewer'

  TournamentState({
    this.players = const [],
    this.schedule = const [],
    this.currentSetIndex = -1,
    this.isTournamentActive = false,
    this.isFinished = false,
    this.id,
    this.servingHistoryOrder = const [],
    this.gameCode,
    this.allowEditsByJoiners,
    this.userRole,
  });

  Map<String, dynamic> toJson() => {
        'players': players.map((p) => p.toJson()).toList(),
        'schedule': schedule.map((s) => s.toJson()).toList(),
        'currentSetIndex': currentSetIndex,
        'isTournamentActive': isTournamentActive,
        'isFinished': isFinished,
        'id': id,
        'servingHistoryOrder': servingHistoryOrder,
        'gameCode': gameCode,
        'allowEditsByJoiners': allowEditsByJoiners,
        'userRole': userRole,
      };

  factory TournamentState.fromJson(Map<String, dynamic> json) =>
      TournamentState(
        players: (json['players'] as List)
            .map((p) => Player.fromJson(p))
            .toList(),
        schedule: (json['schedule'] as List)
            .map((s) => PadelMatch.fromJson(s))
            .toList(),
        currentSetIndex: json['currentSetIndex'] ?? -1,
        isTournamentActive: json['isTournamentActive'] ?? false,
        isFinished: json['isFinished'] ?? false,
        id: json['id'],
        servingHistoryOrder: json['servingHistoryOrder'] != null
            ? List<String>.from(json['servingHistoryOrder'])
            : [],
        gameCode: json['gameCode'],
        allowEditsByJoiners: json['allowEditsByJoiners'],
        userRole: json['userRole'],
      );
}

class PadelManagerApp extends StatelessWidget {
  const PadelManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        final config = themeProvider.currentTheme;
        
        return MaterialApp(
          title: 'Padel Manager',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            brightness: config.palette.isDark ? Brightness.dark : Brightness.light,
            primaryColor: config.palette.primaryColor,
            scaffoldBackgroundColor: config.palette.backgroundDark,
            cardColor: config.palette.cardDark,
            colorScheme: ColorScheme(
              brightness: config.palette.isDark ? Brightness.dark : Brightness.light,
              primary: config.palette.primaryColor,
              onPrimary: Colors.white,
              secondary: config.palette.secondaryColor,
              onSecondary: Colors.white,
              error: config.palette.errorRed,
              onError: Colors.white,
              surface: config.palette.surfaceDark,
              onSurface: config.palette.textPrimary,
            ),
            appBarTheme: AppBarTheme(
              backgroundColor: config.palette.surfaceDark,
              elevation: 0,
              titleTextStyle: TextStyle(
                color: config.palette.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              iconTheme: IconThemeData(color: config.palette.textPrimary),
            ),
            textTheme: TextTheme(
              bodyLarge: TextStyle(color: config.palette.textPrimary),
              bodyMedium: TextStyle(color: config.palette.textPrimary),
              titleLarge: TextStyle(color: config.palette.textPrimary),
            ),
          ),
          home: const HomeScreen(),
        );
      },
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 500),
          padding: const EdgeInsets.all(AppTheme.spacingMedium),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.spacingXLarge),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Padel Manager',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacingXLarge),
                  SizedBox(
                    width: double.infinity,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppTheme.primaryTeal, Color(0xFF00BFA5)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primaryTeal.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const SetupScreen()),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
                          ),
                        ),
                        icon: const Icon(Icons.add_circle_outline, size: 24, color: Colors.white),
                        label: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Start New Tournament',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacingMedium),
                  SizedBox(
                    width: double.infinity,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF7B1FA2), Color(0xFF9C27B0)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF7B1FA2).withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const JoinTournamentScreen()),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
                          ),
                        ),
                        icon: const Icon(Icons.group_add, size: 24, color: Colors.white),
                        label: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Join Tournament',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacingMedium),
                  SizedBox(
                    width: double.infinity,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFF6F00), Color(0xFFFF8F00)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFF6F00).withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const ContinueTournamentScreen()),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
                          ),
                        ),
                        icon: const Icon(Icons.history, size: 24, color: Colors.white),
                        label: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Tournament History',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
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
}

// Setup Screen
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  int playerCount = 4;
  List<TextEditingController> controllers = [];
  bool allowEditsByJoiners = true; // Default: Allow others to edit (collaborative mode)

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
    if (playerCount < 6) {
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
    try {
      print('🎾 Starting tournament creation...');
      
      // Use entered names, or fallback to "Player X" if empty
      final playerNames = controllers
          .asMap()
          .entries
          .map((entry) {
            final text = entry.value.text.trim();
            return text.isNotEmpty ? text : 'Player ${entry.key + 1}';
          })
          .toList();

      print('👥 Players: $playerNames');

      if (playerNames.length < 4 || playerNames.length > 6) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tournament requires 4-6 players!')),
        );
        return;
      }

      print('📋 Generating tournament...');
      final state = _generateTournament(playerNames);
      print('✅ Tournament generated with ${state.schedule.length} matches');
      
      // Save locally first
      print('💾 Saving tournament locally...');
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('padelTournamentState', jsonEncode(state.toJson()));
      print('✅ Tournament saved locally');

      // Create tournament in Firebase and get game code (only if Firebase is available)
      if (FirebaseService().isInitialized) {
        print('🔥 Firebase available - creating online tournament...');
        try {
          final tournamentService = TournamentFirebaseService();
          final gameCode = await tournamentService.createTournament(
            tournamentData: state,
            allowEditsByJoiners: allowEditsByJoiners,
          );
          
          // Store game code, edit permissions, and role in state
          state.gameCode = gameCode;
          state.allowEditsByJoiners = allowEditsByJoiners;
          state.userRole = 'Admin'; // Creator is always Admin
          await prefs.setString('padelTournamentState', jsonEncode(state.toJson()));
          
          print('✅ Tournament created with game code: $gameCode');
          
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Tournament created! Code: $gameCode'),
                backgroundColor: AppTheme.successGreen,
              ),
            );
          }
        } catch (e) {
          print('❌ Error creating Firebase tournament: $e');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Tournament created locally (offline mode)'),
                backgroundColor: AppTheme.warningAmber,
              ),
            );
          }
        }
      } else {
        print('📱 Firebase not available - tournament is local-only');
        state.userRole = 'Admin'; // Offline tournaments: user is Admin
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Tournament created (offline mode)'),
              backgroundColor: AppTheme.warningAmber,
            ),
          );
        }
      }

      print('🚀 Navigating to tournament screen...');
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const TournamentScreen()),
        );
      }
      print('✅ Navigation complete');
    } catch (e, stackTrace) {
      print('💥 CRITICAL ERROR in _startTournament: $e');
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
    }
  }

  TournamentState _generate5PlayerTournament(List<String> playerNames) {
    final players = playerNames.map((name) => Player(name: name)).toList();
    
    // For 5 players: 15 total matches with fair rotational schedule
    // Each player sits out exactly 3 times
    // Rotation pattern: Alice, Bob, Carol, Dave, Eve (repeats 3 times)
    
    final p = playerNames; // Shorthand: p[0]=Alice, p[1]=Bob, p[2]=Carol, p[3]=Dave, p[4]=Eve
    
    // Fair rotational schedule - each player sits in order, cycling 3 times
    final matchups = [
      // Game 1 (Alice sits): (Bob & Carol) vs. (Dave & Eve)
      {'team1': [p[1], p[2]], 'team2': [p[3], p[4]], 'sitting': p[0]},
      // Game 2 (Bob sits): (Alice & Dave) vs. (Carol & Eve)
      {'team1': [p[0], p[3]], 'team2': [p[2], p[4]], 'sitting': p[1]},
      // Game 3 (Carol sits): (Alice & Eve) vs. (Bob & Dave)
      {'team1': [p[0], p[4]], 'team2': [p[1], p[3]], 'sitting': p[2]},
      // Game 4 (Dave sits): (Alice & Bob) vs. (Carol & Eve)
      {'team1': [p[0], p[1]], 'team2': [p[2], p[4]], 'sitting': p[3]},
      // Game 5 (Eve sits): (Alice & Carol) vs. (Bob & Dave)
      {'team1': [p[0], p[2]], 'team2': [p[1], p[3]], 'sitting': p[4]},
      
      // Game 6 (Alice sits): (Bob & Eve) vs. (Carol & Dave)
      {'team1': [p[1], p[4]], 'team2': [p[2], p[3]], 'sitting': p[0]},
      // Game 7 (Bob sits): (Alice & Carol) vs. (Dave & Eve)
      {'team1': [p[0], p[2]], 'team2': [p[3], p[4]], 'sitting': p[1]},
      // Game 8 (Carol sits): (Alice & Dave) vs. (Bob & Eve)
      {'team1': [p[0], p[3]], 'team2': [p[1], p[4]], 'sitting': p[2]},
      // Game 9 (Dave sits): (Alice & Eve) vs. (Bob & Carol)
      {'team1': [p[0], p[4]], 'team2': [p[1], p[2]], 'sitting': p[3]},
      // Game 10 (Eve sits): (Alice & Bob) vs. (Carol & Dave)
      {'team1': [p[0], p[1]], 'team2': [p[2], p[3]], 'sitting': p[4]},
      
      // Game 11 (Alice sits): (Bob & Dave) vs. (Carol & Eve)
      {'team1': [p[1], p[3]], 'team2': [p[2], p[4]], 'sitting': p[0]},
      // Game 12 (Bob sits): (Alice & Eve) vs. (Carol & Dave)
      {'team1': [p[0], p[4]], 'team2': [p[2], p[3]], 'sitting': p[1]},
      // Game 13 (Carol sits): (Alice & Bob) vs. (Dave & Eve)
      {'team1': [p[0], p[1]], 'team2': [p[3], p[4]], 'sitting': p[2]},
      // Game 14 (Dave sits): (Alice & Carol) vs. (Bob & Eve)
      {'team1': [p[0], p[2]], 'team2': [p[1], p[4]], 'sitting': p[3]},
      // Game 15 (Eve sits): (Alice & Dave) vs. (Bob & Carol)
      {'team1': [p[0], p[3]], 'team2': [p[1], p[2]], 'sitting': p[4]},
    ];
    
    final schedule = <PadelMatch>[];
    for (var i = 0; i < matchups.length; i++) {
      final match = matchups[i];
      schedule.add(PadelMatch(
        team1: List<String>.from(match['team1'] as List),
        team2: List<String>.from(match['team2'] as List),
        sittingOut: match['sitting'] as String,
        originalIndex: i,
      ));
    }
    
    // Set first match as current
    if (schedule.isNotEmpty) {
      schedule[0].status = 'current';
    }
    
    return TournamentState(
      players: players,
      schedule: schedule,
      currentSetIndex: 0,
      isTournamentActive: true,
      id: DateTime.now().millisecondsSinceEpoch,
      servingHistoryOrder: List<String>.from(playerNames),
    );
  }

  TournamentState _generate6PlayerTournament(List<String> playerNames) {
    final players = playerNames.map((name) => Player(name: name)).toList();
    
    // For 6 players: 45 total matches with fair rotational schedule
    // Each player sits out exactly 15 times (2 players sit per game)
    
    final p = playerNames; // p[0]=Alice, p[1]=Bob, p[2]=Carol, p[3]=Dave, p[4]=Eve, p[5]=Frank
    
    // Fair rotational schedule - 45 games
    final matchups = [
      // Games 1-15
      {'team1': [p[1], p[2]], 'team2': [p[3], p[4]], 'sitting': '${p[0]}, ${p[5]}'},
      {'team1': [p[0], p[2]], 'team2': [p[3], p[5]], 'sitting': '${p[1]}, ${p[4]}'},
      {'team1': [p[0], p[1]], 'team2': [p[4], p[5]], 'sitting': '${p[2]}, ${p[3]}'},
      {'team1': [p[1], p[2]], 'team2': [p[3], p[5]], 'sitting': '${p[0]}, ${p[4]}'},
      {'team1': [p[0], p[1]], 'team2': [p[2], p[4]], 'sitting': '${p[5]}, ${p[3]}'},
      {'team1': [p[0], p[3]], 'team2': [p[4], p[5]], 'sitting': '${p[1]}, ${p[2]}'},
      {'team1': [p[1], p[2]], 'team2': [p[4], p[5]], 'sitting': '${p[0]}, ${p[3]}'},
      {'team1': [p[0], p[1]], 'team2': [p[3], p[5]], 'sitting': '${p[4]}, ${p[2]}'},
      {'team1': [p[0], p[2]], 'team2': [p[3], p[4]], 'sitting': '${p[5]}, ${p[1]}'},
      {'team1': [p[1], p[3]], 'team2': [p[4], p[5]], 'sitting': '${p[0]}, ${p[2]}'},
      {'team1': [p[0], p[2]], 'team2': [p[4], p[5]], 'sitting': '${p[3]}, ${p[1]}'},
      {'team1': [p[0], p[1]], 'team2': [p[2], p[3]], 'sitting': '${p[4]}, ${p[5]}'},
      {'team1': [p[2], p[3]], 'team2': [p[4], p[5]], 'sitting': '${p[0]}, ${p[1]}'},
      {'team1': [p[0], p[1]], 'team2': [p[3], p[4]], 'sitting': '${p[2]}, ${p[5]}'},
      {'team1': [p[0], p[1]], 'team2': [p[2], p[5]], 'sitting': '${p[3]}, ${p[4]}'},
      
      // Games 16-30
      {'team1': [p[1], p[3]], 'team2': [p[2], p[4]], 'sitting': '${p[0]}, ${p[5]}'},
      {'team1': [p[0], p[3]], 'team2': [p[2], p[5]], 'sitting': '${p[1]}, ${p[4]}'},
      {'team1': [p[0], p[4]], 'team2': [p[1], p[5]], 'sitting': '${p[2]}, ${p[3]}'},
      {'team1': [p[1], p[3]], 'team2': [p[2], p[5]], 'sitting': '${p[0]}, ${p[4]}'},
      {'team1': [p[0], p[2]], 'team2': [p[1], p[4]], 'sitting': '${p[5]}, ${p[3]}'},
      {'team1': [p[0], p[4]], 'team2': [p[3], p[5]], 'sitting': '${p[1]}, ${p[2]}'},
      {'team1': [p[1], p[4]], 'team2': [p[2], p[5]], 'sitting': '${p[0]}, ${p[3]}'},
      {'team1': [p[0], p[3]], 'team2': [p[1], p[5]], 'sitting': '${p[4]}, ${p[2]}'},
      {'team1': [p[0], p[3]], 'team2': [p[2], p[4]], 'sitting': '${p[5]}, ${p[1]}'},
      {'team1': [p[1], p[4]], 'team2': [p[3], p[5]], 'sitting': '${p[0]}, ${p[2]}'},
      {'team1': [p[0], p[4]], 'team2': [p[2], p[5]], 'sitting': '${p[3]}, ${p[1]}'},
      {'team1': [p[0], p[2]], 'team2': [p[1], p[3]], 'sitting': '${p[4]}, ${p[5]}'},
      {'team1': [p[2], p[4]], 'team2': [p[3], p[5]], 'sitting': '${p[0]}, ${p[1]}'},
      {'team1': [p[0], p[3]], 'team2': [p[1], p[4]], 'sitting': '${p[2]}, ${p[5]}'},
      {'team1': [p[0], p[2]], 'team2': [p[1], p[5]], 'sitting': '${p[3]}, ${p[4]}'},
      
      // Games 31-45
      {'team1': [p[1], p[4]], 'team2': [p[2], p[3]], 'sitting': '${p[0]}, ${p[5]}'},
      {'team1': [p[0], p[5]], 'team2': [p[2], p[3]], 'sitting': '${p[1]}, ${p[4]}'},
      {'team1': [p[0], p[5]], 'team2': [p[1], p[4]], 'sitting': '${p[2]}, ${p[3]}'},
      {'team1': [p[1], p[5]], 'team2': [p[2], p[3]], 'sitting': '${p[0]}, ${p[4]}'},
      {'team1': [p[0], p[4]], 'team2': [p[1], p[2]], 'sitting': '${p[5]}, ${p[3]}'},
      {'team1': [p[0], p[5]], 'team2': [p[3], p[4]], 'sitting': '${p[1]}, ${p[2]}'},
      {'team1': [p[1], p[5]], 'team2': [p[2], p[4]], 'sitting': '${p[0]}, ${p[3]}'},
      {'team1': [p[0], p[5]], 'team2': [p[1], p[3]], 'sitting': '${p[4]}, ${p[2]}'},
      {'team1': [p[0], p[4]], 'team2': [p[2], p[3]], 'sitting': '${p[5]}, ${p[1]}'},
      {'team1': [p[1], p[5]], 'team2': [p[3], p[4]], 'sitting': '${p[0]}, ${p[2]}'},
      {'team1': [p[0], p[5]], 'team2': [p[2], p[4]], 'sitting': '${p[3]}, ${p[1]}'},
      {'team1': [p[0], p[3]], 'team2': [p[1], p[2]], 'sitting': '${p[4]}, ${p[5]}'},
      {'team1': [p[2], p[5]], 'team2': [p[3], p[4]], 'sitting': '${p[0]}, ${p[1]}'},
      {'team1': [p[0], p[4]], 'team2': [p[1], p[3]], 'sitting': '${p[2]}, ${p[5]}'},
      {'team1': [p[0], p[5]], 'team2': [p[1], p[2]], 'sitting': '${p[3]}, ${p[4]}'},
    ];
    
    final schedule = <PadelMatch>[];
    for (var i = 0; i < matchups.length; i++) {
      final match = matchups[i];
      schedule.add(PadelMatch(
        team1: List<String>.from(match['team1'] as List),
        team2: List<String>.from(match['team2'] as List),
        sittingOut: match['sitting'] as String,
        originalIndex: i,
      ));
    }
    
    // Set first match as current
    if (schedule.isNotEmpty) {
      schedule[0].status = 'current';
    }
    
    return TournamentState(
      players: players,
      schedule: schedule,
      currentSetIndex: 0,
      isTournamentActive: true,
      id: DateTime.now().millisecondsSinceEpoch,
      servingHistoryOrder: List<String>.from(playerNames),
    );
  }

  TournamentState _generateTournament(List<String> playerNames) {
    // Special handling for 5 and 6 players
    if (playerNames.length == 5) {
      return _generate5PlayerTournament(playerNames);
    }
    if (playerNames.length == 6) {
      return _generate6PlayerTournament(playerNames);
    }
    
    final players = playerNames.map((name) => Player(name: name)).toList();
    
    // Generate all combinations of 4 players
    final fourPlayerGroups = _getCombinations(playerNames, 4);
    final allPossibleSets = <Map<String, dynamic>>[];

    for (var group in fourPlayerGroups) {
      allPossibleSets.add({
        'team1': [group[0], group[1]],
        'team2': [group[2], group[3]],
        'playersInSet': {...group}
      });
      allPossibleSets.add({
        'team1': [group[0], group[2]],
        'team2': [group[1], group[3]],
        'playersInSet': {...group}
      });
      allPossibleSets.add({
        'team1': [group[0], group[3]],
        'team2': [group[1], group[2]],
        'playersInSet': {...group}
      });
    }

    // Add sitting out players for each set
    for (var set in allPossibleSets) {
      final playersInSet = set['playersInSet'] as Set<String>;
      final sittingOutList = playerNames.where((p) => !playersInSet.contains(p)).toList();
      set['sittingOut'] = sittingOutList.isEmpty ? '' : sittingOutList.join(', ');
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

    final schedule = balancedSchedule
        .asMap()
        .entries
        .map((entry) => PadelMatch(
              team1: List<String>.from(entry.value['team1']),
              team2: List<String>.from(entry.value['team2']),
              sittingOut: entry.value['sittingOut'] as String?,
              originalIndex: entry.key,
            ))
        .toList();

    // Set first match as current
    if (schedule.isNotEmpty) {
      schedule[0].status = 'current';
    }

    return TournamentState(
      players: players,
      schedule: schedule,
      currentSetIndex: 0,
      isTournamentActive: true,
      id: DateTime.now().millisecondsSinceEpoch,
      servingHistoryOrder: List<String>.from(playerNames),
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('New Tournament'),
      ),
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
                    const Text(
                      'Number of Players',
                      style: AppTheme.labelText,
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingMedium,
                        vertical: AppTheme.spacingSmall,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceDark,
                        borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                        border: Border.all(
                          color: AppTheme.borderGray,
                          width: AppTheme.borderWidthThin,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            onPressed: _decrementPlayers,
                            icon: const Icon(Icons.remove_circle_outline),
                            color: playerCount > 4 ? AppTheme.primaryTeal : AppTheme.textSecondary,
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
                            color: playerCount < 6 ? AppTheme.primaryTeal : AppTheme.textSecondary,
                            iconSize: 32,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingLarge),
                    const Text(
                      'Player Names',
                      style: AppTheme.labelText,
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: controllers.length,
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppTheme.spacingSmall),
                          child: TextField(
                            controller: controllers[index],
                            decoration: AppTheme.inputDecoration(
                              hint: 'Player ${index + 1}',
                            ),
                            style: AppTheme.bodyText,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: AppTheme.spacingLarge),
                    // Allow others to edit checkbox
                    CheckboxListTile(
                      title: const Text(
                        'Allow other players to edit this tournament',
                        style: AppTheme.bodyText,
                      ),
                      subtitle: const Text(
                        'Anyone with the game code can make changes',
                        style: AppTheme.smallText,
                      ),
                      value: allowEditsByJoiners,
                      onChanged: (value) {
                        setState(() {
                          allowEditsByJoiners = value ?? false;
                        });
                      },
                      activeColor: AppTheme.primaryTeal,
                      checkColor: AppTheme.backgroundDark,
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
                            onPressed: _startTournament,
                            style: AppTheme.primaryButton(),
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('Start Tournament'),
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
