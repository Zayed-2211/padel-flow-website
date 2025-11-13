import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/team_tournament_models.dart';
import '../services/team_tournament_firebase_service.dart';
import '../app_theme.dart';
import 'team_tournament_screen.dart';

/// Screen for viewing a live (online) team tournament
/// Listens to real-time updates from Firestore
class LiveTeamTournamentScreen extends StatefulWidget {
  final String tournamentCode;
  final String? userRole; // 'Admin', 'Editor', 'Viewer'
  final bool isCreator;

  const LiveTeamTournamentScreen({
    Key? key,
    required this.tournamentCode,
    this.userRole,
    this.isCreator = false,
  }) : super(key: key);

  @override
  State<LiveTeamTournamentScreen> createState() => _LiveTeamTournamentScreenState();
}

class _LiveTeamTournamentScreenState extends State<LiveTeamTournamentScreen> {
  final TeamTournamentFirebaseService _firebaseService = TeamTournamentFirebaseService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: _firebaseService.listenToTournament(widget.tournamentCode),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildErrorScreen('Error loading tournament: ${snapshot.error}');
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingScreen();
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          return _buildErrorScreen('Tournament not found');
        }

        try {
          final data = snapshot.data!.data() as Map<String, dynamic>;
          final tournamentData = data['tournamentData'] as Map<String, dynamic>;
          final tournament = TeamTournamentState.fromJson(tournamentData);

          // Add the code to the tournament
          final tournamentWithCode = tournament.copyWith(
            tournamentCode: widget.tournamentCode,
          );

          return TeamTournamentScreen(
            tournament: tournamentWithCode,
            isOffline: false,
            userRole: widget.userRole ?? (widget.isCreator ? 'Admin' : 'Viewer'),
            onTournamentUpdate: (updatedTournament) async {
              // Update Firebase when tournament changes
              await _firebaseService.updateTournament(
                gameCode: widget.tournamentCode,
                tournamentData: updatedTournament,
              );
            },
          );
        } catch (e) {
          return _buildErrorScreen('Error parsing tournament data: $e');
        }
      },
    );
  }

  Widget _buildLoadingScreen() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryTeal),
            ),
            const SizedBox(height: 16),
            Text(
              'Loading tournament...',
              style: AppTheme.bodyText.copyWith(color: AppTheme.textLight),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorScreen(String message) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text('Error'),
        backgroundColor: AppTheme.backgroundDark,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                size: 64,
                color: AppTheme.errorRed,
              ),
              const SizedBox(height: 16),
              Text(
                message,
                style: AppTheme.bodyText.copyWith(color: AppTheme.textLight),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryTeal,
                ),
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
