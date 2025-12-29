import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/mixer_tournament_models.dart';
import 'mixer_firebase_service.dart';

/// A wrapper service that provides debounced Firebase writes
/// to reduce the number of write operations and costs.
///
/// Usage:
/// 1. Call `debouncedUpdate()` for non-critical updates (status changes, etc.)
/// 2. Call `immediateUpdate()` for critical updates (match results, etc.)
/// 3. Call `flush()` before navigation or dispose to ensure pending writes complete
class DebouncedMixerFirebaseService {
  final MixerFirebaseService _firebaseService;

  /// Editor/Admin debounce - instant writes for responsiveness
  static const Duration editorDebounceDuration = Duration.zero;

  /// Viewer refresh rate - just for display updates (viewers can't edit anyway)
  static const Duration viewerRefreshDuration = Duration(seconds: 10);

  /// Debounce timer
  Timer? _debounceTimer;

  /// Pending tournament data to write
  TournamentState? _pendingData;
  String? _pendingGameCode;

  /// Flag to track if there are unsynced changes
  bool _hasUnsyncedChanges = false;

  /// Current user role for determining debounce timing
  String? _currentUserRole;

  /// Retry counter for failed writes
  int _retryCount = 0;

  /// Maximum number of write retries
  static const int _maxRetries = 3;

  /// Callback for when sync status changes
  final void Function(bool hasUnsyncedChanges)? onSyncStatusChanged;

  /// Callback for write failures (after retries exhausted)
  final void Function(String message)? onWriteFailure;

  /// Debounce duration (legacy, use role-based durations instead)
  final Duration debounceDuration;

  DebouncedMixerFirebaseService({
    MixerFirebaseService? firebaseService,
    this.onSyncStatusChanged,
    this.onWriteFailure,
    this.debounceDuration = editorDebounceDuration,
  }) : _firebaseService = firebaseService ?? MixerFirebaseService();

  /// Set the current user's role to determine debounce timing
  void setUserRole(String? role) {
    _currentUserRole = role;
  }

  /// Get active debounce duration based on role
  Duration get _activeDebounceDuration {
    // Admins and Editors get instant sync (they can edit)
    if (_currentUserRole == 'Admin' || _currentUserRole == 'Editor') {
      return editorDebounceDuration;
    }
    // Viewers just need periodic refresh for display
    return viewerRefreshDuration;
  }

  /// Whether there are pending changes that haven't been synced
  bool get hasUnsyncedChanges => _hasUnsyncedChanges;

  /// Schedule a debounced update to Firebase
  ///
  /// Timing is role-based:
  /// - Editors/Admins: Instant writes for responsiveness
  /// - Viewers: 10-second delay (but they can't edit anyway)
  void debouncedUpdate({
    required String gameCode,
    required TournamentState tournamentData,
  }) {
    // Store pending data
    _pendingData = tournamentData;
    _pendingGameCode = gameCode;

    // Update sync status
    if (!_hasUnsyncedChanges) {
      _hasUnsyncedChanges = true;
      onSyncStatusChanged?.call(true);
    }

    // Cancel existing timer
    _debounceTimer?.cancel();

    // Use role-based debounce duration
    final duration = _activeDebounceDuration;
    if (duration == Duration.zero) {
      // Instant write for editors/admins
      _executeWrite();
    } else {
      // Debounced write (for viewers, though they rarely trigger writes)
      _debounceTimer = Timer(duration, () {
        _executeWrite();
      });
    }
  }

  /// Perform an immediate update to Firebase
  ///
  /// Use this for critical updates that must be synced immediately,
  /// such as match results or tournament completion.
  Future<void> immediateUpdate({
    required String gameCode,
    required TournamentState tournamentData,
  }) async {
    // Cancel any pending debounced write
    _debounceTimer?.cancel();
    _pendingData = null;
    _pendingGameCode = null;

    // Write immediately
    await _firebaseService.updateTournament(
      gameCode: gameCode,
      tournamentData: tournamentData,
    );

    // Update sync status
    if (_hasUnsyncedChanges) {
      _hasUnsyncedChanges = false;
      onSyncStatusChanged?.call(false);
    }
  }

