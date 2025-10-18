import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'main.dart';
import 'app_theme.dart';
import 'live_tournament_screen.dart';
import 'tournament_screen.dart';

class ContinueTournamentScreen extends StatefulWidget {
  const ContinueTournamentScreen({super.key});

  @override
  State<ContinueTournamentScreen> createState() => _ContinueTournamentScreenState();
}

class _ContinueTournamentScreenState extends State<ContinueTournamentScreen> {
  List<TournamentState> allTournaments = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAllTournaments();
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
    
    // Sort by date (newest first)
    tournaments.sort((a, b) {
      final aDate = a.id ?? 0;
      final bDate = b.id ?? 0;
      return bDate.compareTo(aDate);
    });
    
    setState(() {
      allTournaments = tournaments;
      isLoading = false;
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
    await prefs.setString('padelTournamentState', jsonEncode(tournament.toJson()));
    
    // If tournament has game code, navigate to LiveTournamentScreen (same as Join)
    if (tournament.gameCode != null) {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => LiveTournamentScreen(gameCode: tournament.gameCode!),
          ),
        );
      }
    } else {
      // Offline tournament: Navigate to regular TournamentScreen
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const TournamentScreen(),
          ),
        );
      }
    }
  }

  Future<void> _showDeleteHistoryDialog() async {
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        ),
        title: const Row(
          children: [
            Icon(Icons.delete_outline, color: AppTheme.errorRed),
            SizedBox(width: 8),
            Text('Delete History', style: AppTheme.titleText),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'What would you like to delete?',
              style: AppTheme.bodyText,
            ),
            const SizedBox(height: AppTheme.spacingLarge),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.pop(context, 'finished'),
                style: AppTheme.secondaryButton(),
                icon: const Icon(Icons.check_circle_outline),
                label: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Delete Finished Tournaments'),
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacingSmall),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.pop(context, 'all'),
                style: AppTheme.dangerButton(),
                icon: const Icon(Icons.delete_forever),
                label: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Delete All History'),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );

    if (choice != null) {
      _confirmDeletion(choice);
    }
  }

  Future<void> _confirmDeletion(String deleteType) async {
    final String message = deleteType == 'all'
        ? 'Are you sure you want to delete ALL tournament history? This action cannot be undone!'
        : 'Are you sure you want to delete all FINISHED tournaments? Active tournaments will be kept.';

    final confirm1 = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        ),
        title: Text(
          'Confirm Deletion',
          style: AppTheme.titleText.copyWith(color: AppTheme.errorRed),
        ),
        content: Text(message, style: AppTheme.bodyText),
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
            child: const Text('Continue'),
          ),
        ],
      ),
    );

    if (confirm1 != true) return;

    // Second confirmation
    final confirm2 = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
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
            style: AppTheme.secondaryButton(),
            child: const Text('Cancel'),
          ),
          const SizedBox(width: AppTheme.spacingSmall),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: AppTheme.dangerButton(),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm2 == true) {
      await _performDeletion(deleteType);
    }
  }

  Future<void> _performDeletion(String deleteType) async {
    final prefs = await SharedPreferences.getInstance();

    if (deleteType == 'all') {
      // Delete all history
      await prefs.remove('padelTournamentsHistory');
      await prefs.remove('padelTournamentState');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All tournament history deleted'),
            backgroundColor: AppTheme.successGreen,
          ),
        );
      }
    } else {
      // Delete only finished tournaments
      final activeStr = prefs.getString('padelTournamentState');
      TournamentState? activeTournament;
      
      if (activeStr != null) {
        try {
          final activeJson = jsonDecode(activeStr);
          activeTournament = TournamentState.fromJson(activeJson);
        } catch (e) {
          print('Error loading active tournament: $e');
        }
      }

      // Remove finished tournaments from history
      final historyStr = prefs.getString('padelTournamentsHistory');
      if (historyStr != null) {
        try {
          final historyJson = jsonDecode(historyStr) as List;
          final List<Map<String, dynamic>> remainingHistory = [];
          
          for (var item in historyJson) {
            final tournament = TournamentState.fromJson(item);
            // Keep only non-finished tournaments
            if (!tournament.isFinished) {
              remainingHistory.add(item as Map<String, dynamic>);
            }
          }
          
          if (remainingHistory.isEmpty) {
            await prefs.remove('padelTournamentsHistory');
          } else {
            await prefs.setString('padelTournamentsHistory', jsonEncode(remainingHistory));
          }
        } catch (e) {
          print('Error deleting finished tournaments: $e');
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Finished tournaments deleted'),
            backgroundColor: AppTheme.successGreen,
          ),
        );
      }
    }

    // Reload tournaments
    await _loadAllTournaments();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tournament History'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'delete_history') {
                _showDeleteHistoryDialog();
              }
            },
            itemBuilder: (context) => [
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
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : allTournaments.isEmpty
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
              : ListView.builder(
                  padding: const EdgeInsets.all(AppTheme.spacingMedium),
                  itemCount: allTournaments.length,
                  itemBuilder: (context, index) {
                    final tournament = allTournaments[index];
                    // Tournament is active if it's not finished
                    final isActive = !tournament.isFinished;
                    return _buildTournamentCard(tournament, isActive);
                  },
                ),
    );
  }

  Widget _buildTournamentCard(TournamentState tournament, bool isActive) {
    // Calculate tournament progress
    final completedMatches = tournament.schedule.where(
      (m) => m.status == 'done' || m.status == 'skipped'
    ).length;
    final totalMatches = tournament.schedule.length;
    final progress = totalMatches > 0 ? (completedMatches / totalMatches * 100) : 0;
    
    // Format date
    final date = tournament.id != null 
        ? DateTime.fromMillisecondsSinceEpoch(tournament.id!)
        : DateTime.now();
    final formattedDate = DateFormat('MMM d, yyyy').format(date);
    final formattedTime = DateFormat('HH:mm').format(date);

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMedium),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with date/time and status badge
          Padding(
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            child: Row(
              children: [
                Icon(
                  isActive ? Icons.play_circle : Icons.emoji_events,
                  color: isActive ? AppTheme.successGreen : AppTheme.primaryTeal,
                  size: 32,
                ),
                const SizedBox(width: AppTheme.spacingSmall),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            formattedDate,
                            style: AppTheme.bodyText.copyWith(
                              fontWeight: FontWeight.bold,
                              color: isActive ? AppTheme.successGreen : AppTheme.primaryTeal,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isActive ? AppTheme.successGreen : Colors.grey,
                              borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                            ),
                            child: Text(
                              isActive ? 'ACTIVE' : 'FINISHED',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        formattedTime,
                        style: AppTheme.smallText.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      if (tournament.gameCode != null) ...[
                        Text(
                          'Code: ${tournament.gameCode}',
                          style: AppTheme.bodyTextSecondary.copyWith(
                            color: AppTheme.primaryTeal,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Row(
                          children: [
                            Icon(
                              tournament.allowEditsByJoiners == true 
                                  ? Icons.edit 
                                  : Icons.visibility,
                              size: 14,
                              color: AppTheme.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              tournament.allowEditsByJoiners == true 
                                  ? 'Open Edit Access' 
                                  : 'View Only',
                              style: AppTheme.smallText.copyWith(
                                color: AppTheme.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingSmall,
                        vertical: AppTheme.spacingXSmall,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.cardDark,
                        borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                      ),
                      child: Text(
                        '${tournament.players.length} Players',
                        style: AppTheme.smallText,
                      ),
                    ),
                    if (tournament.userRole != null) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.spacingSmall,
                          vertical: AppTheme.spacingXSmall,
                        ),
                        decoration: BoxDecoration(
                          color: _getRoleColor(tournament.userRole!),
                          borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _getRoleIcon(tournament.userRole!),
                              size: 12,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              tournament.userRole!,
                              style: AppTheme.smallText.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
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
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingMedium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Progress: $completedMatches/$totalMatches matches',
                      style: AppTheme.smallText,
                    ),
                    Text(
                      '${progress.toStringAsFixed(0)}%',
                      style: AppTheme.smallText.copyWith(
                        color: AppTheme.primaryTeal,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.spacingXSmall),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                  child: LinearProgressIndicator(
                    value: progress / 100,
                    backgroundColor: AppTheme.cardDark,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      progress == 100 ? AppTheme.successGreen : AppTheme.primaryTeal,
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
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingMedium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Current Rankings:',
                  style: AppTheme.labelText,
                ),
                const SizedBox(height: AppTheme.spacingSmall),
                ...(() {
                  // Sort players by wins (descending)
                  final sortedPlayers = List<Player>.from(tournament.players)
                    ..sort((a, b) => b.wins.compareTo(a.wins));
                  return sortedPlayers.take(3).toList().asMap().entries.map((entry) {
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
                    margin: const EdgeInsets.only(bottom: AppTheme.spacingXSmall),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spacingSmall,
                      vertical: AppTheme.spacingXSmall,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.cardDark,
                      borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                    ),
                    child: Row(
                      children: [
                        if (medalIcon != null)
                          Icon(medalIcon, color: medalColor, size: 18)
                        else
                          SizedBox(
                            width: 20,
                            child: Text(
                              '${index + 1}.',
                              style: AppTheme.smallText.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        const SizedBox(width: AppTheme.spacingSmall),
                        Expanded(
                          child: Text(
                            player.name,
                            style: AppTheme.smallText,
                          ),
                        ),
                        Text(
                          '${player.wins} wins',
                          style: AppTheme.smallText.copyWith(
                            color: AppTheme.primaryTeal,
                            fontWeight: FontWeight.bold,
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
                  progress == 100 ? 'View Tournament' : (isActive ? 'Continue' : 'View'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
