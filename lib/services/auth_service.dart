import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Authentication service for Email/Password authentication
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Get current user email
  String? get currentUserEmail => _auth.currentUser?.email;

  // Get current user display name
  String? get currentUserName => _auth.currentUser?.displayName;

  // Check if user is signed in with email/password (not anonymous)
  bool get isSignedIn => _auth.currentUser != null && !(_auth.currentUser?.isAnonymous ?? true);

  // Stream of auth state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<User?> getFreshUser() async {
    await _auth.currentUser?.reload();
    return _auth.currentUser;
  }

  /// Sign up with email and password
  Future<UserCredential?> signUpWithEmail(
    String email,
    String password,
    String displayName, {
    int? age,
    String? gender,
  }) async {
    try {
      // If currently signed in anonymously, delete the anonymous account first
      if (_auth.currentUser != null && _auth.currentUser!.isAnonymous) {
        await _auth.currentUser!.delete();
      }
      
      final UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Update display name
      await userCredential.user?.updateDisplayName(displayName);
      await userCredential.user?.reload();

      // Create user document in Firestore with profile data
      await _createOrUpdateUserDocument(
        userCredential.user!,
        age: age,
        gender: gender,
      );

      return userCredential;
    } on FirebaseAuthException catch (e) {
      print('Error signing up: ${e.message}');
      rethrow;
    }
  }

  /// Sign in with email and password
  Future<UserCredential?> signInWithEmail(String email, String password) async {
    try {
      // If currently signed in anonymously, sign out first
      if (_auth.currentUser != null && _auth.currentUser!.isAnonymous) {
        await _auth.signOut();
      }
      
      final UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Reload user to get fresh data
      await userCredential.user?.reload();
      
      // Update last sign in
      await _createOrUpdateUserDocument(userCredential.user!);

      return userCredential;
    } on FirebaseAuthException catch (e) {
      print('Error signing in: ${e.message}');
      rethrow;
    }
  }

  /// Sign out
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      print('Error signing out: $e');
      rethrow;
    }
  }

  /// Create or update user document in Firestore
  Future<void> _createOrUpdateUserDocument(
    User user, {
    int? age,
    String? gender,
  }) async {
    try {
      final userEmail = user.email;
      if (userEmail == null) return;
      final userDoc = _firestore.collection('users').doc(userEmail);
      final docSnapshot = await userDoc.get();

      final userData = {
        'email': user.email,
        'displayName': user.displayName,
        'photoURL': user.photoURL,
        'lastSignIn': FieldValue.serverTimestamp(),
      };

      if (!docSnapshot.exists) {
        // New user - create document with profile data
        userData['createdAt'] = FieldValue.serverTimestamp();
        userData['tournaments'] = [];
        if (age != null) userData['age'] = age;
        if (gender != null) userData['gender'] = gender;
        await userDoc.set(userData);
      } else {
        // Existing user - update last sign in
        await userDoc.update(userData);
      }
    } catch (e) {
      print('Error creating/updating user document: $e');
      // Don't rethrow - user is still signed in even if Firestore fails
    }
  }

  /// Add tournament to user's list
  Future<void> addTournamentToUser(String tournamentId, String role, String tournamentType) async {
    if (!isSignedIn) return;

    try {
      final userEmail = currentUser!.email;
      if (userEmail == null) return;
      final userDoc = _firestore.collection('users').doc(userEmail);
      
      await userDoc.update({
        'tournaments': FieldValue.arrayUnion([
          {
            'tournamentId': tournamentId,
            'role': role, // 'admin', 'editor', or 'viewer'
            'type': tournamentType, // 'mixer' or 'team'
            'joinedAt': FieldValue.serverTimestamp(),
          }
        ]),
      });
    } catch (e) {
      print('Error adding tournament to user: $e');
      // Don't rethrow - tournament still works without user sync
    }
  }

  /// Get user's tournaments
  Future<List<Map<String, dynamic>>> getUserTournaments() async {
    if (!isSignedIn) return [];

    try {
      final userEmail = currentUser!.email;
      if (userEmail == null) return [];
      final userDoc = await _firestore.collection('users').doc(userEmail).get();
      
      if (!userDoc.exists) return [];

      final data = userDoc.data();
      if (data == null || !data.containsKey('tournaments')) return [];

      return List<Map<String, dynamic>>.from(data['tournaments'] ?? []);
    } catch (e) {
      print('Error getting user tournaments: $e');
      return [];
    }
  }

  /// Remove tournament from user's list
  Future<void> removeTournamentFromUser(String tournamentId) async {
    if (!isSignedIn) return;

    try {
      final userEmail = currentUser!.email;
      if (userEmail == null) return;
      final userDoc = _firestore.collection('users').doc(userEmail);
      final docSnapshot = await userDoc.get();
      
      if (!docSnapshot.exists) return;

      final data = docSnapshot.data();
      if (data == null || !data.containsKey('tournaments')) return;

      final tournaments = List<Map<String, dynamic>>.from(data['tournaments'] ?? []);
      tournaments.removeWhere((t) => t['tournamentId'] == tournamentId);

      await userDoc.update({'tournaments': tournaments});
    } catch (e) {
      print('Error removing tournament from user: $e');
    }
  }
}
