import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_theme.dart';
import 'tournament_screen.dart';
import 'history_screen.dart';
import 'continue_tournament_screen.dart';

void main() {
  runApp(const PadelManagerApp());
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
  int? id;
  List<String> servingHistoryOrder; // Order players served (for tiebreaker)

  TournamentState({
    this.players = const [],
    this.schedule = const [],
    this.currentSetIndex = -1,
    this.isTournamentActive = false,
    this.id,
    this.servingHistoryOrder = const [],
  });

  Map<String, dynamic> toJson() => {
        'players': players.map((p) => p.toJson()).toList(),
        'schedule': schedule.map((s) => s.toJson()).toList(),
        'currentSetIndex': currentSetIndex,
        'isTournamentActive': isTournamentActive,
        'id': id,
        'servingHistoryOrder': servingHistoryOrder,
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
        id: json['id'],
        servingHistoryOrder: json['servingHistoryOrder'] != null
            ? List<String>.from(json['servingHistoryOrder'])
            : [],
      );
}

class TournamentHistory {
  int date; // Start date/time
  int? endDate; // End date/time (null if not finished)
  List<Player> players;
  List<PadelMatch> schedule; // Store full match history

  TournamentHistory({
    required this.date,
    this.endDate,
    required this.players,
    required this.schedule,
  });

  Map<String, dynamic> toJson() => {
        'date': date,
        'endDate': endDate,
        'players': players.map((p) => p.toJson()).toList(),
        'schedule': schedule.map((m) => m.toJson()).toList(),
      };

  factory TournamentHistory.fromJson(Map<String, dynamic> json) =>
      TournamentHistory(
        date: json['date'],
        endDate: json['endDate'],
        players: (json['players'] as List)
            .map((p) => Player.fromJson(p))
            .toList(),
        schedule: json['schedule'] != null
            ? (json['schedule'] as List)
                .map((m) => PadelMatch.fromJson(m))
                .toList()
            : [], // Backward compatibility for old history entries
      );
}

class PadelManagerApp extends StatelessWidget {
  const PadelManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Padel Manager',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme(),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool hasSavedTournament = false;

  @override
  void initState() {
    super.initState();
    _checkSavedTournament();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Re-check when returning to this screen
    _checkSavedTournament();
  }

  Future<void> _checkSavedTournament() async {
    final prefs = await SharedPreferences.getInstance();
    final historyStr = prefs.getString('padelTournamentsHistory');
    
    // Show continue button if there's any tournament history
    setState(() {
      hasSavedTournament = historyStr != null && historyStr.isNotEmpty;
    });
  }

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
                  const Text('Padel Manager', style: AppTheme.heroText),
                  const SizedBox(height: AppTheme.spacingXLarge),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const SetupScreen()),
                      ).then((_) => _checkSavedTournament()),
                      style: AppTheme.primaryButton(),
                      child: const Text('Start New Tournament'),
                    ),
                  ),
                  if (hasSavedTournament) ...[
                    const SizedBox(height: AppTheme.spacingMedium),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const ContinueTournamentScreen()),
                        ).then((_) => _checkSavedTournament()),
                        style: AppTheme.secondaryButton(),
                        child: const Text('Continue Tournament'),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppTheme.spacingMedium),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const HistoryScreen()),
                      ),
                      style: AppTheme.secondaryButton(),
                      child: const Text('View History'),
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
    // Use entered names, or fallback to "Player X" if empty
    final playerNames = controllers
        .asMap()
        .entries
        .map((entry) {
          final text = entry.value.text.trim();
          return text.isNotEmpty ? text : 'Player ${entry.key + 1}';
        })
        .toList();

    if (playerNames.length < 4 || playerNames.length > 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tournament requires 4-6 players!')),
      );
      return;
    }

    final state = _generateTournament(playerNames);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('padelTournamentState', jsonEncode(state.toJson()));

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const TournamentScreen()),
      );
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
