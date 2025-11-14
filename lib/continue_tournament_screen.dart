import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'main.dart';
import 'app_theme.dart';
import 'live_tournament_screen.dart';
import 'tournament_screen.dart';
import 'models/team_tournament_models.dart';
import 'services/team_tournament_storage.dart';
import 'screens/team_tournament_screen.dart';

class ContinueTournamentScreen extends StatefulWidget {
  const ContinueTournamentScreen({super.key});

  @override
  State<ContinueTournamentScreen> createState() =>
      _ContinueTournamentScreenState();
}

class _ContinueTournamentScreenState extends State<ContinueTournamentScreen> {
  List<TournamentState> allTournaments = [];
  List<TournamentState> filteredTournaments = [];
  Set<int> favoriteTournamentIds = {};
  bool isLoading = true;
  String searchQuery = '';
  String filterStatus = 'all'; // all, active, finished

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
        print('Error loading favorites: $e');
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
    final prefs = await SharedPreferences.getInstance();
    final List<TournamentState> tournaments = [];

    // Load active tournament
    final activeStr = prefs.getString('padelTournamentState');
    if (activeStr != null) {
      try {
        final activeJson = jsonDecode(activeStr);
        final activeTournament = TournamentState.fromJson(activeJson);
        tournaments.add(activeTournament);
      } catch (e) {
        print('Error loading active tournament: $e');
      }
    }

    // Load history tournaments
    final historyStr = prefs.getString('padelTournamentsHistory');
    if (historyStr != null) {
      try {
        final historyJson = jsonDecode(historyStr) as List;
        for (var item in historyJson) {
          final tournament = TournamentState.fromJson(item);
          tournaments.add(tournament);
        }
      } catch (e) {
        print('Error loading tournament history: $e');
      }
    }

    // Remove duplicates based on tournament ID
    final Map<int, TournamentState> uniqueTournaments = {};
    for (var tournament in tournaments) {
      if (tournament.id != null) {
        // Keep the most recent version (last one wins)
        uniqueTournaments[tournament.id!] = tournament;
      }
    }

    final List<TournamentState> deduplicatedTournaments =
        uniqueTournaments.values.toList();

    setState(() {
      allTournaments = deduplicatedTournaments;
      isLoading = false;
    });

    _applyFilters();
  }

  void _applyFilters() {
    List<TournamentState> filtered = List.from(allTournaments);

    // Apply search filter
    if (searchQuery.isNotEmpty) {
      filtered =
          filtered.where((tournament) {
            final query = searchQuery.toLowerCase();
            // Search in player names
            final playerNames = tournament.players
                .map((p) => p.name.toLowerCase())
                .join(' ');
            // Search in game code
            final gameCode = tournament.gameCode?.toLowerCase() ?? '';
            return playerNames.contains(query) || gameCode.contains(query);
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
    }

    // Sort by date (newest first)
    filtered.sort((a, b) {
      final aDate = a.id ?? 0;
      final bDate = b.id ?? 0;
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

  Future<void> _continueTournament(TournamentState tournament) async {
    // Save this specific tournament as the active one
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'padelTournamentState',
      jsonEncode(tournament.toJson()),
    );

    // If tournament has game code, navigate to LiveTournamentScreen (same as Join)
    if (tournament.gameCode != null) {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder:
                (context) => LiveTournamentScreen(
                  gameCode: tournament.gameCode!,
                  userRole: tournament.userRole, // Preserve the original role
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
                            ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.filter_list_off,
                                    size: 64,
                                    color: AppTheme.textSecondary,
                                  ),
                                  const SizedBox(
                                    height: AppTheme.spacingMedium,
                                  ),
                                  const Text(
                                    'No tournaments match your filters.',
                                    style: AppTheme.bodyTextSecondary,
                                  ),
                                  const SizedBox(height: AppTheme.spacingSmall),
                                  TextButton(
                                    onPressed: () {
                                      setState(() {
                                        searchQuery = '';
                                        filterStatus = 'all';
                                      });
                                      _applyFilters();
                                    },
                                    child: const Text('Clear Filters'),
                                  ),
                                ],
                              ),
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

  Widget _buildTournamentCard(TournamentState tournament, bool isActive) {
    final isFavorite =
        tournament.id != null && favoriteTournamentIds.contains(tournament.id!);
    // Calculate tournament progress
    final completedMatches =
        tournament.schedule
            .where((m) => m.status == 'done' || m.status == 'skipped')
            .length;
    final totalMatches = tournament.schedule.length;
    final progress =
        totalMatches > 0 ? (completedMatches / totalMatches * 100) : 0;

    // Format date
    final date =
        tournament.id != null
            ? DateTime.fromMillisecondsSinceEpoch(tournament.id!)
            : DateTime.now();
    final formattedDate = DateFormat('MMM d, yyyy').format(date);
    final formattedTime = DateFormat('HH:mm').format(date);

    return GestureDetector(
      onLongPress: () => _showTournamentOptions(tournament),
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
                        const SizedBox(height: 2),
                        Text(
                          formattedTime,
                          style: AppTheme.smallText.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        if (tournament.gameCode != null) ...[
                          Text(
                            'Code: ${tournament.gameCode}',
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
                                tournament.allowEditsByJoiners == true
                                    ? Icons.edit
                                    : Icons.visibility,
                                size: 12,
                                color: AppTheme.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  tournament.allowEditsByJoiners == true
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
                            tournament.id != null
                                ? () => _toggleFavorite(tournament.id!)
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
                          '${tournament.players.length} Players',
                          style: AppTheme.smallText.copyWith(fontSize: 11),
                        ),
                      ),
                      if (tournament.userRole != null) ...[
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _getRoleColor(tournament.userRole!),
                            borderRadius: BorderRadius.circular(
                              AppTheme.borderRadiusSmall,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _getRoleIcon(tournament.userRole!),
                                size: 10,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                tournament.userRole!,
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
                    // Sort players by wins (descending)
                    final sortedPlayers = List<Player>.from(tournament.players)
                      ..sort((a, b) => b.wins.compareTo(a.wins));
                    return sortedPlayers.take(3).toList().asMap().entries.map((
                      entry,
                    ) {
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
                    });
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
                  onPressed: () => _continueTournament(tournament),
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

  Future<void> _showTournamentOptions(TournamentState tournament) async {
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
                    favoriteTournamentIds.contains(tournament.id)
                        ? Icons.star
                        : Icons.star_border,
                    color: Colors.amber,
                  ),
                  title: Text(
                    favoriteTournamentIds.contains(tournament.id)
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
      await _continueTournament(tournament);
    } else if (result == 'favorite' && tournament.id != null) {
      await _toggleFavorite(tournament.id!);
    } else if (result == 'delete') {
      await _deleteSingleTournament(tournament);
    }
  }

  Future<void> _deleteSingleTournament(TournamentState tournament) async {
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
        print('Error checking active tournament: $e');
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
        print('Error deleting tournament: $e');
      }
    }

    // Remove from favorites
    if (tournament.id != null &&
        favoriteTournamentIds.contains(tournament.id!)) {
      favoriteTournamentIds.remove(tournament.id!);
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
  final List<TournamentState> allTournaments;
  final Set<int> favoriteTournamentIds;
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

    if (confirm1 != true) return;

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

    if (confirm2 != true) return;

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
          print('Error checking active tournament: $e');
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
      print('Error deleting tournaments: $e');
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
