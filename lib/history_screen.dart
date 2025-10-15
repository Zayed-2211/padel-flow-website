import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'main.dart';
import 'app_theme.dart';
import 'player_stats_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<TournamentHistory> history = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final historyStr = prefs.getString('padelTournamentsHistory');
    
    if (historyStr != null) {
      final historyJson = jsonDecode(historyStr) as List;
      setState(() {
        history = historyJson.map((h) => TournamentHistory.fromJson(h)).toList();
        // Sort by start date descending, then by end date descending
        history.sort((a, b) {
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

  Future<void> _deleteTournament(TournamentHistory tournament) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        ),
        title: Text(
          'Delete Tournament?',
          style: AppTheme.titleText.copyWith(color: AppTheme.errorRed),
        ),
        content: const Text(
          'Are you sure you want to delete this tournament? This action cannot be undone.',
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

    if (confirm == true) {
      final prefs = await SharedPreferences.getInstance();
      final historyStr = prefs.getString('padelTournamentsHistory');
      
      if (historyStr != null) {
        final historyJson = jsonDecode(historyStr) as List;
        List<TournamentHistory> updatedHistory = historyJson.map((h) => TournamentHistory.fromJson(h)).toList();
        
        // Remove the tournament
        updatedHistory.removeWhere((h) => h.date == tournament.date);
        
        // Save updated history
        await prefs.setString(
          'padelTournamentsHistory',
          jsonEncode(updatedHistory.map((h) => h.toJson()).toList()),
        );
        
        // Reload history
        _loadHistory();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Tournament deleted'),
              backgroundColor: AppTheme.successGreen,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tournament History'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : history.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.history,
                        size: 64,
                        color: AppTheme.textSecondary,
                      ),
                      const SizedBox(height: AppTheme.spacingMedium),
                      const Text(
                        'No past tournaments found.',
                        style: AppTheme.bodyTextSecondary,
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(AppTheme.spacingMedium),
                  itemCount: history.length,
                  itemBuilder: (context, index) {
                    return _buildHistoryCard(history[index]);
                  },
                ),
    );
  }

  Widget _buildHistoryCard(TournamentHistory tournament) {
    final startDate = DateTime.fromMillisecondsSinceEpoch(tournament.date);
    final formattedDate = DateFormat('MMM d, yyyy').format(startDate);
    final formattedStartTime = DateFormat('HH:mm').format(startDate);
    
    String? formattedEndTime;
    if (tournament.endDate != null) {
      final endDate = DateTime.fromMillisecondsSinceEpoch(tournament.endDate!);
      formattedEndTime = DateFormat('HH:mm').format(endDate);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMedium),
      padding: const EdgeInsets.all(AppTheme.spacingMedium),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.emoji_events,
                color: AppTheme.primaryTeal,
                size: AppTheme.fontSizeTitle,
              ),
              const SizedBox(width: AppTheme.spacingSmall),
              Column(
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
              const Spacer(),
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
              const SizedBox(width: AppTheme.spacingSmall),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: AppTheme.textSecondary),
                color: AppTheme.surfaceDark,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                ),
                onSelected: (value) {
                  if (value == 'delete') {
                    _deleteTournament(tournament);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete, color: AppTheme.errorRed, size: 20),
                        SizedBox(width: AppTheme.spacingSmall),
                        Text('Delete', style: TextStyle(color: AppTheme.errorRed)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingMedium),
          const Text(
            'Final Rankings:',
            style: AppTheme.labelText,
          ),
          const SizedBox(height: AppTheme.spacingSmall),
          ...tournament.players.asMap().entries.map((entry) {
            final index = entry.key;
            final player = entry.value;
            
            Color medalColor = Colors.grey;
            IconData? medalIcon;
            
            if (index == 0) {
              medalColor = const Color(0xFFFFD700); // Gold
              medalIcon = Icons.emoji_events;
            } else if (index == 1) {
              medalColor = const Color(0xFFC0C0C0); // Silver
              medalIcon = Icons.emoji_events;
            } else if (index == 2) {
              medalColor = const Color(0xFFCD7F32); // Bronze
              medalIcon = Icons.emoji_events;
            }

            return InkWell(
              onTap: () {
                // Navigate to player stats with full match history
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PlayerStatsScreen(
                      playerName: player.name,
                      allMatches: tournament.schedule,
                      allPlayers: tournament.players,
                    ),
                  ),
                );
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: AppTheme.spacingSmall),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingSmall,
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
                    if (medalIcon != null)
                      Icon(medalIcon, color: medalColor, size: 20)
                    else
                      SizedBox(
                        width: 24,
                        child: Text(
                          '${index + 1}.',
                          style: AppTheme.bodyTextSecondary.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    const SizedBox(width: AppTheme.spacingSmall),
                    Expanded(
                      child: Text(
                        player.name,
                        style: AppTheme.bodyTextSecondary,
                      ),
                    ),
                    Text(
                      '${player.wins} wins',
                      style: AppTheme.bodyTextSecondary.copyWith(
                        color: AppTheme.primaryTeal,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: AppTheme.spacingSmall),
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 14,
                      color: AppTheme.textSecondary,
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ],
      ),
    );
  }
}
