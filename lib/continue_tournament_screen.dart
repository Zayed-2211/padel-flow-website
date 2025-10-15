import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'main.dart';
import 'app_theme.dart';
import 'tournament_screen.dart';

class ContinueTournamentScreen extends StatefulWidget {
  const ContinueTournamentScreen({super.key});

  @override
  State<ContinueTournamentScreen> createState() => _ContinueTournamentScreenState();
}

class _ContinueTournamentScreenState extends State<ContinueTournamentScreen> {
  List<TournamentHistory> tournaments = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTournaments();
  }

  Future<void> _loadTournaments() async {
    final prefs = await SharedPreferences.getInstance();
    final historyStr = prefs.getString('padelTournamentsHistory');
    
    if (historyStr != null) {
      final historyJson = jsonDecode(historyStr) as List;
      setState(() {
        tournaments = historyJson.map((h) => TournamentHistory.fromJson(h)).toList();
        // Sort by start date descending, then by end date descending
        tournaments.sort((a, b) {
          final dateCompare = b.date.compareTo(a.date);
          if (dateCompare != 0) return dateCompare;
          // If start dates are equal, sort by end date (nulls last)
          if (a.endDate == null && b.endDate == null) return 0;
          if (a.endDate == null) return 1; // a comes after b
          if (b.endDate == null) return -1; // b comes after a
          return b.endDate!.compareTo(a.endDate!);
        });
        isLoading = false;
      });
    } else {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _continueTournament(TournamentHistory tournament) async {
    // Convert TournamentHistory back to TournamentState
    final state = TournamentState(
      players: tournament.players,
      schedule: tournament.schedule,
      currentSetIndex: 0, // Will be recalculated
      isTournamentActive: true,
      id: tournament.date,
    );

    // Find the current set index (first non-done match)
    int currentIndex = state.schedule.indexWhere(
      (match) => match.status != 'done' && match.status != 'skipped'
    );
    
    if (currentIndex == -1) {
      // All matches are done, set to last match
      currentIndex = state.schedule.length - 1;
    }
    
    state.currentSetIndex = currentIndex;

    // Update match statuses
    for (var i = 0; i < state.schedule.length; i++) {
      if (i < currentIndex) {
        // Keep existing status for past matches
        continue;
      } else if (i == currentIndex) {
        if (state.schedule[i].status == 'upcoming') {
          state.schedule[i].status = 'current';
        }
      } else {
        if (state.schedule[i].status == 'current') {
          state.schedule[i].status = 'upcoming';
        }
      }
    }

    // Remove this tournament from history (will be re-added when ended)
    final prefs = await SharedPreferences.getInstance();
    final historyStr = prefs.getString('padelTournamentsHistory');
    if (historyStr != null) {
      final historyJson = jsonDecode(historyStr) as List;
      List<TournamentHistory> history = historyJson.map((h) => TournamentHistory.fromJson(h)).toList();
      
      // Remove the tournament we're continuing
      history.removeWhere((h) => h.date == tournament.date);
      
      // Save updated history
      await prefs.setString(
        'padelTournamentsHistory',
        jsonEncode(history.map((h) => h.toJson()).toList()),
      );
    }

    // Save as active tournament
    await prefs.setString('padelTournamentState', jsonEncode(state.toJson()));

    if (mounted) {
      // Navigate to tournament screen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const TournamentScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Continue Tournament'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : tournaments.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.sports_tennis,
                        size: 64,
                        color: AppTheme.textSecondary,
                      ),
                      const SizedBox(height: AppTheme.spacingMedium),
                      const Text(
                        'No tournaments found.',
                        style: AppTheme.bodyTextSecondary,
                      ),
                      const SizedBox(height: AppTheme.spacingSmall),
                      const Text(
                        'Start a new tournament to get started!',
                        style: AppTheme.smallText,
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(AppTheme.spacingMedium),
                  itemCount: tournaments.length,
                  itemBuilder: (context, index) {
                    return _buildTournamentCard(tournaments[index]);
                  },
                ),
    );
  }

  Widget _buildTournamentCard(TournamentHistory tournament) {
    final startDate = DateTime.fromMillisecondsSinceEpoch(tournament.date);
    final formattedDate = DateFormat('MMM d, yyyy').format(startDate);
    final formattedStartTime = DateFormat('HH:mm').format(startDate);
    
    String? formattedEndTime;
    if (tournament.endDate != null) {
      final endDate = DateTime.fromMillisecondsSinceEpoch(tournament.endDate!);
      formattedEndTime = DateFormat('HH:mm').format(endDate);
    }

    // Calculate tournament progress
    final completedMatches = tournament.schedule.where(
      (m) => m.status == 'done' || m.status == 'skipped'
    ).length;
    final totalMatches = tournament.schedule.length;
    final progress = totalMatches > 0 ? (completedMatches / totalMatches * 100) : 0;

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMedium),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with date/time and continue button
          Padding(
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            child: Row(
              children: [
                Icon(
                  Icons.emoji_events,
                  color: AppTheme.primaryTeal,
                  size: AppTheme.fontSizeTitle,
                ),
                const SizedBox(width: AppTheme.spacingSmall),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formattedDate,
                        style: AppTheme.bodyText.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryTeal,
                        ),
                      ),
                      Text(
                        formattedEndTime != null 
                          ? '$formattedStartTime - $formattedEndTime'
                          : formattedStartTime,
                        style: AppTheme.smallText.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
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
                ...tournament.players.take(3).toList().asMap().entries.map((entry) {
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
                }).toList(),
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
                  progress == 100 ? 'View Tournament' : 'Continue Tournament',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
