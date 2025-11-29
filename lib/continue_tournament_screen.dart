import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'main.dart';
import 'app_theme.dart';
import 'live_tournament_screen.dart';
import 'widgets/empty_state.dart';
import 'tournament_screen.dart';
import 'services/team_tournament_storage.dart';
import 'models/team_tournament_models.dart';
import 'screens/team_tournament_screen.dart';
import 'screens/live_team_tournament_screen.dart';

// Unified tournament wrapper to handle both mixer and team tournaments
class UnifiedTournament {
  final String type; // 'mixer' or 'team'
  final dynamic tournament; // TournamentState or TeamTournamentState
  final dynamic id; // int or String depending on type
  final DateTime? createdAt;
  final String? gameCode;
  final String? userRole;
  final bool isFinished;
  final String displayName;
  final int playerCount;
  final int totalMatches;
  final int completedMatches;
  final String? winnerName; // Winner team/player name for completed tournaments
  final DateTime? completedAt; // When tournament was completed

  UnifiedTournament({
    required this.type,
    required this.tournament,
    this.id,
    this.createdAt,
    this.gameCode,
    this.userRole,
    required this.isFinished,
    required this.displayName,
    required this.playerCount,
    required this.totalMatches,
    required this.completedMatches,
    this.winnerName,
    this.completedAt,
  });

  factory UnifiedTournament.fromMixer(TournamentState mixer) {
    final completedMatches =
        mixer.schedule
            .where((m) => m.status == 'done' || m.status == 'skipped')
            .length;

    return UnifiedTournament(
      type: 'mixer',
      tournament: mixer,
      id: mixer.id,
      createdAt:
          mixer.id != null
              ? DateTime.fromMillisecondsSinceEpoch(mixer.id!)
              : null,
      gameCode: mixer.gameCode,
      userRole: mixer.userRole,
      isFinished: mixer.isFinished,
      displayName: 'Mixer Tournament',
      playerCount: mixer.players.length,
      totalMatches: mixer.schedule.length,
      completedMatches: completedMatches,
    );
  }

  factory UnifiedTournament.fromTeam(TeamTournamentState team) {
    // Count total and completed matches
    int totalMatches = 0;
    int completedMatches = 0;

    // Count from rounds (round robin)
    for (var round in team.rounds ?? <Round>[]) {
      totalMatches = totalMatches + round.matches.length;
      completedMatches =
          completedMatches +
          round.matches.where((m) => m.status == MatchStatus.completed).length;
    }

    // Count from stages (knockout)
    for (var stage in team.stages ?? <Stage>[]) {
      totalMatches = totalMatches + stage.matches.length;
      completedMatches =
          completedMatches +
          stage.matches.where((m) => m.status == MatchStatus.completed).length;
    }

    // Count from groups (group stage)
    for (var group in team.groups ?? <Group>[]) {
      for (var round in group.rounds) {
        totalMatches = totalMatches + round.matches.length;
        completedMatches =
            completedMatches +
            round.matches
                .where((m) => m.status == MatchStatus.completed)
                .length;
      }
    }

    // Use tournamentStatus enum for completion check
    final isFinished = team.tournamentStatus.isCompleted;

    // Get winner name if tournament is completed
    String? winnerName;
    if (isFinished && team.winner != null) {
      winnerName = team.winner!.teamName;
    }

    return UnifiedTournament(
      type: 'team',
      tournament: team,
      id: team.tournamentId,
      createdAt: team.createdAt,
      gameCode: team.tournamentCode,
      userRole: team.userRole,
      isFinished: isFinished,
      displayName: team.tournamentName,
      playerCount: team.teams.length * 2, // 2 players per team
      totalMatches: totalMatches,
      completedMatches: completedMatches,
      winnerName: winnerName,
      completedAt: team.completedAt,
    );
  }
}

class ContinueTournamentScreen extends StatefulWidget {
  const ContinueTournamentScreen({super.key});

  @override
  State<ContinueTournamentScreen> createState() =>
      _ContinueTournamentScreenState();
}

class _ContinueTournamentScreenState extends State<ContinueTournamentScreen> {
  List<UnifiedTournament> allTournaments = [];
  List<UnifiedTournament> filteredTournaments = [];
  Set<dynamic> favoriteTournamentIds =
      {}; // Changed to dynamic to support both int and String
  bool isLoading = true;
  String searchQuery = '';
  String filterStatus = 'all'; // all, active, finished, mixer, team

  @override
  void initState() {
    super.initState();
    _loadFavorites();
    _loadAllTournaments();
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final favoritesStr = prefs.getString('favoriteTournaments');
    if (favoritesStr != null) {
      try {
        final favoritesList = jsonDecode(favoritesStr) as List;
        setState(() {
          favoriteTournamentIds = Set<int>.from(favoritesList);
        });
      } catch (e) {
        if (kDebugMode) print('Error loading favorites: $e');
      }
    }
  }

