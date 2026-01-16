import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_service.dart';
import '../main.dart';
import '../models/mixer_tournament_models.dart';
import '../config/online_tournament_config.dart';

/// Service for managing tournament operations with Firestore
class MixerFirebaseService {
  final FirebaseService _firebaseService = FirebaseService();

  /// Get Firestore instance (lazy access)
  FirebaseFirestore get _firestore => _firebaseService.firestore;

  /// Generate a unique 6-character uppercase alphanumeric game code
  Future<String> generateUniqueGameCode() async {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();

    while (true) {
      // Generate 6-character code
      final code =
          List.generate(
            6,
            (index) => chars[random.nextInt(chars.length)],
          ).join();

      // Check if code already exists
      final doc = await _firestore.collection('tournaments').doc(code).get();

      if (!doc.exists) {
        return code; // Unique code found
      }

      // If exists, loop will generate a new one
    }
  }

  /// Create a new tournament in Firestore
  Future<String> createTournament({
    required TournamentState tournamentData,
    required bool allowViewers,
    required bool allowEditors,
    String? editorPassword,
  }) async {
    try {
      // Generate unique game code - ensure it's unique
      String gameCode;
      int attempts = 0;
      do {
        gameCode = await generateUniqueGameCode();
        final existing =
            await _firestore.collection('tournaments').doc(gameCode).get();
        if (!existing.exists) break;
        attempts++;
        if (attempts > 10) throw Exception('Failed to generate unique code');
      } while (true);

      // Get current user ID (optional - can be null for anonymous)
      final creatorId = _firebaseService.currentUserId;

      // Calculate expiry and max connections
      final expiresAt = OnlineTournamentConfig.getExpiryTimestamp();
      final maxConnections = OnlineTournamentConfig.getMaxConnectionsMixer(
        tournamentData.players.length,
      );

      // Create tournament document
      await _firestore.collection('tournaments').doc(gameCode).set({
        'creatorId': creatorId,
        'allowViewers': allowViewers,
        'allowEditors': allowEditors,
        'editorPassword': editorPassword, // Store password if provided
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(expiresAt),
        'maxConnections': maxConnections,
        'activeConnections': 0,
        'status': 'in-progress',
        'tournamentData': tournamentData.toJson(),
      });

      print('Tournament created with code: $gameCode');
      return gameCode;
    } catch (e) {
      print('Error creating tournament: $e');
      rethrow;
    }
  }

  /// Update an existing tournament in Firestore
  Future<void> updateTournament({
    required String gameCode,
    required TournamentState tournamentData,
  }) async {
    try {
      await _firestore.collection('tournaments').doc(gameCode).update({
        'tournamentData': tournamentData.toJson(),
        'status':
            tournamentData.isTournamentActive ? 'in-progress' : 'finished',
      });

      print('Tournament $gameCode updated');
    } catch (e) {
      print('Error updating tournament: $e');
      rethrow;
    }
  }

  /// Get a tournament by game code (one-time fetch)
  Future<Map<String, dynamic>?> getTournament(String gameCode) async {
    try {
      final doc =
          await _firestore.collection('tournaments').doc(gameCode).get();

      if (!doc.exists) {
        return null;
      }

      return doc.data();
    } catch (e) {
      print('Error getting tournament: $e');
      rethrow;
    }
  }

  /// Listen to real-time updates for a tournament
  Stream<DocumentSnapshot<Map<String, dynamic>>> listenToTournament(
    String gameCode,
  ) {
    return _firestore.collection('tournaments').doc(gameCode).snapshots();
  }

  /// Check if current user can edit a tournament
  bool canEdit({
    required String creatorId,
    required bool allowEditsByJoiners,
    required bool isJoiner,
  }) {
    final currentUserId = _firebaseService.currentUserId;

    // Creator can always edit
    if (currentUserId == creatorId) {
      return true;
    }

    // Joiners can edit if allowed
    if (isJoiner && allowEditsByJoiners) {
      return true;
    }

    return false;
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
      final docRef = _firestore.collection('tournaments').doc(gameCode);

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
      print('Error incrementing connection: $e');
      return false;
    }
  }

  /// Decrement active connection count
  Future<void> decrementConnection(String gameCode) async {
    try {
      final docRef = _firestore.collection('tournaments').doc(gameCode);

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
      print('Error decrementing connection: $e');
    }
  }
  /// Delete a tournament from Firestore (Creator/Admin only)
  Future<void> deleteTournament(String gameCode) async {
    try {
      await _firestore.collection('tournaments').doc(gameCode).delete();
      print('Tournament $gameCode deleted from Firestore');
    } catch (e) {
      print('Error deleting tournament: $e');
      rethrow;
    }
  }

  /// Check if a tournament exists in Firestore
  Future<bool> checkTournamentExists(String gameCode) async {
    try {
      final doc =
          await _firestore.collection('tournaments').doc(gameCode).get();
      return doc.exists;
    } catch (e) {
      print('Error checking tournament existence: $e');
      return false;
    }
  }
}
