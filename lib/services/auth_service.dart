import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'session_management_service.dart';

/// Result of Google Sign-In attempt
class GoogleSignInResult {
  final bool success;
  final bool isNewUser;
  final String? errorMessage;
  
  GoogleSignInResult({
    required this.success,
    this.isNewUser = false,
    this.errorMessage,
  });
}

/// Authentication service for Email/Password and Google authentication
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final SessionManagementService _sessionService = SessionManagementService();
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Get current user email
  String? get currentUserEmail => _auth.currentUser?.email;

  // Get current user display name
  String? get currentUserName => _auth.currentUser?.displayName;

  // Check if user is signed in with email/password (not anonymous)
  bool get isSignedIn =>
      _auth.currentUser != null && !(_auth.currentUser?.isAnonymous ?? true);

  // Stream of auth state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<User?> getFreshUser() async {
    await _auth.currentUser?.reload();
    return _auth.currentUser;
  }

  /// Sign in with Google
  /// Returns GoogleSignInResult with isNewUser flag to trigger profile completion
  Future<GoogleSignInResult> signInWithGoogle() async {
    try {
      // If currently signed in anonymously, sign out first
      if (_auth.currentUser != null && _auth.currentUser!.isAnonymous) {
        await _auth.signOut();
      }

      // Trigger Google Sign-In flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      
      if (googleUser == null) {
        // User cancelled the sign-in
        return GoogleSignInResult(success: false, errorMessage: 'Sign-in cancelled');
      }

      // Get Google authentication tokens
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      // Create Firebase credential
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in to Firebase with Google credential
      final UserCredential userCredential = await _auth.signInWithCredential(credential);
      
      // Check if this is a new user (no Firestore document yet)
      final isNewUser = await _checkIfNewUser(userCredential.user!);

      if (!isNewUser) {
        // Existing user - update last sign in and create session
        await _createOrUpdateUserDocument(userCredential.user!);
        
        // Determine max devices from Firestore
        int maxDevices = 1;
        try {
          final doc = await _firestore.collection('users').doc(userCredential.user!.email).get();
          if (doc.exists) {
            final data = doc.data()!;
            final role = data['role'] ?? 'user';
            final subscription = data['subscription'] ?? 'free';
            
            if (role == 'admin') {
              maxDevices = -1;
            } else if (subscription == 'pro') {
              maxDevices = 2;
            }
          }
        } catch (e) {
          print('Error fetching user limit: $e');
        }

        await _sessionService.createSession(maxDevices);
      }

      return GoogleSignInResult(success: true, isNewUser: isNewUser);
    } catch (e) {
      print('Error signing in with Google: $e');
      // Use ErrorHandlingUtils (will need import) but for now just return the message
      // formatting will be done in UI or here? 
      // The plan said "Integrate ErrorHandlingUtils in _LoginDialog", so maybe we just return the raw error here 
      // BUT the plan also said "Update signInWithGoogle to provide more detailed error information".
      // Let's keep it returning generic result for now but improved.
      return GoogleSignInResult(success: false, errorMessage: e.toString());
    }
  }

  /// Complete profile for Google Sign-In users
  /// Called after user fills in name, birthdate, gender
  Future<bool> completeGoogleSignUpProfile({
    required String displayName,
    DateTime? birthdate,
    String? gender,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      // Update display name in Firebase Auth
      await user.updateDisplayName(displayName);
      await user.reload();



      // Create Firestore document with profile data
      await _createOrUpdateUserDocument(
        _auth.currentUser!,
        birthdate: birthdate,
        gender: gender,
        forceCreate: true,
      );

      // Create session
      await _sessionService.createSession(1); // Default to free tier

      return true;
    } catch (e) {
      print('Error completing Google profile: $e');
      return false;
    }
  }

  Future<void> updateDisplayName(String displayName) async {
    final user = _auth.currentUser;
    if (user != null) {
      await user.updateDisplayName(displayName);
      await user.reload();
      // Update Firestore as well
      await _firestore
        .collection('users')
        .doc(user.email)
        .set({'displayName': displayName}, SetOptions(merge: true));
    }
  }

  /// Check if user has a Firestore profile (new user detection)
  Future<bool> _checkIfNewUser(User user) async {
    try {
      final userEmail = user.email;
      if (userEmail == null) return true;
      
      final doc = await _firestore.collection('users').doc(userEmail).get();
      return !doc.exists;
    } catch (e) {
      print('Error checking new user: $e');
      return true; // Assume new user if check fails
    }
  }

  /// Sign out from Google as well
  Future<void> signOutGoogle() async {
    try {
      await _googleSignIn.signOut();
    } catch (e) {
      print('Error signing out from Google: $e');
    }
  }

  /// Sign up with email and password
  Future<UserCredential?> signUpWithEmail(
    String email,
    String password,
    String displayName, {
    DateTime? birthdate,
    String? gender,
  }) async {
    try {
      // If currently signed in anonymously, delete the anonymous account first
      if (_auth.currentUser != null && _auth.currentUser!.isAnonymous) {
        await _auth.currentUser!.delete();
      }

      final UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);

      // Update display name
      await userCredential.user?.updateDisplayName(displayName);
      await userCredential.user?.reload();

      // Create user document in Firestore with profile data
      await _createOrUpdateUserDocument(
        userCredential.user!,
        birthdate: birthdate,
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

      final UserCredential userCredential = await _auth
          .signInWithEmailAndPassword(email: email, password: password);

      // Reload user to get fresh data
      await userCredential.user?.reload();

      // Update last sign in
      await _createOrUpdateUserDocument(userCredential.user!);

      // Determine max devices from Firestore
      int maxDevices = 1; // Default Free
      try {
        final doc = await _firestore.collection('users').doc(userCredential.user!.email).get();
        if (doc.exists) {
           final data = doc.data()!;
           final role = data['role'] ?? 'user';
           final subscription = data['subscription'] ?? 'free';
           
           if (role == 'admin') {
             maxDevices = -1;
           } else if (subscription == 'pro') {
             maxDevices = 2; // Pro limit
           }
        }
      } catch (e) {
        print('Error fetching user limit: $e');
      }

      // Create new session (invalidates oldest if over limit)
      await _sessionService.createSession(maxDevices);

      return userCredential;
    } on FirebaseAuthException catch (e) {
      print('Error signing in: ${e.message}');
      rethrow;
    }
  }

  /// Sign out
  Future<void> signOut() async {
    try {
      // Clear session before signing out
      await _sessionService.clearSession();
      // Sign out from Google if applicable
      await signOutGoogle();
      await _auth.signOut();
    } catch (e) {
      print('Error signing out: $e');
      rethrow;
    }
  }

  /// Validate current session
  /// Returns validation result - caller should handle invalidated sessions
  Future<SessionValidationResult> validateSession(int maxDevices) async {
    return await _sessionService.validateSession(maxDevices);
  }

  /// Force logout due to session invalidation
  Future<void> forceLogout() async {
    await _sessionService.forceLogout();
  }

  /// Send password reset email
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (e) {
      print('Error sending password reset email: $e');
      rethrow;
    }
  }

  /// Delete account
  Future<void> deleteAccount(String password) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('No user signed in');

      // Re-authenticate first
      final email = user.email;
      if (email == null) throw Exception('User has no email');

      final credential = EmailAuthProvider.credential(
        email: email,
        password: password,
      );
      await user.reauthenticateWithCredential(credential);

      // Delete user data from Firestore
      await _firestore.collection('users').doc(email).delete();

      // Delete auth account
      await user.delete();
    } catch (e) {
      print('Error deleting account: $e');
      rethrow;
    }
  }

  /// Create or update user document in Firestore
  Future<void> _createOrUpdateUserDocument(
    User user, {
    DateTime? birthdate,
    String? gender,
    bool forceCreate = false,
  }) async {
    try {
      final userEmail = user.email;
      if (userEmail == null) return;
      final userDoc = _firestore.collection('users').doc(userEmail);
      final docSnapshot = await userDoc.get();

      final userData = <String, dynamic>{
        'email': user.email,
        'displayName': user.displayName,
        'photoURL': user.photoURL,
        'lastSignIn': FieldValue.serverTimestamp(),
      };

      if (!docSnapshot.exists || forceCreate) {
        // New user - create document with profile data
        userData['createdAt'] = FieldValue.serverTimestamp();
        userData['tournaments'] = [];
        if (birthdate != null) userData['birthdate'] = Timestamp.fromDate(birthdate);
        if (gender != null) userData['gender'] = gender;
        await userDoc.set(userData, SetOptions(merge: true));
      } else {
        // Existing user - update last sign in
        if (birthdate != null) userData['birthdate'] = Timestamp.fromDate(birthdate); // Allow update if provided
        await userDoc.update(userData);
      }
    } catch (e) {
      print('Error creating/updating user document: $e');
      // Don't rethrow - user is still signed in even if Firestore fails
    }
  }

  /// Add tournament to user's list
  Future<void> addTournamentToUser(
    String tournamentId,
    String role,
    String tournamentType,
  ) async {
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
          },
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

      final tournaments = List<Map<String, dynamic>>.from(
        data['tournaments'] ?? [],
      );
      tournaments.removeWhere((t) => t['tournamentId'] == tournamentId);

      await userDoc.update({'tournaments': tournaments});
    } catch (e) {
      print('Error removing tournament from user: $e');
    }
  }
}
