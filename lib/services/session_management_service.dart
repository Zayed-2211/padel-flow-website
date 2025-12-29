import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service to manage single active session per user account
/// Prevents multiple users from using the same account simultaneously
class SessionManagementService {
  static final SessionManagementService _instance =
      SessionManagementService._internal();
  factory SessionManagementService() => _instance;
  SessionManagementService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static const String _sessionTokenKey = 'session_token';
  static const String _sessionCollection = 'user_sessions';

  String? _currentSessionToken;

  /// Generate a unique session token
  String _generateSessionToken() {
    final random = Random.secure();
    final values = List<int>.generate(32, (i) => random.nextInt(256));
    return values.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Get the current user's email (used as document ID)
  String? get _userEmail => _auth.currentUser?.email;

  /// Check if user is signed in (not anonymous)
  bool get _isSignedIn =>
      _auth.currentUser != null && !(_auth.currentUser?.isAnonymous ?? true);

  /// Create a new session when user logs in
  /// Returns the session token
  Future<String?> createSession() async {
    if (!_isSignedIn || _userEmail == null) return null;

    try {
      // Generate new session token
      _currentSessionToken = _generateSessionToken();

      // Store in Firebase
      await _firestore.collection(_sessionCollection).doc(_userEmail).set({
        'sessionToken': _currentSessionToken,
        'createdAt': FieldValue.serverTimestamp(),
        'lastActive': FieldValue.serverTimestamp(),
        'deviceInfo': await _getDeviceInfo(),
      });

      // Store locally
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_sessionTokenKey, _currentSessionToken!);

      if (kDebugMode) {
        print('🔐 Session created for ${_userEmail}');
      }

      return _currentSessionToken;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error creating session: $e');
      }
      return null;
    }
  }

  /// Validate current session against Firebase
  /// Returns true if session is valid, false if another device logged in
  Future<SessionValidationResult> validateSession() async {
    if (!_isSignedIn || _userEmail == null) {
      return SessionValidationResult.notSignedIn;
    }

    try {
      // Get local session token
      final prefs = await SharedPreferences.getInstance();
      final localToken = prefs.getString(_sessionTokenKey);

      if (localToken == null) {
        // No local token - this is a fresh login, create session
        await createSession();
        return SessionValidationResult.valid;
      }

      // Get remote session token
      final doc =
          await _firestore.collection(_sessionCollection).doc(_userEmail).get();

      if (!doc.exists) {
        // No remote session - create one
        await createSession();
        return SessionValidationResult.valid;
      }

      final remoteToken = doc.data()?['sessionToken'] as String?;

      if (remoteToken == null) {
        // No remote token - create session
        await createSession();
        return SessionValidationResult.valid;
      }

      // Compare tokens
      if (localToken == remoteToken) {
        // Session is valid - update last active
        await _updateLastActive();
        return SessionValidationResult.valid;
      } else {
        // Another device logged in - session invalid
        if (kDebugMode) {
          print('⚠️ Session invalidated - another device logged in');
        }
        return SessionValidationResult.invalidatedByAnotherDevice;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error validating session: $e');
      }
      // On error, allow access (fail open for better UX)
      return SessionValidationResult.valid;
    }
  }

  /// Update last active timestamp
  Future<void> _updateLastActive() async {
    if (!_isSignedIn || _userEmail == null) return;

    try {
      await _firestore.collection(_sessionCollection).doc(_userEmail).update({
        'lastActive': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      // Ignore errors - not critical
    }
  }

  /// Clear session on logout
  Future<void> clearSession() async {
    try {
      // Clear local token
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_sessionTokenKey);

      // Clear remote session if signed in
      if (_isSignedIn && _userEmail != null) {
        await _firestore
            .collection(_sessionCollection)
            .doc(_userEmail)
            .delete();
      }

      _currentSessionToken = null;

      if (kDebugMode) {
        print('🔓 Session cleared');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error clearing session: $e');
      }
    }
  }

  /// Force logout - clears session and signs out
  Future<void> forceLogout() async {
    await clearSession();
    await _auth.signOut();
  }

  /// Get device info for logging purposes
  Future<Map<String, dynamic>> _getDeviceInfo() async {
    return {
      'platform': defaultTargetPlatform.toString(),
      'timestamp': DateTime.now().toIso8601String(),
    };
  }

  /// Check if session is valid (sync version using cached token)
  bool get hasLocalSession => _currentSessionToken != null;
}

/// Result of session validation
enum SessionValidationResult {
  /// Session is valid
  valid,

  /// Session was invalidated by another device logging in
  invalidatedByAnotherDevice,

  /// User is not signed in
  notSignedIn,
}
