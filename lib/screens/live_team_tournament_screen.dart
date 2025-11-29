import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/team_tournament_models.dart';
import '../services/team_tournament_firebase_service.dart';
import '../services/debounced_firebase_service.dart';
import '../services/team_tournament_storage.dart';
import '../app_theme.dart';
import 'team_tournament_screen.dart';

/// Screen for viewing a live (online) team tournament
/// Listens to real-time updates from Firestore
class LiveTeamTournamentScreen extends StatefulWidget {
  final String tournamentCode;
  final String? userRole; // 'Admin', 'Editor', 'Viewer'
  final bool isCreator;
  final bool isRejoining; // Flag to indicate rejoining from history

  const LiveTeamTournamentScreen({
    Key? key,
    required this.tournamentCode,
    this.userRole,
    this.isCreator = false,
    this.isRejoining = false,
  }) : super(key: key);

  @override
  State<LiveTeamTournamentScreen> createState() =>
      _LiveTeamTournamentScreenState();
}

class _LiveTeamTournamentScreenState extends State<LiveTeamTournamentScreen> {
  final TeamTournamentFirebaseService _firebaseService =
      TeamTournamentFirebaseService();
  late final DebouncedFirebaseService _debouncedService;
  final TeamTournamentStorage _storage = TeamTournamentStorage();
  TeamTournamentState? _currentTournament;
  String? _determinedRole;
  bool _hasSavedToHistory = false;
  bool _hasStoredRole = false; // Prevent repeated role storage calls
  bool _isSyncing = false; // Track sync status
  String? _lastDataHash; // Track last data hash to prevent duplicate rebuilds
  bool _isLocalUpdate =
      false; // Flag to skip StreamBuilder update after local change

  @override
  void initState() {
    super.initState();
    // Initialize debounced service with sync status callback
    _debouncedService = DebouncedFirebaseService(
      onSyncStatusChanged: (isSyncing) {
        if (mounted) {
          setState(() {
            _isSyncing = isSyncing;
          });
        }
      },
    );

    // Preserve the role if rejoining from history
    if (widget.isRejoining && widget.userRole != null) {
      _determinedRole = widget.userRole;
      if (kDebugMode) {
        print(
          '🔐 Preserving user role when rejoining team tournament: $_determinedRole',
        );
      }
    }
  }

  @override
  void dispose() {
    // Flush any pending writes before disposing
    _debouncedService.disposeAndFlush();

    // Save to history when leaving (if not already saved)
    if (_currentTournament != null && !_hasSavedToHistory) {
      _saveToHistorySync();
    }
    super.dispose();
  }

  void _saveToHistorySync() {
    if (_currentTournament == null) return;

    // Update tournament with user role before saving
    final tournamentToSave = _currentTournament!.copyWith(
      userRole: _determinedRole ?? widget.userRole ?? 'Viewer',
    );

    _storage
        .saveToHistory(tournamentToSave)
        .then((_) {
          if (kDebugMode) {
            print(
              '✅ Saved team tournament to history on dispose with role: ${tournamentToSave.userRole}',
            );
          }
        })
        .catchError((e) {
          if (kDebugMode) {
            print('⚠️ Error saving team tournament to history: $e');
          }
        });
  }

  Future<void> _saveToHistory(
    TeamTournamentState tournament,
    String role,
  ) async {
    if (_hasSavedToHistory) return;

    try {
      // Save existing active tournament to history before replacing
      final existingActive = await _storage.loadActiveTournament();
      if (existingActive != null &&
          existingActive.tournamentId != tournament.tournamentId) {
        await _storage.saveToHistory(existingActive);
        if (kDebugMode) {
          print('📦 Saved existing active team tournament to history');
        }
      }

      // Update tournament with user role
      final tournamentWithRole = tournament.copyWith(userRole: role);

      // Save to history
      await _storage.saveToHistory(tournamentWithRole);

      // Save as active tournament
      await _storage.saveActiveTournament(tournamentWithRole);

      _hasSavedToHistory = true;
      if (kDebugMode) {
        print('✅ Saved joined team tournament to history with role: $role');
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ Error saving team tournament to history: $e');
      }
    }
  }