  Future<void> _toggleFavorite(int tournamentId) async {
    setState(() {
      if (favoriteTournamentIds.contains(tournamentId)) {
        favoriteTournamentIds.remove(tournamentId);
      } else {
        favoriteTournamentIds.add(tournamentId);
      }
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'favoriteTournaments',
      jsonEncode(favoriteTournamentIds.toList()),
    );

    _applyFilters();
  }

  Future<void> _loadAllTournaments() async {
    final List<UnifiedTournament> tournaments = [];
    final prefs = await SharedPreferences.getInstance();

    // Load mixer tournaments
    // Load active mixer tournament
    final activeStateStr = prefs.getString('padelTournamentState');
    if (activeStateStr != null) {
      try {
        final activeTournament = TournamentState.fromJson(
          jsonDecode(activeStateStr),
        );

        // Save active tournament to history if it has an ID (to preserve role)
        if (activeTournament.id != null) {
          final historyStr = prefs.getString('padelTournamentsHistory');
          List<Map<String, dynamic>> history = [];
          if (historyStr != null) {
            final historyJson = jsonDecode(historyStr) as List;
            history =
                historyJson.map((h) => h as Map<String, dynamic>).toList();
          }

          // Check if this tournament already exists in history (by ID)
          final existingIndex = history.indexWhere((h) {
            try {
              final t = TournamentState.fromJson(h);
              return t.id == activeTournament.id;
            } catch (e) {
              return false;
            }
          });

          if (existingIndex != -1) {
            // Update existing entry (preserves role changes)
            history[existingIndex] = activeTournament.toJson();
            if (kDebugMode) {
              print(
                '✅ Updated active tournament in history with role: ${activeTournament.userRole}',
              );
            }
          } else {
            // Add new entry
            history.add(activeTournament.toJson());
            if (kDebugMode) {
              print(
                '✅ Added active tournament to history with role: ${activeTournament.userRole}',
              );
            }
          }

          await prefs.setString('padelTournamentsHistory', jsonEncode(history));
        }

        tournaments.add(UnifiedTournament.fromMixer(activeTournament));
      } catch (e) {
        if (kDebugMode) print('Error loading active mixer tournament: $e');
      }
    }

    // Load mixer history tournaments
    final historyStr = prefs.getString('padelTournamentsHistory');
    if (historyStr != null) {
      try {
        final historyJson = jsonDecode(historyStr) as List;
        for (var item in historyJson) {
          final tournament = TournamentState.fromJson(item);
          tournaments.add(UnifiedTournament.fromMixer(tournament));
        }
      } catch (e) {
        if (kDebugMode) print('Error loading mixer tournament history: $e');
      }
    }

    // Load team tournaments
    try {
      final teamStorage = TeamTournamentStorage();

      // Load active team tournament
      final activeTeam = await teamStorage.loadActiveTournament();
      if (kDebugMode) {
        print(
          '🔍 Active team tournament: ${activeTeam != null ? activeTeam.tournamentName : "None"}',
        );
      }

      if (activeTeam != null) {
        // Save active team tournament to history (to ensure it appears in list)
        await teamStorage.saveToHistory(activeTeam);
        if (kDebugMode) {
          print(
            '✅ Saved active team tournament to history: ${activeTeam.tournamentName}',
          );
        }
        tournaments.add(UnifiedTournament.fromTeam(activeTeam));
      }

      // Load team tournament history
      final teamHistory = await teamStorage.loadHistory();
      if (kDebugMode)
        print('📋 Loaded ${teamHistory.length} team tournaments from history');

      for (var team in teamHistory) {
        if (kDebugMode)
          print('  - ${team.tournamentName} (ID: ${team.tournamentId})');
        tournaments.add(UnifiedTournament.fromTeam(team));
      }
    } catch (e) {
      if (kDebugMode) print('❌ Error loading team tournaments: $e');
    }

    // Remove duplicates based on tournament ID and type
    final Map<String, UnifiedTournament> uniqueTournaments = {};
    int fallbackIndex = 0;
    for (var tournament in tournaments) {
      String key;
      if (tournament.id != null) {
        key = '${tournament.type}_${tournament.id}';
      } else if (tournament.gameCode != null) {
        // Use game code as fallback key for online tournaments without ID
        key = '${tournament.type}_code_${tournament.gameCode}';
      } else {
        // Use display name + created date as fallback for offline tournaments
        key =
            '${tournament.type}_${tournament.displayName}_${tournament.createdAt?.millisecondsSinceEpoch ?? fallbackIndex++}';
      }
      // Keep the most recent version (last one wins)
      uniqueTournaments[key] = tournament;
    }

    final List<UnifiedTournament> deduplicatedTournaments =
        uniqueTournaments.values.toList();

    if (kDebugMode) {
      print(
        '📊 Total tournaments after deduplication: ${deduplicatedTournaments.length}',
      );
      for (var t in deduplicatedTournaments) {
        print('  - [${t.type}] ${t.displayName} (ID: ${t.id})');
      }
    }

    setState(() {
      allTournaments = deduplicatedTournaments;
      isLoading = false;
    });

    _applyFilters();
  }

  void _applyFilters() {
    List<UnifiedTournament> filtered = List.from(allTournaments);

    // Apply search filter
    if (searchQuery.isNotEmpty) {
      filtered =
          filtered.where((unified) {
            final query = searchQuery.toLowerCase();

            // Search in display name
            if (unified.displayName.toLowerCase().contains(query)) {
              return true;
            }

            // Search in game code
            final gameCode = unified.gameCode?.toLowerCase() ?? '';
            if (gameCode.contains(query)) {
              return true;
            }

            // For mixer tournaments, search in player names
            if (unified.type == 'mixer') {
              final tournament = unified.tournament as TournamentState;
              final playerNames = tournament.players
                  .map((p) => p.name.toLowerCase())
                  .join(' ');
              if (playerNames.contains(query)) {
                return true;
              }
            }

            // For team tournaments, search in team names
            if (unified.type == 'team') {
              final tournament = unified.tournament as TeamTournamentState;
              final teamNames = tournament.teams
                  .map((t) => t.teamName.toLowerCase())
                  .join(' ');
              if (teamNames.contains(query)) {
                return true;
              }
            }

            return false;
          }).toList();
    }

    // Apply status filter
    if (filterStatus == 'active') {
      filtered = filtered.where((t) => !t.isFinished).toList();
    } else if (filterStatus == 'finished') {
      filtered = filtered.where((t) => t.isFinished).toList();
    } else if (filterStatus == 'favorites') {
      filtered =
          filtered
              .where(
                (t) => t.id != null && favoriteTournamentIds.contains(t.id!),
              )
              .toList();
    } else if (filterStatus == 'online') {
      filtered = filtered.where((t) => t.gameCode != null).toList();
    } else if (filterStatus == 'offline') {
      filtered = filtered.where((t) => t.gameCode == null).toList();
    } else if (filterStatus == 'mixer') {
      filtered = filtered.where((t) => t.type == 'mixer').toList();
    } else if (filterStatus == 'team') {
      filtered = filtered.where((t) => t.type == 'team').toList();
    }

    // Sort by date (newest first)
    filtered.sort((a, b) {
      final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });

    setState(() {
      filteredTournaments = filtered;
    });
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'Admin':
        return AppTheme.successGreen;
      case 'Editor':
        return AppTheme.infoBlue;
      case 'Viewer':
        return const Color(0xFF9E9E9E); // Lighter gray for better visibility
      default:
        return const Color(0xFF9E9E9E);
    }
  }

