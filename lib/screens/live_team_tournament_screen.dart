import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/team_tournament_models.dart';
import '../services/team_tournament_firebase_service.dart';
import '../services/debounced_firebase_service.dart';
import '../services/team_tournament_storage.dart';
import '../app_theme.dart';
import '../widgets/tournament_expiry_banner.dart';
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
  final TeamMixerFirebaseService _firebaseService = TeamMixerFirebaseService();
  late final DebouncedFirebaseService _debouncedService;
  final TeamTournamentStorage _storage = TeamTournamentStorage();
  TeamTournamentState? _currentTournament;
  String? _determinedRole;
  bool _hasSavedToHistory = false;
  bool _hasStoredRole = false; // Prevent repeated role storage calls
  bool _isStoringRole = false; // Prevent concurrent role storage calls
  bool _isSyncing = false; // Track sync status
  String? _lastDataHash; // Track last data hash to prevent duplicate rebuilds
  bool _isLocalUpdate =
      false; // Flag to skip StreamBuilder update after local change

  // Expiry tracking
  DateTime? _expiresAt;
  int _maxConnections = 10;
  int _activeConnections = 0;
  bool _hasIncrementedConnection = false;

  // Viewer polling - 30 second refresh instead of real-time
  Timer? _viewerPollingTimer;
  bool _isLoadingViewerData = false;
  static const Duration _viewerPollingInterval = Duration(seconds: 30);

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
      onWriteFailure: (message) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message),
              backgroundColor: AppTheme.errorRed,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 5),
              action: SnackBarAction(
                label: 'Retry',
                textColor: AppTheme.textLight,
                onPressed: () {
                  _debouncedService.flush();
                },
              ),
            ),
          );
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
    // Cancel viewer polling timer
    _viewerPollingTimer?.cancel();

    // Decrement connection count when leaving
    if (_hasIncrementedConnection) {
      _firebaseService.decrementConnection(widget.tournamentCode);
    }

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
    // Prevent repeated and concurrent calls
    if (_hasStoredRole || _isStoringRole) return;
    _isStoringRole = true; // Set immediately to prevent race condition

    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) {
      _isStoringRole = false;
      return;
    }

    try {
      // Update userRoles in Firebase
      await FirebaseFirestore.instance
          .collection('team_tournaments')
          .doc(widget.tournamentCode)
          .update({'userRoles.$currentUserId': role});
      _hasStoredRole = true;
      if (kDebugMode) {
        print('💾 Stored role in Firebase userRoles map');
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ Failed to store role in Firebase: $e');
      }
    } finally {
      _isStoringRole = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    // If we already know the role is Viewer and have data, use polling mode
    if (_determinedRole == 'Viewer' && _currentTournament != null) {
      return _buildViewerPollingMode();
    }

    // Otherwise, use StreamBuilder for initial load and for Admin/Editor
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

          // Extract expiry and connection info
          final expiresAtTimestamp = data['expiresAt'] as Timestamp?;
          _expiresAt = expiresAtTimestamp?.toDate();
          _maxConnections = (data['maxConnections'] as int?) ?? 10;
          _activeConnections = (data['activeConnections'] as int?) ?? 0;

          // Check if tournament has expired
          if (_firebaseService.isTournamentExpired(data)) {
            return _buildExpiredScreen();
          }

          // Increment connection count (only once)
          if (!_hasIncrementedConnection) {
            _incrementConnection();
          }

          final tournamentData = data['tournamentData'] as Map<String, dynamic>;
          final tournament = TeamTournamentState.fromJson(tournamentData);

          // Add the code to the tournament
          final tournamentWithCode = tournament.copyWith(
            tournamentCode: widget.tournamentCode,
          );

          // Check if data actually changed using hash comparison
          final newDataHash = tournamentWithCode.dataHash;

          // Only skip if:
          // 1. This is our own local change bouncing back (same hash AND isLocalUpdate flag)
          // 2. We already have data to show
          // Otherwise, ALWAYS process the update (important for real-time sync)
          final isBouncingBack = _isLocalUpdate && newDataHash == _lastDataHash;
          _isLocalUpdate = false; // Always reset the flag

          if (isBouncingBack && _currentTournament != null) {
            // This is our own change bouncing back - use cached data
            return _buildTournamentScreen(
              _currentTournament!,
              _determinedRole ?? 'Viewer',
            );
          }

          // ALWAYS update with new data from Firebase (real-time sync)
          _lastDataHash = newDataHash;
          _currentTournament = tournamentWithCode;

          // Determine user role
          final userRole = _determineUserRole(data, tournamentWithCode);
          _determinedRole = userRole;

          // Pass role to debounced service for timing optimization
          _debouncedService.setUserRole(userRole);

          // Store role in Firebase if not already stored (uses _hasStoredRole flag internally)
          _storeUserRole(userRole);

          // Save to history (only once)
          if (!_hasSavedToHistory) {
            _saveToHistory(tournamentWithCode, userRole);
          }

          // If Viewer, start polling and switch to polling mode on next rebuild
          if (userRole == 'Viewer') {
            _startViewerPolling();
          } else {
            _stopViewerPolling();
          }

          return _buildTournamentScreen(tournamentWithCode, userRole);
        } catch (e) {
          return _buildErrorScreen('Error parsing tournament data: $e');
        }
      },
    );
  }

  /// Build viewer polling mode - fetches data every 30 seconds
  Widget _buildViewerPollingMode() {
    // Ensure polling is running
    _startViewerPolling();

    // Show current cached data
    return _buildTournamentScreen(_currentTournament!, 'Viewer');
  }

  /// Start the viewer polling timer (30-second interval)
  void _startViewerPolling() {
    if (_viewerPollingTimer != null && _viewerPollingTimer!.isActive) {
      return; // Already running
    }

    if (kDebugMode) {
      print('🔄 Starting viewer polling (30-second interval)');
    }

    _viewerPollingTimer = Timer.periodic(_viewerPollingInterval, (_) {
      _fetchTournamentForViewer();
    });
  }

  /// Stop the viewer polling timer
  void _stopViewerPolling() {
    _viewerPollingTimer?.cancel();
    _viewerPollingTimer = null;
  }

  /// Fetch tournament data for viewer (one-time read)
  Future<void> _fetchTournamentForViewer() async {
    if (!mounted || _isLoadingViewerData) return;

    _isLoadingViewerData = true;

    try {
      final data = await _firebaseService.getTournament(widget.tournamentCode);

      if (!mounted || data == null) {
        _isLoadingViewerData = false;
        return;
      }

      final tournamentData = data['tournamentData'] as Map<String, dynamic>;
      final tournament = TeamTournamentState.fromJson(tournamentData);
      final tournamentWithCode = tournament.copyWith(
        tournamentCode: widget.tournamentCode,
      );

      // Check if data actually changed
      final newDataHash = tournamentWithCode.dataHash;
      if (newDataHash != _lastDataHash) {
        _lastDataHash = newDataHash;
        _currentTournament = tournamentWithCode;

        if (kDebugMode) {
          print('🔄 Viewer: Tournament data updated');
        }

        if (mounted) {
          setState(() {}); // Trigger rebuild
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ Viewer polling error: $e');
      }
    } finally {
      _isLoadingViewerData = false;
    }
  }

  Future<void> _incrementConnection() async {
    final success = await _firebaseService.incrementConnection(
      widget.tournamentCode,
    );
    if (success) {
      _hasIncrementedConnection = true;
    } else {
      // Connection limit reached
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder:
              (context) =>
                  ConnectionLimitDialog(maxConnections: _maxConnections),
        ).then((_) => Navigator.pop(context));
      }
    }
  }

  Widget _buildExpiredScreen() {
    return Scaffold(
      backgroundColor: AppTheme.getBackground(context),
      appBar: AppBar(
        title: const Text('Tournament Expired'),
        backgroundColor: AppTheme.getBackground(context),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.timer_off,
                size: 64,
                color: AppTheme.warningAmber,
              ),
              const SizedBox(height: 16),
              Text(
                'This online tournament has expired',
                style: TextStyle(
                  color: AppTheme.getTextPrimary(context),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Online tournaments are valid for 48 hours after creation.',
                style: TextStyle(color: AppTheme.getTextSecondary(context)),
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

  Widget _buildTournamentScreen(
    TeamTournamentState tournament,
    String userRole,
  ) {
    return Stack(
      children: [
        Column(
          children: [
            // Expiry warning banner
            TournamentExpiryBanner(
              expiresAt: _expiresAt,
              onExpired: () {
                if (mounted) {
                  showDialog(
                    context: context,
                    builder: (context) => const TournamentExpiredDialog(),
                  );
                }
              },
            ),
            // Main tournament screen
            Expanded(
              child: TeamTournamentScreen(
                tournament: tournament,
                isOffline: false,
                userRole: userRole,
                onTournamentUpdate: (updatedTournament) async {
                  // Check if tournament just started (transitioned from draft to active)
                  final wasInDraft =
                      _currentTournament?.tournamentStatus.isDraft ?? false;
                  final isNowActive =
                      updatedTournament.tournamentStatus.isActive;

                  if (wasInDraft && isNowActive) {
                    // Tournament just started - set expiry timestamp
                    try {
                      await _firebaseService.setTournamentExpiry(
                        widget.tournamentCode,
                      );
                    } catch (e) {
                      // Log but don't block the update
                      if (kDebugMode) print('Error setting expiry: $e');
                    }
                  }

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
            ),
          ],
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
      backgroundColor: AppTheme.getBackground(context),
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
              style: TextStyle(color: AppTheme.getTextPrimary(context)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorScreen(String message) {
    return Scaffold(
      backgroundColor: AppTheme.getBackground(context),
      appBar: AppBar(
        title: const Text('Error'),
        backgroundColor: AppTheme.getBackground(context),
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
                style: TextStyle(color: AppTheme.getTextPrimary(context)),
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
