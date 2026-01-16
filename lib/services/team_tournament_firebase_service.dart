import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/team_tournament_models.dart';
import 'firebase_service.dart';
import 'team_tournament_code_generator.dart';
import '../config/online_tournament_config.dart';

/// Service for managing team tournament operations with Firestore
/// Uses 8-digit codes (XXXX-XXXX format) instead of 6-digit codes
class TeamMixerFirebaseService {
  final FirebaseService _firebaseService = FirebaseService();
  final TeamTournamentCodeGenerator _codeGenerator =
      TeamTournamentCodeGenerator();

  /// Get Firestore instance (lazy access)
  FirebaseFirestore get _firestore => _firebaseService.firestore;

  /// Create a new team tournament in Firestore
  ///
  /// Parameters:
  /// - tournamentData: The tournament state to save
  /// - allowViewers: If true, anyone with code can view (no password needed)
  /// - allowEditors: If true, anyone with code can edit (no password needed)
  /// - editorPassword: Optional password for editor access
  ///
  /// Password Logic (same as mixer tournaments):
  /// - No password: All joiners are editors
  /// - With password: Joiners without password are viewers, with password are editors
  Future<String> createTournament({
    required TeamTournamentState tournamentData,
    required bool allowViewers,
    required bool allowEditors,
    String? editorPassword,
  }) async {
    try {
      // Generate unique 8-digit code
      final gameCode = await _codeGenerator.generateTeamTournamentCode();

      // Get current user ID (optional - can be null for anonymous)
      final creatorId = _firebaseService.currentUserId;

      // Calculate max connections (expiry is set when tournament starts, not during draft)
      final maxConnections = OnlineTournamentConfig.getMaxConnectionsTeam(
        tournamentData.teams.length,
      );

      // Create tournament document in 'team_tournaments' collection
      // Note: expiresAt is NOT set here - it will be set when tournament starts
      await _firestore.collection('team_tournaments').doc(gameCode).set({
        'creatorId': creatorId,
        'allowViewers': allowViewers,
        'allowEditors': allowEditors,
        'editorPassword': editorPassword, // Store password if provided
        'createdAt': FieldValue.serverTimestamp(),
        'lastUpdated': FieldValue.serverTimestamp(),
        'maxConnections': maxConnections,
        'activeConnections': 0,
        'status': tournamentData.status,
        'tournamentType': tournamentData.tournamentType.toJson(),
        'tournamentData': tournamentData.toJson(),
      });

      return gameCode;
    } catch (e) {
      rethrow;
    }
  }

  /// Update an existing team tournament in Firestore
  Future<void> updateTournament({
    required String gameCode,
    required TeamTournamentState tournamentData,
  }) async {
    try {
      await _firestore.collection('team_tournaments').doc(gameCode).update({
        'tournamentData': tournamentData.toJson(),
        'lastUpdated': FieldValue.serverTimestamp(),
        'status': tournamentData.status,
      });
    } catch (e) {
      rethrow;
    }
  }

