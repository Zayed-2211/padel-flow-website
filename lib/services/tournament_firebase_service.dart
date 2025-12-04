import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_service.dart';
import '../main.dart';
import '../models/mixer_tournament_models.dart';

/// Service for managing tournament operations with Firestore
class TournamentFirebaseService {
  final FirebaseService _firebaseService = FirebaseService();
  
  /// Get Firestore instance (lazy access)
  FirebaseFirestore get _firestore => _firebaseService.firestore;

  /// Generate a unique 6-character uppercase alphanumeric game code
  Future<String> generateUniqueGameCode() async {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    
    while (true) {
      // Generate 6-character code
      final code = List.generate(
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
        final existing = await _firestore.collection('tournaments').doc(gameCode).get();
        if (!existing.exists) break;
        attempts++;
        if (attempts > 10) throw Exception('Failed to generate unique code');
      } while (true);
      
      // Get current user ID (optional - can be null for anonymous)
      final creatorId = _firebaseService.currentUserId;

      // Create tournament document
      await _firestore.collection('tournaments').doc(gameCode).set({
        'creatorId': creatorId,
        'allowViewers': allowViewers,
        'allowEditors': allowEditors,
        'editorPassword': editorPassword, // Store password if provided
        'createdAt': FieldValue.serverTimestamp(),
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
        'status': tournamentData.isTournamentActive ? 'in-progress' : 'finished',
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
      final doc = await _firestore.collection('tournaments').doc(gameCode).get();
      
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
  Stream<DocumentSnapshot<Map<String, dynamic>>> listenToTournament(String gameCode) {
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
}
