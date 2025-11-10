import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_theme.dart';
import 'main.dart';
import 'services/tournament_firebase_service.dart';
import 'services/firebase_service.dart';
import 'tournament_screen.dart';
import 'player_stats_screen.dart';

/// Live tournament screen with real-time updates from Firestore
class LiveTournamentScreen extends StatefulWidget {
  final String gameCode;

  const LiveTournamentScreen({
    super.key,
    required this.gameCode,
  });

  @override
  State<LiveTournamentScreen> createState() => _LiveTournamentScreenState();
}

class _LiveTournamentScreenState extends State<LiveTournamentScreen> {
  final TournamentFirebaseService _tournamentService = TournamentFirebaseService();
  final FirebaseService _firebaseService = FirebaseService();
  
  TournamentState? state;
  bool isLoading = true;
  String? errorMessage;
  
  // Permission flags
  bool canEdit = false;
  String? creatorId;
  bool allowEditsByJoiners = false;

  @override
  void initState() {
    super.initState();
    // Real-time listener will be set up in build method
  }

  @override
  Widget build(BuildContext context) {
    // Use StreamBuilder for real-time updates
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _tournamentService.listenToTournament(widget.gameCode),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Tournament')),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: AppTheme.errorRed),
                  const SizedBox(height: AppTheme.spacingMedium),
                  Text('Error: ${snapshot.error}'),
                ],
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          return Scaffold(
            appBar: AppBar(title: const Text('Tournament')),
            body: const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.search_off, size: 64, color: AppTheme.textSecondary),
                  SizedBox(height: AppTheme.spacingMedium),
                  Text('Tournament not found'),
                ],
              ),
            ),
          );
        }

        // Parse tournament data
        final doc = snapshot.data!;
        final data = doc.data()!;
        
        creatorId = data['creatorId'] as String?;
        allowEditsByJoiners = data['allowEditsByJoiners'] as bool? ?? false;
        
        // Check permissions
        canEdit = _tournamentService.canEdit(
          creatorId: creatorId ?? '',
          allowEditsByJoiners: allowEditsByJoiners,
          isJoiner: true, // This is always a joiner screen
        );

        // Parse tournament state
        final tournamentData = data['tournamentData'] as Map<String, dynamic>?;
        if (tournamentData != null) {
          state = TournamentState.fromJson(tournamentData);
          state!.gameCode = widget.gameCode; // Ensure game code is set
        }

        if (state == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Tournament')),
            body: const Center(child: Text('Invalid tournament data')),
          );
        }

        // If user can edit, redirect to regular TournamentScreen (full functionality)
        if (canEdit) {
          return _buildEditableRedirect();
        }

        // Otherwise, show view-only version
        return _buildViewOnlyTournament();
      },
    );
  }

  /// Redirect to regular TournamentScreen when user can edit
  Widget _buildEditableRedirect() {
    // Use FutureBuilder to ensure state is saved before showing TournamentScreen
    return FutureBuilder(
      future: _saveToLocal(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        
        // Use TournamentScreen for full editing experience
        return TournamentScreen(key: ValueKey(widget.gameCode));
      },
    );
  }

  Future<void> _saveToLocal() async {
    if (state == null) return;
    
    try {
      // Determine user role
      final role = canEdit 
          ? (creatorId == _firebaseService.currentUserId ? 'Admin' : 'Editor')
          : 'Viewer';
      state!.userRole = role;
      
      final prefs = await SharedPreferences.getInstance();
      
      // Save existing active tournament to history before replacing it
      final existingStateStr = prefs.getString('padelTournamentState');
      if (existingStateStr != null) {
        try {
          print('📦 Found existing tournament, saving to history before joining new one...');
          final existingJson = jsonDecode(existingStateStr);
          final existingTournament = TournamentState.fromJson(existingJson);
          
          // Load existing history
          final historyStr = prefs.getString('padelTournamentsHistory');
          List<Map<String, dynamic>> history = [];
          if (historyStr != null) {
            final historyJson = jsonDecode(historyStr) as List;
            history = historyJson.map((h) => h as Map<String, dynamic>).toList();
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
      
      // Save new joined tournament as active
      await prefs.setString('padelTournamentState', jsonEncode(state!.toJson()));
    } catch (e) {
      print('Error saving to local: $e');
    }
  }

  Future<void> _saveToHistory() async {
    if (state == null) return;
    
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Determine user role
      final role = canEdit 
          ? (creatorId == _firebaseService.currentUserId ? 'Admin' : 'Editor')
          : 'Viewer';
      state!.userRole = role;
      
      // Load existing history
      final historyStr = prefs.getString('padelTournamentsHistory');
      List<Map<String, dynamic>> history = [];
      if (historyStr != null) {
        final historyJson = jsonDecode(historyStr) as List;
        history = historyJson.map((h) => h as Map<String, dynamic>).toList();
      }
      
      // Check if this tournament already exists in history (by gameCode)
      final existingIndex = history.indexWhere((h) => h['gameCode'] == state!.gameCode);
      
      if (existingIndex != -1) {
        // Update existing entry
        history[existingIndex] = state!.toJson();
      } else {
        // Add new entry
        history.add(state!.toJson());
      }
      
      await prefs.setString('padelTournamentsHistory', jsonEncode(history));
      print('✅ Saved joined tournament to history with role: $role');
    } catch (e) {
      print('Error saving to history: $e');
    }
  }

  @override
  void dispose() {
    // Save to history when leaving
    _saveToHistory();
    super.dispose();
  }

  void _showGameCodeDialog(BuildContext context) {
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
                widget.gameCode,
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
      ),
    );
  }

  void _showRankings() {
    if (state == null) return;
    
    // Calculate wins for each player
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

  Map<String, int> _calculateServingCounts() {
    final Map<String, int> servingCounts = {};
    
    if (state == null) return servingCounts;
    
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

  Widget _buildStatusChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spacingSmall,
        vertical: AppTheme.spacingXSmall,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
        border: Border.all(color: color, width: 1),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildViewOnlyMatchCard(PadelMatch match, int index) {
    Color cardColor;
    Color? borderColor;
    Widget? statusWidget;

    switch (match.status) {
      case 'done':
        cardColor = AppTheme.successGreen.withOpacity(0.15);
        borderColor = AppTheme.successGreen;
        statusWidget = _buildStatusChip(
          '${match.winner == 1 ? 'TEAM 1 WON' : 'TEAM 2 WON'} (${match.gamesCount} games)',
          AppTheme.successGreen,
        );
        break;

      case 'current':
        cardColor = AppTheme.surfaceDark;
        borderColor = AppTheme.warningAmber;
        statusWidget = _buildStatusChip('NOW PLAYING', AppTheme.warningAmber);
        break;

      case 'skipped':
        cardColor = AppTheme.surfaceDark.withOpacity(0.5);
        borderColor = AppTheme.borderGray;
        statusWidget = _buildStatusChip('SKIPPED', AppTheme.textSecondary);
        break;

      default: // upcoming
        cardColor = AppTheme.surfaceDark;
        borderColor = AppTheme.borderGray;
        statusWidget = null;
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
                    match.setName ?? 'Set ${match.originalIndex + 1}',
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
          ],
        ),
      ),
    );
  }

  /// Build view-only tournament screen (no action buttons)
  Widget _buildViewOnlyTournament() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tournament (View Only)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => _showGameCodeDialog(context),
            tooltip: 'Share game code',
          ),
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Icon(Icons.visibility, color: AppTheme.textSecondary),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            child: Column(
              children: [
                Text(
                  '${state!.players.length} Players · ${state!.schedule.length} Total Sets',
                  style: AppTheme.bodyTextSecondary,
                ),
                const SizedBox(height: AppTheme.spacingSmall),
                // Permission indicator
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spacingSmall,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.textSecondary.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.visibility, size: 16, color: AppTheme.textSecondary),
                      SizedBox(width: 4),
                      Text(
                        'View Only - Updates automatically',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(AppTheme.spacingMedium),
              itemCount: state!.schedule.length,
              itemBuilder: (context, index) {
                return _buildViewOnlyMatchCard(state!.schedule[index], index);
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showRankings,
        backgroundColor: AppTheme.primaryTeal,
        child: const Icon(Icons.leaderboard),
      ),
    );
  }
}
