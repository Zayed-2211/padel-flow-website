import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Authentication service for Google Sign-In
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Get current user email
  String? get currentUserEmail => _auth.currentUser?.email;

  // Get current user display name
  String? get currentUserName => _auth.currentUser?.displayName;

  // Check if user is signed in
  bool get isSignedIn => _auth.currentUser != null;

  // Stream of auth state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Sign in with Google
  Future<UserCredential?> signInWithGoogle() async {
    try {
      // Trigger the authentication flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        // User canceled the sign-in
        return null;
      }

      // Obtain the auth details from the request
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      // Create a new credential
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in to Firebase with the Google credential
      final UserCredential userCredential = await _auth.signInWithCredential(credential);

      // Create or update user document in Firestore
      await _createOrUpdateUserDocument(userCredential.user!);

      return userCredential;
    } catch (e) {
      print('Error signing in with Google: $e');
      rethrow;
    }
  }

  /// Sign out
  Future<void> signOut() async {
    try {
      await Future.wait([
        _auth.signOut(),
        _googleSignIn.signOut(),
      ]);
    } catch (e) {
      print('Error signing out: $e');
      rethrow;
    }
  }

  /// Create or update user document in Firestore
  Future<void> _createOrUpdateUserDocument(User user) async {
    try {
      final userDoc = _firestore.collection('users').doc(user.uid);
      final docSnapshot = await userDoc.get();

      final userData = {
        'email': user.email,
        'displayName': user.displayName,
        'photoURL': user.photoURL,
        'lastSignIn': FieldValue.serverTimestamp(),
      };

      if (!docSnapshot.exists) {
        // New user - create document
        userData['createdAt'] = FieldValue.serverTimestamp();
        userData['tournaments'] = [];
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
      final userDoc = _firestore.collection('users').doc(currentUser!.uid);
      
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
      final userDoc = await _firestore.collection('users').doc(currentUser!.uid).get();
      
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
      final userDoc = _firestore.collection('users').doc(currentUser!.uid);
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