  IconData _getRoleIcon(String role) {
    switch (role) {
      case 'Admin':
        return Icons.admin_panel_settings;
      case 'Editor':
        return Icons.edit;
      case 'Viewer':
        return Icons.visibility;
      default:
        return Icons.person;
    }
  }

  Future<void> _continueTournament(UnifiedTournament unifiedTournament) async {
    if (unifiedTournament.type == 'mixer') {
      // Handle mixer tournament
      final tournament = unifiedTournament.tournament as TournamentState;

      // Save this specific tournament as the active one
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'padelTournamentState',
        jsonEncode(tournament.toJson()),
      );

      // If tournament has game code, navigate to LiveTournamentScreen (same as Join)
      if (tournament.gameCode != null) {
        // 🔥 FIX: Look up user's role from userRoles map instead of using tournament.userRole
        final currentUserId = FirebaseAuth.instance.currentUser?.uid;
        String? userRoleToPass;

        if (currentUserId != null &&
            tournament.userRoles.containsKey(currentUserId)) {
          // User's role is in the map - use it!
          userRoleToPass = tournament.userRoles[currentUserId];
          if (kDebugMode) {
            print(
              '✅ Found user role in userRoles map: $userRoleToPass for user $currentUserId',
            );
          }
        } else if (tournament.userRole != null) {
          // Fallback to tournament.userRole (for backward compatibility)
          userRoleToPass = tournament.userRole;
          if (kDebugMode)
            print('⚠️ Using fallback tournament.userRole: $userRoleToPass');
        }

        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder:
                  (context) => LiveTournamentScreen(
                    gameCode: tournament.gameCode!,
                    userRole:
                        userRoleToPass, // Pass the correct role from userRoles map
                    isRejoining: true, // Indicate this is a rejoin from history
                  ),
            ),
          );
        }
      } else {
        // Offline tournament: Navigate to regular TournamentScreen
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const TournamentScreen()),
          );
        }
      }
    } else {
      // Handle team tournament
      final tournament = unifiedTournament.tournament as TeamTournamentState;

      // Save as active team tournament
      await TeamTournamentStorage().saveActiveTournament(tournament);

      if (tournament.tournamentCode != null) {
        // Online team tournament
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder:
                  (context) => LiveTeamTournamentScreen(
                    tournamentCode: tournament.tournamentCode!,
                    userRole: tournament.userRole ?? 'Viewer',
                    isCreator: tournament.userRole == 'Admin',
                    isRejoining: true, // Indicate this is a rejoin from history
                  ),
            ),
          );
        }
      } else {
        // Offline team tournament
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder:
                  (context) => TeamTournamentScreen(
                    tournament: tournament,
                    isOffline: true,
                    userRole: tournament.userRole ?? 'Admin',
                  ),
            ),
          );
        }
      }
    }
  }

  Future<void> _showDeleteHistoryDialog() async {
    await showDialog(
      context: context,
      builder:
          (context) => _DeleteFilterDialog(
            allTournaments: allTournaments,
            favoriteTournamentIds: favoriteTournamentIds,
            onDelete: () {
              _loadAllTournaments();
            },
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Tournament History'),
            if (!isLoading)
              Text(
                '${filteredTournaments.length} of ${allTournaments.length} tournaments',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.normal,
                ),
              ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'delete_history') {
                _showDeleteHistoryDialog();
              }
            },
            itemBuilder:
                (context) => [
                  const PopupMenuItem(
                    value: 'delete_history',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, color: AppTheme.errorRed),
                        SizedBox(width: 8),
                        Text('Delete History'),
                      ],
                    ),
                  ),
                ],
          ),
        ],
      ),
      body:
          isLoading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                children: [
                  // Search and Filter Bar
                  Container(
                    padding: const EdgeInsets.all(AppTheme.spacingMedium),
                    color: AppTheme.surfaceDark,
                    child: Column(
                      children: [
                        // Search bar
                        TextField(
                          decoration: AppTheme.inputDecoration(
                            hint: 'Search by player name or code...',
                          ).copyWith(
                            prefixIcon: const Icon(
                              Icons.search,
                              color: AppTheme.primaryTeal,
                            ),
                            suffixIcon:
                                searchQuery.isNotEmpty
                                    ? IconButton(
                                      icon: const Icon(Icons.clear),
                                      onPressed: () {
                                        setState(() {
                                          searchQuery = '';
                                        });
                                        _applyFilters();
                                      },
                                    )
                                    : null,
                          ),
                          style: AppTheme.bodyText,
                          onChanged: (value) {
                            setState(() {
                              searchQuery = value;
                            });
                            _applyFilters();
                          },
                        ),
                        const SizedBox(height: AppTheme.spacingSmall),
                        // Filter chips
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _buildFilterChip('All', 'all'),
                              _buildFilterChip('Active', 'active'),
                              _buildFilterChip('Finished', 'finished'),
                              _buildFilterChip('Mixer', 'mixer'),
                              _buildFilterChip('Team', 'team'),
                              _buildFilterChip('Online', 'online'),
                              _buildFilterChip('Offline', 'offline'),
                              _buildFilterChip('Favorites', 'favorites'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Tournament list
                  Expanded(
                    child:
                        allTournaments.isEmpty
                            ? const Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.sports_tennis,
                                    size: 64,
                                    color: AppTheme.textSecondary,
                                  ),
                                  SizedBox(height: AppTheme.spacingMedium),
                                  Text(
                                    'No tournaments found.',
                                    style: AppTheme.bodyTextSecondary,
                                  ),
                                  SizedBox(height: AppTheme.spacingSmall),
                                  Text(
                                    'Start a new tournament to get started!',
                                    style: AppTheme.smallText,
                                  ),
                                ],
                              ),
                            )
                            : filteredTournaments.isEmpty
                            ? EmptyState(
                              icon: Icons.filter_list_off,
                              title: 'No Matches Found',
                              message:
                                  'No tournaments match your current filters.',
                              actionLabel: 'Clear Filters',
                              onAction: () {
                                setState(() {
                                  searchQuery = '';
                                  filterStatus = 'all';
                                });
                                _applyFilters();
                              },
                            )
                            : ListView.builder(
                              padding: const EdgeInsets.all(
                                AppTheme.spacingMedium,
                              ),
                              itemCount: filteredTournaments.length,
                              itemBuilder: (context, index) {
                                final tournament = filteredTournaments[index];
                                final isActive = !tournament.isFinished;
                                return _buildTournamentCard(
                                  tournament,
                                  isActive,
                                );
                              },
                            ),
                  ),
                ],
              ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = filterStatus == value;
    return Padding(
      padding: const EdgeInsets.only(right: AppTheme.spacingSmall),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            filterStatus = value;
          });
          _applyFilters();
        },
        selectedColor: AppTheme.primaryTeal,
        checkmarkColor: Colors.white,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : AppTheme.textLight,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }

  Widget _buildTournamentCard(UnifiedTournament unified, bool isActive) {
    final isFavorite =
        unified.id != null && favoriteTournamentIds.contains(unified.id!);

    // Use unified tournament data
    final completedMatches = unified.completedMatches;
    final totalMatches = unified.totalMatches;
    final progress =
        totalMatches > 0 ? (completedMatches / totalMatches * 100) : 0;

    // Format date
    final date = unified.createdAt ?? DateTime.now();
    final formattedDate = DateFormat('MMM d, yyyy').format(date);
    final formattedTime = DateFormat('HH:mm').format(date);

    return GestureDetector(
      onLongPress: () => _showTournamentOptions(unified),
      child: Container(
        margin: const EdgeInsets.only(bottom: AppTheme.spacingMedium),
        decoration: AppTheme.cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with date/time and status badge
            Padding(
              padding: const EdgeInsets.all(AppTheme.spacingMedium),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            // Type badge
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    unified.type == 'mixer'
                                        ? AppTheme.primaryTeal
                                        : AppTheme.infoBlue,
                                borderRadius: BorderRadius.circular(
                                  AppTheme.borderRadiusSmall,
                                ),
                              ),
                              child: Text(
                                unified.type == 'mixer' ? 'MIXER' : 'TEAM',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                formattedDate,
                                style: AppTheme.bodyText.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color:
                                      isActive
                                          ? AppTheme.successGreen
                                          : AppTheme.primaryTeal,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    isActive
                                        ? AppTheme.successGreen
                                        : Colors.grey,
                                borderRadius: BorderRadius.circular(
                                  AppTheme.borderRadiusSmall,
                                ),
                              ),
                              child: Text(
                                isActive ? 'ACTIVE' : 'FINISHED',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        // Winner display for completed tournaments
                        if (unified.isFinished &&
                            unified.winnerName != null) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  const Color(0xFFFFD700).withOpacity(0.2),
                                  const Color(0xFFFFD700).withOpacity(0.05),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(
                                AppTheme.borderRadiusSmall,
                              ),
                              border: Border.all(
                                color: const Color(0xFFFFD700).withOpacity(0.5),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  '🏆',
                                  style: TextStyle(fontSize: 12),
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    unified.winnerName!,
                                    style: const TextStyle(
                                      color: Color(0xFFFFD700),
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 2),
                        Text(
                          formattedTime,
                          style: AppTheme.smallText.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        if (unified.gameCode != null) ...[
                          Text(
                            'Code: ${unified.gameCode}',
                            style: AppTheme.bodyTextSecondary.copyWith(
                              color: AppTheme.primaryTeal,
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(
                                unified.type == 'mixer' &&
                                        (unified.tournament as TournamentState)
                                                .allowEditsByJoiners ==
                                            true
                                    ? Icons.edit
                                    : Icons.visibility,
                                size: 12,
                                color: AppTheme.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  unified.type == 'mixer' &&
                                          (unified.tournament
                                                      as TournamentState)
                                                  .allowEditsByJoiners ==
                                              true
                                      ? 'Open Edit Access'
                                      : 'View Only',
                                  style: AppTheme.smallText.copyWith(
                                    color: AppTheme.textSecondary,
                                    fontSize: 10,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ] else ...[
                          Row(
                            children: [
                              const Icon(
                                Icons.cloud_off,
                                size: 12,
                                color: AppTheme.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Offline Tournament',
                                  style: AppTheme.smallText.copyWith(
                                    color: AppTheme.textSecondary,
                                    fontSize: 10,
                                    fontStyle: FontStyle.italic,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  // Right side - Star and info
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Favorite button with minimal padding
                      GestureDetector(
                        onTap:
                            unified.id != null
                                ? () => _toggleFavorite(unified.id!)
                                : null,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            isFavorite ? Icons.star : Icons.star_border,
                            color:
                                isFavorite
                                    ? Colors.amber
                                    : AppTheme.textSecondary,
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.cardDark,
                          borderRadius: BorderRadius.circular(
                            AppTheme.borderRadiusSmall,
                          ),
                        ),
                        child: Text(
                          unified.type == 'mixer'
                              ? '${unified.playerCount} Players'
                              : '${unified.playerCount ~/ 2} Teams',
                          style: AppTheme.smallText.copyWith(fontSize: 11),
                        ),
                      ),
                      if (unified.userRole != null) ...[
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _getRoleColor(unified.userRole!),
                            borderRadius: BorderRadius.circular(
                              AppTheme.borderRadiusSmall,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _getRoleIcon(unified.userRole!),
                                size: 10,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                unified.userRole!,
                                style: AppTheme.smallText.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            // Progress bar
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingMedium,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          'Progress: $completedMatches/$totalMatches matches',
                          style: AppTheme.smallText.copyWith(fontSize: 11),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${progress.toStringAsFixed(0)}%',
                        style: AppTheme.smallText.copyWith(
                          color: AppTheme.primaryTeal,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.spacingXSmall),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(
                      AppTheme.borderRadiusSmall,
                    ),
                    child: LinearProgressIndicator(
                      value: progress / 100,
                      backgroundColor: AppTheme.cardDark,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        progress == 100
                            ? AppTheme.successGreen
                            : AppTheme.primaryTeal,
                      ),
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppTheme.spacingMedium),

            // Top 3 players
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingMedium,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Current Rankings:',
                    style: AppTheme.labelText.copyWith(fontSize: 12),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppTheme.spacingSmall),
                  ...(() {
                    if (unified.type == 'mixer') {
                      // Show player rankings for mixer tournaments
                      final tournament = unified.tournament as TournamentState;
                      // Sort players by wins (descending)
                      final sortedPlayers = List<Player>.from(
                        tournament.players,
                      )..sort((a, b) => b.wins.compareTo(a.wins));
                      return sortedPlayers.take(3).toList().asMap().entries.map(
                        (entry) {
                          final index = entry.key;
                          final player = entry.value;

                          IconData? medalIcon;
                          Color medalColor = Colors.grey;

                          if (index == 0) {
                            medalIcon = Icons.emoji_events;
                            medalColor = const Color(0xFFFFD700); // Gold
                          } else if (index == 1) {
                            medalIcon = Icons.emoji_events;
                            medalColor = const Color(0xFFC0C0C0); // Silver
                          } else if (index == 2) {
                            medalIcon = Icons.emoji_events;
                            medalColor = const Color(0xFFCD7F32); // Bronze
                          }

                          return Container(
                            margin: const EdgeInsets.only(
                              bottom: AppTheme.spacingXSmall,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppTheme.spacingSmall,
                              vertical: AppTheme.spacingXSmall,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.cardDark,
                              borderRadius: BorderRadius.circular(
                                AppTheme.borderRadiusSmall,
                              ),
                            ),
                            child: Row(
                              children: [
                                if (medalIcon != null)
                                  Icon(medalIcon, color: medalColor, size: 16)
                                else
                                  SizedBox(
                                    width: 18,
                                    child: Text(
                                      '${index + 1}.',
                                      style: AppTheme.smallText.copyWith(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    player.name,
                                    style: AppTheme.smallText.copyWith(
                                      fontSize: 11,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${player.wins} wins',
                                  style: AppTheme.smallText.copyWith(
                                    color: AppTheme.primaryTeal,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    } else {
                      // Show team names for team tournaments
                      final tournament =
                          unified.tournament as TeamTournamentState;
                      return tournament.teams
                          .take(3)
                          .toList()
                          .asMap()
                          .entries
                          .map((entry) {
                            final index = entry.key;
                            final team = entry.value;

                            IconData? medalIcon;
                            Color medalColor = Colors.grey;

                            if (index == 0) {
                              medalIcon = Icons.emoji_events;
                              medalColor = const Color(0xFFFFD700); // Gold
                            } else if (index == 1) {
                              medalIcon = Icons.emoji_events;
                              medalColor = const Color(0xFFC0C0C0); // Silver
                            } else if (index == 2) {
                              medalIcon = Icons.emoji_events;
                              medalColor = const Color(0xFFCD7F32); // Bronze
                            }

                            return Container(
                              margin: const EdgeInsets.only(
                                bottom: AppTheme.spacingXSmall,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppTheme.spacingSmall,
                                vertical: AppTheme.spacingXSmall,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.cardDark,
                                borderRadius: BorderRadius.circular(
                                  AppTheme.borderRadiusSmall,
                                ),
                              ),
                              child: Row(
                                children: [
                                  if (medalIcon != null)
                                    Icon(medalIcon, color: medalColor, size: 16)
                                  else
                                    SizedBox(
                                      width: 18,
                                      child: Text(
                                        '${index + 1}.',
                                        style: AppTheme.smallText.copyWith(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      team.teamName,
                                      style: AppTheme.smallText.copyWith(
                                        fontSize: 11,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          });
                    }
                  })().toList(),
                ],
              ),
            ),

            const SizedBox(height: AppTheme.spacingMedium),

            // Continue button
            Padding(
              padding: const EdgeInsets.all(AppTheme.spacingMedium),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _continueTournament(unified),
                  style: AppTheme.primaryButton(),
                  icon: const Icon(Icons.play_arrow),
                  label: Text(
                    progress == 100
                        ? 'View Tournament'
                        : (isActive ? 'Continue' : 'View'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showTournamentOptions(UnifiedTournament unified) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppTheme.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder:
          (context) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: AppTheme.spacingSmall),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.textSecondary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: AppTheme.spacingMedium),
                ListTile(
                  leading: const Icon(
                    Icons.play_arrow,
                    color: AppTheme.primaryTeal,
                  ),
                  title: const Text('Continue/View Tournament'),
                  onTap: () => Navigator.pop(context, 'continue'),
                ),
                ListTile(
                  leading: Icon(
                    favoriteTournamentIds.contains(unified.id)
                        ? Icons.star
                        : Icons.star_border,
                    color: Colors.amber,
                  ),
                  title: Text(
                    favoriteTournamentIds.contains(unified.id)
                        ? 'Remove from Favorites'
                        : 'Add to Favorites',
                  ),
                  onTap: () => Navigator.pop(context, 'favorite'),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline,
                    color: AppTheme.errorRed,
                  ),
                  title: const Text('Delete Tournament'),
                  onTap: () => Navigator.pop(context, 'delete'),
                ),
                const SizedBox(height: AppTheme.spacingSmall),
              ],
            ),
          ),
    );

    if (result == 'continue') {
      await _continueTournament(unified);
    } else if (result == 'favorite' && unified.id != null) {
      await _toggleFavorite(unified.id!);
    } else if (result == 'delete') {
      await _deleteSingleTournament(unified);
    }
  }

  Future<void> _deleteSingleTournament(UnifiedTournament unified) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.surfaceDark,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
            ),
            title: const Text('Delete Tournament?', style: AppTheme.titleText),
            content: Text(
              'Are you sure you want to delete this tournament? This action cannot be undone.',
              style: AppTheme.bodyText,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: AppTheme.dangerButton(),
                child: const Text('Delete'),
              ),
            ],
          ),
    );

    if (confirm != true) return;

    final prefs = await SharedPreferences.getInstance();

    if (unified.type == 'mixer') {
      // Delete mixer tournament
      final tournament = unified.tournament as TournamentState;

      // Check if it's the active tournament
      final activeStr = prefs.getString('padelTournamentState');
      if (activeStr != null) {
        try {
          final activeJson = jsonDecode(activeStr);
          final activeTournament = TournamentState.fromJson(activeJson);
          if (activeTournament.id == tournament.id) {
            await prefs.remove('padelTournamentState');
          }
        } catch (e) {
          if (kDebugMode) print('Error checking active tournament: $e');
        }
      }

      // Remove from history
      final historyStr = prefs.getString('padelTournamentsHistory');
      if (historyStr != null) {
        try {
          final historyJson = jsonDecode(historyStr) as List;
          final updatedHistory =
              historyJson.where((item) {
                final t = TournamentState.fromJson(item);
                return t.id != tournament.id;
              }).toList();

          if (updatedHistory.isEmpty) {
            await prefs.remove('padelTournamentsHistory');
          } else {
            await prefs.setString(
              'padelTournamentsHistory',
              jsonEncode(updatedHistory),
            );
          }
        } catch (e) {
          if (kDebugMode) print('Error removing from history: $e');
        }
      }
    } else {
      // Delete team tournament
      final tournament = unified.tournament as TeamTournamentState;
      final teamStorage = TeamTournamentStorage();

      // Check if it's the active tournament
      final activeTournament = await teamStorage.loadActiveTournament();
      if (activeTournament != null &&
          activeTournament.tournamentId == tournament.tournamentId) {
        await teamStorage.clearActiveTournament();
      }

      // Remove from history
      await teamStorage.deleteFromHistory(tournament.tournamentId!);
    }

    // Remove from favorites
    if (unified.id != null) {
      favoriteTournamentIds.remove(unified.id!);
      await prefs.setString(
        'favoriteTournaments',
        jsonEncode(favoriteTournamentIds.toList()),
      );
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tournament deleted'),
          backgroundColor: AppTheme.successGreen,
        ),
      );
    }

    // Reload tournaments
    await _loadAllTournaments();
  }
}

// Advanced Delete Filter Dialog
class _DeleteFilterDialog extends StatefulWidget {
  final List<UnifiedTournament> allTournaments;
  final Set<dynamic> favoriteTournamentIds;
  final VoidCallback onDelete;

  const _DeleteFilterDialog({
    required this.allTournaments,
    required this.favoriteTournamentIds,
    required this.onDelete,
  });

  @override
  State<_DeleteFilterDialog> createState() => _DeleteFilterDialogState();
}

class _DeleteFilterDialogState extends State<_DeleteFilterDialog> {
  bool selectAll = false;
  bool filterActive = false;
  bool filterFinished = false;
  bool filterOnline = false;
  bool filterOffline = false;
  bool keepFavorites = true; // Default: true (protect favorites)

  List<TournamentState> get filteredTournaments {
    List<TournamentState> filtered = List.from(widget.allTournaments);

    // If Select All is checked, show all
    if (selectAll) {
      // Apply favorite filter if enabled
      if (keepFavorites) {
        filtered =
            filtered
                .where(
                  (t) =>
                      t.id == null ||
                      !widget.favoriteTournamentIds.contains(t.id!),
                )
                .toList();
      }
      return filtered;
    }

    // If no filters selected, show none
    if (!filterActive && !filterFinished && !filterOnline && !filterOffline) {
      return [];
    }

    // Apply selected filters
    List<TournamentState> result = [];

    for (var tournament in filtered) {
      bool matches = false;

      // Check status filters
      if (filterActive && !tournament.isFinished) matches = true;
      if (filterFinished && tournament.isFinished) matches = true;

      // Check online/offline filters
      if (filterOnline && tournament.gameCode != null) matches = true;
      if (filterOffline && tournament.gameCode == null) matches = true;

      // If tournament matches any filter, include it
      if (matches) {
        // Check if we should keep favorites
        if (keepFavorites &&
            tournament.id != null &&
            widget.favoriteTournamentIds.contains(tournament.id!)) {
          continue; // Skip favorites
        }
        result.add(tournament);
      }
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    final toDelete = filteredTournaments;

    return AlertDialog(
      backgroundColor: AppTheme.cardDark,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
      ),
      title: const Row(
        children: [
          Icon(Icons.delete_outline, color: AppTheme.errorRed),
          SizedBox(width: 8),
          Flexible(
            child: Text(
              'Delete Tournaments',
              style: AppTheme.titleText,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select filters to delete tournaments:',
              style: AppTheme.bodyText,
            ),
            const SizedBox(height: AppTheme.spacingMedium),

            // Select All checkbox
            CheckboxListTile(
              title: const Text('Select All', style: AppTheme.bodyText),
              value: selectAll,
              onChanged: (value) {
                setState(() {
                  selectAll = value ?? false;
                  if (selectAll) {
                    // Uncheck individual filters when Select All is checked
                    filterActive = false;
                    filterFinished = false;
                    filterOnline = false;
                    filterOffline = false;
                  }
                });
              },
              activeColor: AppTheme.primaryTeal,
              dense: true,
              contentPadding: EdgeInsets.zero,
            ),

            const Divider(height: 16),

            // Filter checkboxes
            CheckboxListTile(
              title: const Text('Active Tournaments', style: AppTheme.bodyText),
              value: filterActive,
              onChanged: (value) {
                setState(() {
                  filterActive = value ?? false;
                  if (filterActive) selectAll = false;
                });
              },
              activeColor: AppTheme.primaryTeal,
              dense: true,
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              title: const Text(
                'Finished Tournaments',
                style: AppTheme.bodyText,
              ),
              value: filterFinished,
              onChanged: (value) {
                setState(() {
                  filterFinished = value ?? false;
                  if (filterFinished) selectAll = false;
                });
              },
              activeColor: AppTheme.primaryTeal,
              dense: true,
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              title: const Text('Online Tournaments', style: AppTheme.bodyText),
              value: filterOnline,
              onChanged: (value) {
                setState(() {
                  filterOnline = value ?? false;
                  if (filterOnline) selectAll = false;
                });
              },
              activeColor: AppTheme.primaryTeal,
              dense: true,
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              title: const Text(
                'Offline Tournaments',
                style: AppTheme.bodyText,
              ),
              value: filterOffline,
              onChanged: (value) {
                setState(() {
                  filterOffline = value ?? false;
                  if (filterOffline) selectAll = false;
                });
              },
              activeColor: AppTheme.primaryTeal,
              dense: true,
              contentPadding: EdgeInsets.zero,
            ),

            const Divider(height: 24),

            // Keep favorites toggle
            SwitchListTile(
              title: const Text('Keep Favorites', style: AppTheme.bodyText),
              subtitle: const Text(
                'Protect starred tournaments from deletion',
                style: AppTheme.smallText,
              ),
              value: keepFavorites,
              onChanged: (value) {
                setState(() {
                  keepFavorites = value;
                });
              },
              activeColor: AppTheme.primaryTeal,
              dense: true,
              contentPadding: EdgeInsets.zero,
            ),

            const SizedBox(height: AppTheme.spacingMedium),

            // Preview count - responsive single line (centered)
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color:
                      toDelete.isEmpty
                          ? AppTheme.successGreen.withOpacity(0.2)
                          : AppTheme.errorRed.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(
                    AppTheme.borderRadiusSmall,
                  ),
                  border: Border.all(
                    color:
                        toDelete.isEmpty
                            ? AppTheme.successGreen
                            : AppTheme.errorRed,
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      toDelete.isEmpty ? Icons.check_circle : Icons.warning,
                      color:
                          toDelete.isEmpty
                              ? AppTheme.successGreen
                              : AppTheme.errorRed,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        toDelete.isEmpty
                            ? 'No tournaments to delete'
                            : '${toDelete.length} to delete',
                        style: AppTheme.bodyText.copyWith(
                          color:
                              toDelete.isEmpty
                                  ? AppTheme.successGreen
                                  : AppTheme.errorRed,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        const SizedBox(width: AppTheme.spacingSmall),
        ElevatedButton(
          onPressed:
              toDelete.isEmpty
                  ? null
                  : () => _confirmDeletion(context, toDelete),
          style: AppTheme.dangerButton(),
          child: const Text('Delete'),
        ),
      ],
    );
  }

  Future<void> _confirmDeletion(
    BuildContext context,
    List<TournamentState> toDelete,
  ) async {
    // First confirmation
    final confirm1 = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.surfaceDark,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
            ),
            title: Text(
              'Confirm Deletion',
              style: AppTheme.titleText.copyWith(color: AppTheme.errorRed),
            ),
            content: Text(
              'You are about to delete ${toDelete.length} tournament${toDelete.length == 1 ? '' : 's'}. This action cannot be undone!',
              style: AppTheme.bodyText,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: AppTheme.spacingSmall),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: AppTheme.dangerButton(),
                child: const Text('Continue'),
              ),
            ],
          ),
    );

    if (confirm1 != true || !context.mounted) return;

    // Second confirmation
    final confirm2 = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.surfaceDark,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
            ),
            title: Text(
              'Final Confirmation',
              style: AppTheme.titleText.copyWith(color: AppTheme.errorRed),
            ),
            content: const Text(
              'This is your last chance. Are you absolutely sure?',
              style: AppTheme.bodyText,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: AppTheme.spacingSmall),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: AppTheme.dangerButton(),
                child: const Text('Delete Now'),
              ),
            ],
          ),
    );

    if (confirm2 != true || !context.mounted) return;

    // Perform deletion
    await _performDeletion(context, toDelete);
  }

  Future<void> _performDeletion(
    BuildContext context,
    List<TournamentState> toDelete,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final idsToDelete =
          toDelete.map((t) => t.id).where((id) => id != null).toSet();

      // Load history
      final historyStr = prefs.getString('padelTournamentsHistory');
      if (historyStr != null) {
        final historyJson = jsonDecode(historyStr) as List;
        final remainingHistory =
            historyJson.where((item) {
              try {
                final t = TournamentState.fromJson(item);
                return t.id == null || !idsToDelete.contains(t.id);
              } catch (e) {
                return true; // Keep if error parsing
              }
            }).toList();

        if (remainingHistory.isEmpty) {
          await prefs.remove('padelTournamentsHistory');
        } else {
          await prefs.setString(
            'padelTournamentsHistory',
            jsonEncode(remainingHistory),
          );
        }
      }

      // Check if active tournament should be deleted
      final activeStr = prefs.getString('padelTournamentState');
      if (activeStr != null) {
        try {
          final activeJson = jsonDecode(activeStr);
          final activeTournament = TournamentState.fromJson(activeJson);
          if (activeTournament.id != null &&
              idsToDelete.contains(activeTournament.id)) {
            await prefs.remove('padelTournamentState');
          }
        } catch (e) {
          if (kDebugMode) print('Error checking active tournament: $e');
        }
      }

      if (context.mounted) {
        Navigator.pop(context); // Close filter dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${toDelete.length} tournament${toDelete.length == 1 ? '' : 's'} deleted',
            ),
            backgroundColor: AppTheme.successGreen,
          ),
        );
      }

      widget.onDelete();
    } catch (e) {
      if (kDebugMode) print('Error deleting tournaments: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error deleting tournaments'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    }
  }
}