  String _determineUserRole(
    Map<String, dynamic> data,
    TeamTournamentState tournament,
  ) {
    // Priority: 1) userRoles map (persistent), 2) preserved role (from history), 3) provided role, 4) creator check, 5) default
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final userRoles = data['userRoles'] as Map<String, dynamic>? ?? {};

    // Check if user's role is stored in the tournament's userRoles map
    if (currentUserId != null && userRoles.containsKey(currentUserId)) {
      final role = userRoles[currentUserId] as String;
      _hasStoredRole = true; // Role already stored, don't store again
      if (kDebugMode) {
        print('✅ Using role from userRoles map: $role for user $currentUserId');
      }
      return role;
    }

    // Use preserved role if rejoining
    if (_determinedRole != null) {
      if (kDebugMode) {
        print('✅ Using preserved role: $_determinedRole');
      }
      return _determinedRole!;
    }

    // Use provided role
    if (widget.userRole != null) {
      return widget.userRole!;
    }

    // Check if creator
    if (widget.isCreator) {
      return 'Admin';
    }

    return 'Viewer';
  }

  Future<void> _storeUserRole(String role) async {
    // Prevent repeated calls
    if (_hasStoredRole) return;

    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) return;

    try {
      // Update userRoles in Firebase
      await FirebaseFirestore.instance
          .collection('team_tournaments')
          .doc(widget.tournamentCode)
          .update({'userRoles.$currentUserId': role});
      _hasStoredRole = true;
      if (kDebugMode) {
        print(
          '💾 Stored role in Firebase userRoles map for user $currentUserId',
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ Failed to store role in Firebase: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: _firebaseService.listenToTournament(widget.tournamentCode),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildErrorScreen(
            'Error loading tournament: ${snapshot.error}',
          );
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

          // Check if data actually changed using hash comparison
          final newDataHash = tournamentWithCode.dataHash;
          final dataChanged = _lastDataHash != newDataHash;

          // Skip update if this is a bounce-back from our own local update
          if (_isLocalUpdate && !dataChanged) {
            _isLocalUpdate = false;
            // Return existing widget without rebuilding
            if (_currentTournament != null) {
              final userRole = _determinedRole ?? 'Viewer';
              return _buildTournamentScreen(_currentTournament!, userRole);
            }
          }

          // Update tracking
          _lastDataHash = newDataHash;

          // Store current tournament for history saving
          _currentTournament = tournamentWithCode;

          // Determine user role
          final userRole = _determineUserRole(data, tournamentWithCode);
          _determinedRole = userRole;

          // Store role in Firebase if not already stored (uses _hasStoredRole flag internally)
          _storeUserRole(userRole);

          // Save to history (only once)
          if (!_hasSavedToHistory) {
            _saveToHistory(tournamentWithCode, userRole);
          }

          return _buildTournamentScreen(tournamentWithCode, userRole);
        } catch (e) {
          return _buildErrorScreen('Error parsing tournament data: $e');
        }
      },
    );
  }

  Widget _buildTournamentScreen(
    TeamTournamentState tournament,
    String userRole,
  ) {
    return Stack(
      children: [
        TeamTournamentScreen(
          tournament: tournament,
          isOffline: false,
          userRole: userRole,
          onTournamentUpdate: (updatedTournament) async {
            // Mark as local update to prevent bounce-back rebuild
            _isLocalUpdate = true;
            _lastDataHash = updatedTournament.dataHash;
            _currentTournament = updatedTournament;

            // Use debounced service for non-critical updates
            // This reduces Firebase writes by batching rapid changes
            _debouncedService.debouncedUpdate(
              gameCode: widget.tournamentCode,
              tournamentData: updatedTournament,
            );
          },
        ),
        // Sync status indicator
        if (_isSyncing)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 3,
              color: AppTheme.warningAmber,
              child: const LinearProgressIndicator(
                backgroundColor: Colors.transparent,
                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryTeal),
              ),
            ),
          ),
      ],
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