  /// Set the expiry timestamp when tournament starts (transitions from draft to active)
  /// This should be called when the tournament status changes from draft to in-progress
  Future<void> setTournamentExpiry(String gameCode) async {
    try {
      final expiresAt = OnlineTournamentConfig.getExpiryTimestamp();
      await _firestore.collection('team_tournaments').doc(gameCode).update({
        'expiresAt': Timestamp.fromDate(expiresAt),
        'startedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }

  /// Get a team tournament by game code (one-time fetch)
  Future<Map<String, dynamic>?> getTournament(String gameCode) async {
    try {
      final doc =
          await _firestore.collection('team_tournaments').doc(gameCode).get();

      if (!doc.exists) {
        return null;
      }

      return doc.data();
    } catch (e) {
      rethrow;
    }
  }

  /// Listen to real-time updates for a team tournament
  Stream<DocumentSnapshot> listenToTournament(String gameCode) {
    return _firestore.collection('team_tournaments').doc(gameCode).snapshots();
  }

  /// Check if a tournament code exists
  Future<bool> tournamentExists(String gameCode) async {
    try {
      final doc =
          await _firestore.collection('team_tournaments').doc(gameCode).get();
      return doc.exists;
    } catch (e) {
      return false;
    }
  }

  /// Determine if user can edit based on role and password
  ///
  /// Logic:
  /// - Creator always can edit
  /// - If no password set (hasPasswordSet = false): all joiners can edit when allowEditors is true
  /// - If password set (hasPasswordSet = true): only joiners with correct password can edit
  bool canEdit({
    required String? creatorId,
    required bool allowEditors,
    required bool isJoiner,
    required bool hasCorrectPassword,
    bool hasPasswordSet = true, // Defaults to true for backward compatibility
  }) {
    final currentUserId = _firebaseService.currentUserId;

    // Creator always has edit rights
    if (creatorId != null && currentUserId == creatorId) {
      return true;
    }

    // If joiner and allowEditors is enabled
    if (isJoiner && allowEditors) {
      // If no password is set, everyone can edit
      if (!hasPasswordSet) {
        return true;
      }
      // If password is set, only those with correct password can edit
      if (hasCorrectPassword) {
        return true;
      }
    }

    return false;
  }

  /// Determine if user can view
  ///
  /// Logic:
  /// - Creator always can view
  /// - If allowViewers is true: anyone can view
  /// - If password is set: anyone can view (viewers without password, editors with password)
  bool canView({required String? creatorId, required bool allowViewers}) {
    final currentUserId = _firebaseService.currentUserId;

    // Creator always has view rights
    if (creatorId != null && currentUserId == creatorId) {
      return true;
    }

    // If allowViewers is true, anyone can view
    if (allowViewers) {
      return true;
    }

    return false;
  }

  /// Validate editor password
  bool validatePassword({
    required String? storedPassword,
    required String? enteredPassword,
  }) {
    // If no password is set, no validation needed
    if (storedPassword == null || storedPassword.isEmpty) {
      return true;
    }

    // If password is set, check if entered password matches
    return storedPassword == enteredPassword;
  }

  /// Delete a team tournament (admin only)
  Future<void> deleteTournament(String gameCode) async {
    try {
      await _firestore.collection('team_tournaments').doc(gameCode).delete();
    } catch (e) {
      rethrow;
    }
  }

  /// Get all tournaments created by current user
  Future<List<Map<String, dynamic>>> getUserTournaments() async {
    try {
      final currentUserId = _firebaseService.currentUserId;
      if (currentUserId == null) {
        return [];
      }

      final querySnapshot =
          await _firestore
              .collection('team_tournaments')
              .where('creatorId', isEqualTo: currentUserId)
              .orderBy('createdAt', descending: true)
              .get();

      return querySnapshot.docs.map((doc) {
        final data = doc.data();
        data['code'] = doc.id; // Add the code to the data
        return data;
      }).toList();
    } catch (e) {
      return [];
    }
  }

  /// Update match result in tournament
  Future<void> updateMatchResult({
    required String gameCode,
    required TeamMatch updatedMatch,
    required TeamTournamentState updatedTournament,
  }) async {
    try {
      await updateTournament(
        gameCode: gameCode,
        tournamentData: updatedTournament,
      );
    } catch (e) {
      rethrow;
    }
  }

  /// Check if tournament has expired
  bool isTournamentExpired(Map<String, dynamic> tournamentDoc) {
    final expiresAtTimestamp = tournamentDoc['expiresAt'] as Timestamp?;
    if (expiresAtTimestamp == null)
      return false; // Legacy tournaments don't expire
    return OnlineTournamentConfig.isExpired(expiresAtTimestamp.toDate());
  }

  /// Get tournament expiry date
  DateTime? getExpiryDate(Map<String, dynamic> tournamentDoc) {
    final expiresAtTimestamp = tournamentDoc['expiresAt'] as Timestamp?;
    return expiresAtTimestamp?.toDate();
  }

  /// Increment active connection count
  Future<bool> incrementConnection(String gameCode) async {
    try {
      final docRef = _firestore.collection('team_tournaments').doc(gameCode);

      return await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(docRef);
        if (!snapshot.exists) return false;

        final data = snapshot.data()!;
        final currentConnections = (data['activeConnections'] as int?) ?? 0;
        final maxConnections = (data['maxConnections'] as int?) ?? 10;
        final creatorId = data['creatorId'] as String?;
        final currentUserId = _firebaseService.currentUserId;

        // Creator always gets in
        final isCreator = creatorId != null && currentUserId == creatorId;

        if (!isCreator && currentConnections >= maxConnections) {
          return false; // Connection limit reached
        }

        transaction.update(docRef, {
          'activeConnections': currentConnections + 1,
        });

        return true;
      });
    } catch (e) {
      return false;
    }
  }

  /// Decrement active connection count
  Future<void> decrementConnection(String gameCode) async {
    try {
      final docRef = _firestore.collection('team_tournaments').doc(gameCode);

      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(docRef);
        if (!snapshot.exists) return;

        final data = snapshot.data()!;
        final currentConnections = (data['activeConnections'] as int?) ?? 0;

        if (currentConnections > 0) {
          transaction.update(docRef, {
            'activeConnections': currentConnections - 1,
          });
        }
      });
    } catch (e) {
      // Silently fail - connection count is best-effort
    }
  }
}