  /// Flush any pending writes immediately
  ///
  /// Call this before navigation or dispose to ensure all changes are saved.
  Future<void> flush() async {
    _debounceTimer?.cancel();
    await _executeWrite();
  }

  /// Execute the pending write
  Future<void> _executeWrite() async {
    if (_pendingData == null || _pendingGameCode == null) {
      return;
    }

    final data = _pendingData!;
    final code = _pendingGameCode!;

    // Clear pending data before write (in case of error, we don't retry automatically)
    _pendingData = null;
    _pendingGameCode = null;

    try {
      await _firebaseService.updateTournament(
        gameCode: code,
        tournamentData: data,
      );

      // Update sync status - success!
      _retryCount = 0; // Reset retry count on success
      if (_hasUnsyncedChanges) {
        _hasUnsyncedChanges = false;
        onSyncStatusChanged?.call(false);
      }
    } catch (e) {
      print('⚠️ Error writing to Firebase: $e');

      // Restore pending data for retry
      _pendingData = data;
      _pendingGameCode = code;

      if (_retryCount < _maxRetries) {
        _retryCount++;
        // Exponential backoff: 2s, 4s, 8s
        final delay = Duration(seconds: 2 << (_retryCount - 1));
        print(
          '🔄 Retrying write in ${delay.inSeconds}s (attempt $_retryCount/$_maxRetries)',
        );
        _debounceTimer = Timer(delay, () => _executeWrite());
      } else {
        // Max retries exceeded - notify user
        _retryCount = 0;
        onWriteFailure?.call(
          'Failed to save changes. Please check your connection.',
        );

        // Keep showing sync indicator
        if (!_hasUnsyncedChanges) {
          _hasUnsyncedChanges = true;
          onSyncStatusChanged?.call(true);
        }
      }
    }
  }

  /// Dispose of the service and cancel any pending timers
  ///
  /// Note: This does NOT flush pending writes. Call flush() first if needed.
  void dispose() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    _pendingData = null;
    _pendingGameCode = null;
  }

  /// Dispose and flush any pending writes
  Future<void> disposeAndFlush() async {
    await flush();
    dispose();
  }

  // ============================================
  // Pass-through methods to underlying service
  // ============================================

  /// Create a new tournament (always immediate)
  Future<String> createTournament({
    required TournamentState tournamentData,
    required bool allowViewers,
    required bool allowEditors,
    String? editorPassword,
  }) {
    return _firebaseService.createTournament(
      tournamentData: tournamentData,
      allowViewers: allowViewers,
      allowEditors: allowEditors,
      editorPassword: editorPassword,
    );
  }

  /// Get tournament data (read operation)
  Future<Map<String, dynamic>?> getTournament(String gameCode) {
    return _firebaseService.getTournament(gameCode);
  }

  /// Listen to tournament updates (read operation)
  Stream<DocumentSnapshot<Map<String, dynamic>>> listenToTournament(
    String gameCode,
  ) {
    return _firebaseService.listenToTournament(gameCode);
  }

  /// Check if user can edit (permission check)
  bool canEdit({
    required String creatorId,
    required bool allowEditsByJoiners,
    required bool isJoiner,
  }) {
    return _firebaseService.canEdit(
      creatorId: creatorId,
      allowEditsByJoiners: allowEditsByJoiners,
      isJoiner: isJoiner,
    );
  }

  /// Check if tournament has expired
  bool isTournamentExpired(Map<String, dynamic> tournamentDoc) {
    return _firebaseService.isTournamentExpired(tournamentDoc);
  }

  /// Get tournament expiry date
  DateTime? getExpiryDate(Map<String, dynamic> tournamentDoc) {
    return _firebaseService.getExpiryDate(tournamentDoc);
  }

  /// Increment active connection count
  Future<bool> incrementConnection(String gameCode) {
    return _firebaseService.incrementConnection(gameCode);
  }

  /// Decrement active connection count
  Future<void> decrementConnection(String gameCode) {
    return _firebaseService.decrementConnection(gameCode);
  }

  /// Generate unique game code
  Future<String> generateUniqueGameCode() {
    return _firebaseService.generateUniqueGameCode();
  }
}
