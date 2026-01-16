import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Firebase service for managing authentication and Firestore operations
class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();
  factory FirebaseService() => _instance;
  FirebaseService._internal();

  // Lazy initialization - only access after Firebase.initializeApp()
  FirebaseAuth? _auth;
  FirebaseFirestore? _firestore;

  /// Current user ID (uid)
  String? get currentUserId => _auth?.currentUser?.uid;

  bool _isInitialized = false;
  
  /// Check if Firebase is initialized
  bool get isInitialized => _isInitialized;
  
  /// Get FirebaseAuth instance (only after initialization)
  FirebaseAuth get auth {
    if (!_isInitialized || _auth == null) {
      throw Exception('Firebase not initialized. Call initialize() first.');
    }
    return _auth!;
  }
  
  /// Get Firestore instance (only after initialization)
  FirebaseFirestore get firestore {
    if (!_isInitialized || _firestore == null) {
      throw Exception('Firebase not initialized. Call initialize() first.');
    }
    return _firestore!;
  }

  /// Initialize Firebase and sign in anonymously
  Future<void> initialize() async {
    try {
      // Initialize Firebase
      await Firebase.initializeApp();
      
      // Now we can safely get instances
      _auth = FirebaseAuth.instance;
      _firestore = FirebaseFirestore.instance;
      
      // Enable offline persistence for Firestore
      _firestore!.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );

      // Sign in anonymously to get a stable uid
      await _signInAnonymously();
      
      _isInitialized = true;
      print('✅ Firebase initialized successfully');
    } catch (e) {
      _isInitialized = false;
      _auth = null;
      _firestore = null;
      print('❌ Firebase initialization failed: $e');
      print('📱 App will continue in offline-only mode');
      // Don't rethrow - allow app to continue without Firebase
    }
  }

  /// Sign in anonymously
  Future<void> _signInAnonymously() async {
    try {
      if (_auth == null) return;
      
      // Check if already signed in
      if (_auth!.currentUser != null) {
        print('Already signed in with uid: ${_auth!.currentUser!.uid}');
        return;
      }

      // Sign in anonymously
      final userCredential = await _auth!.signInAnonymously();
      print('Signed in anonymously with uid: ${userCredential.user!.uid}');
    } catch (e) {
      print('Anonymous sign-in error: $e');
      rethrow;
    }
  }
}
