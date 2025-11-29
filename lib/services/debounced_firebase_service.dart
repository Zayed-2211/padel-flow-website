import 'dart:async';
import '../models/team_tournament_models.dart';
import 'team_tournament_firebase_service.dart';

/// A wrapper service that provides debounced Firebase writes
/// to reduce the number of write operations and costs.
///
/// Usage:
/// 1. Call `debouncedUpdate()` for non-critical updates (status changes, etc.)
/// 2. Call `immediateUpdate()` for critical updates (match results, etc.)
/// 3. Call `flush()` before navigation or dispose to ensure pending writes complete
class DebouncedFirebaseService {
  final TeamTournamentFirebaseService _firebaseService;

  /// Default debounce duration (2 seconds)
  static const Duration defaultDebounceDuration = Duration(seconds: 2);

  /// Debounce timer
  Timer? _debounceTimer;

  /// Pending tournament data to write
  TeamTournamentState? _pendingData;
  String? _pendingGameCode;

  /// Flag to track if there are unsynced changes
  bool _hasUnsyncedChanges = false;

  /// Callback for when sync status changes
  final void Function(bool hasUnsyncedChanges)? onSyncStatusChanged;

  /// Debounce duration
  final Duration debounceDuration;

  DebouncedFirebaseService({
    TeamTournamentFirebaseService? firebaseService,
    this.onSyncStatusChanged,
    this.debounceDuration = defaultDebounceDuration,
  }) : _firebaseService = firebaseService ?? TeamTournamentFirebaseService();

  /// Whether there are pending changes that haven't been synced
  bool get hasUnsyncedChanges => _hasUnsyncedChanges;

  /// Schedule a debounced update to Firebase
  ///
  /// Multiple calls within the debounce duration will be batched into one write.
  /// This is ideal for rapid changes like status updates.
  void debouncedUpdate({
    required String gameCode,
    required TeamTournamentState tournamentData,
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

    // Start new timer
    _debounceTimer = Timer(debounceDuration, () {
      _executeWrite();
    });
  }

  /// Perform an immediate update to Firebase
  ///
  /// Use this for critical updates that must be synced immediately,
  /// such as match results or tournament completion.
  Future<void> immediateUpdate({
    required String gameCode,
    required TeamTournamentState tournamentData,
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

      // Update sync status
      if (_hasUnsyncedChanges) {
        _hasUnsyncedChanges = false;
        onSyncStatusChanged?.call(false);
      }
    } catch (e) {
      // Restore pending data on error so it can be retried
      _pendingData = data;
      _pendingGameCode = code;
      rethrow;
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
    required TeamTournamentState tournamentData,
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
  Stream listenToTournament(String gameCode) {
    return _firebaseService.listenToTournament(gameCode);
  }

  /// Check if tournament exists (read operation)
  Future<bool> tournamentExists(String gameCode) {
    return _firebaseService.tournamentExists(gameCode);
  }

  /// Delete tournament (always immediate)
  Future<void> deleteTournament(String gameCode) {
    return _firebaseService.deleteTournament(gameCode);
  }

  /// Get user tournaments (read operation)
  Future<List<Map<String, dynamic>>> getUserTournaments() {
    return _firebaseService.getUserTournaments();
  }

  /// Permission check methods
  bool canEdit({
    required String? creatorId,
    required bool allowEditors,
    required bool isJoiner,
    required bool hasCorrectPassword,
  }) {
    return _firebaseService.canEdit(
      creatorId: creatorId,
      allowEditors: allowEditors,
      isJoiner: isJoiner,
      hasCorrectPassword: hasCorrectPassword,
    );
  }

  bool canView({required String? creatorId, required bool allowViewers}) {
    return _firebaseService.canView(
      creatorId: creatorId,
      allowViewers: allowViewers,
    );
  }

  bool validatePassword({
    required String? storedPassword,
    required String? enteredPassword,
  }) {
    return _firebaseService.validatePassword(
      storedPassword: storedPassword,
      enteredPassword: enteredPassword,
    );
  }
}
