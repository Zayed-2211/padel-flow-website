import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_service.dart';

/// Service for generating unique 8-digit team tournament codes
class TeamTournamentCodeGenerator {
  final FirebaseService _firebaseService = FirebaseService();

  /// Get Firestore instance
  FirebaseFirestore get _firestore => _firebaseService.firestore;

  /// Generate a unique 8-character tournament code in format XXXX-XXXX
  /// 
  /// Uses uppercase letters and numbers only, excluding confusing characters (0, O, I, 1)
  /// Checks uniqueness in Firestore and retries up to 10 times if collision occurs
  /// 
  /// Returns: 8-digit code in format XXXX-XXXX
  /// Throws: Exception if unable to generate unique code after 10 attempts
  Future<String> generateTeamTournamentCode() async {
    const characters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // Exclude 0, O, I, 1
    final random = Random();
    const maxAttempts = 10;

    for (int attempt = 0; attempt < maxAttempts; attempt++) {
      // Generate 8 random characters
      final part1 = List.generate(
        4,
        (index) => characters[random.nextInt(characters.length)],
      ).join();

      final part2 = List.generate(
        4,
        (index) => characters[random.nextInt(characters.length)],
      ).join();

      final code = '$part1-$part2';

      // Check if code already exists in Firestore
      try {
        final doc = await _firestore
            .collection('team_tournaments')
            .doc(code)
            .get();

        if (!doc.exists) {
          print('✅ Generated unique team tournament code: $code');
          return code;
        }

        print('⚠️ Code collision detected: $code (attempt ${attempt + 1}/$maxAttempts)');
      } catch (e) {
        print('❌ Error checking code uniqueness: $e');
        // If Firestore is unavailable, still return the code
        // It will be validated when creating the tournament
        if (attempt == maxAttempts - 1) {
          print('⚠️ Firestore unavailable, returning code without uniqueness check');
          return code;
        }
      }
    }

    throw Exception(
        'Failed to generate unique tournament code after $maxAttempts attempts');
  }

  /// Validate tournament code format
  /// 
  /// Returns: true if code matches XXXX-XXXX format with valid characters
  bool isValidCodeFormat(String code) {
    // Check format: XXXX-XXXX (4 chars, hyphen, 4 chars)
    final regex = RegExp(r'^[A-Z2-9]{4}-[A-Z2-9]{4}$');
    return regex.hasMatch(code);
  }

  /// Check if a tournament code exists in Firestore
  /// 
  /// Returns: true if code exists, false otherwise
  Future<bool> codeExists(String code) async {
    try {
      final doc = await _firestore
          .collection('team_tournaments')
          .doc(code)
          .get();
      return doc.exists;
    } catch (e) {
      print('Error checking if code exists: $e');
      rethrow;
    }
  }
}
