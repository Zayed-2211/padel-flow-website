import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/pro_provider.dart';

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

  /// Create a new session with device limit enforcement
  Future<String?> createSession(int maxDevices) async {
    if (!_isSignedIn || _userEmail == null) return null;

    try {
      final docRef = _firestore.collection(_sessionCollection).doc(_userEmail);
      final doc = await docRef.get();

      List<dynamic> activeSessions = [];
      if (doc.exists && doc.data()!.containsKey('active_sessions')) {
        activeSessions = List.from(doc.data()!['active_sessions']);
      }

      // Generate new token
      _currentSessionToken = _generateSessionToken();
      final newSession = {
        'token': _currentSessionToken,
        'createdAt': DateTime.now().toIso8601String(),
        'lastActive': DateTime.now().toIso8601String(),
        'deviceInfo': await _getDeviceInfo(),
      };

      // Add new session
      activeSessions.add(newSession);

      // Enforce limit: Remove oldest sessions if over limit
      // Sort by lastActive descending (newest first) to easily keep top N
      activeSessions.sort((a, b) {
         final timeA = DateTime.tryParse(a['lastActive']) ?? DateTime.now();
         final timeB = DateTime.tryParse(b['lastActive']) ?? DateTime.now();
         return timeB.compareTo(timeA); 
      });

      if (maxDevices > -1 && activeSessions.length > maxDevices) {
        // Keep only the most recent 'maxDevices' sessions, ensuring the *new* one is kept 
        // (it should be at top since lastActive is now).
        // Actually, we just added it, so it's fresh.
        activeSessions = activeSessions.sublist(0, maxDevices);
      }
      
      // Ensure our new session is still in list (it should be since it's newest)
      final sessionExists = activeSessions.any((s) => s['token'] == _currentSessionToken);
      if (!sessionExists && activeSessions.isNotEmpty) {
          // Edge case: if sorting failed or something, force replace last one
          activeSessions.removeLast();
          activeSessions.add(newSession);
      }

      // Save back to Firestore
      await docRef.set({
        'active_sessions': activeSessions,
        'lastUpdated': FieldValue.serverTimestamp(),
      }); // Use set with merge if we wanted partial updates, but here we rewrite the list

      // Store locally
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_sessionTokenKey, _currentSessionToken!);

      if (kDebugMode) {
        print('🔐 Session created. Active sessions: ${activeSessions.length}');
      }

      return _currentSessionToken;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error creating session: $e');
      }
      return null;
    }
  }

  /// Validate current session against Firebase list
  Future<SessionValidationResult> validateSession(int maxDevices) async {
    if (!_isSignedIn || _userEmail == null) {
      return SessionValidationResult.notSignedIn;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final localToken = prefs.getString(_sessionTokenKey);

      if (localToken == null) {
        await createSession(maxDevices);
        return SessionValidationResult.valid;
      }

      final doc = await _firestore.collection(_sessionCollection).doc(_userEmail).get();

      if (!doc.exists) {
        await createSession(maxDevices);
        return SessionValidationResult.valid;
      }
      
      // legacy support: check if doc has old 'sessionToken' field
      if (doc.data()!.containsKey('sessionToken')) {
          // Migrating from old single-session structure
          // Wipe it and create new
          await createSession(maxDevices);
          return SessionValidationResult.valid;
      }

      final List<dynamic> sessions = 
          doc.data()!.containsKey('active_sessions') 
          ? List.from(doc.data()!['active_sessions']) 
          : [];

      // Check if our token exists in the list
      final matchingSessionIndex = sessions.indexWhere((s) => s['token'] == localToken);

      if (matchingSessionIndex != -1) {
        // Valid. Update its lastActive time.
        sessions[matchingSessionIndex]['lastActive'] = DateTime.now().toIso8601String();
        // Update Firestore asynchronously
        _updateSessionsList(sessions);
        return SessionValidationResult.valid;
      } else {
        // Token not found in active list -> KICKED
        if (kDebugMode) {
            print('⚠️ Session invalidated - device limit exceeded');
        }
        return SessionValidationResult.invalidatedByAnotherDevice;
      }
    } catch (e) {
      if (kDebugMode) print('❌ Error validating session: $e');
      return SessionValidationResult.valid; // Fail open
    }
  }

  Future<void> _updateSessionsList(List<dynamic> sessions) async {
      try {
        await _firestore.collection(_sessionCollection).doc(_userEmail).update({
            'active_sessions': sessions,
            'lastUpdated': FieldValue.serverTimestamp(),
        });
      } catch (e) {}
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
