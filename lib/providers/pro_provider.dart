import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProProvider extends ChangeNotifier {
  bool _isPro = false;
  bool _isAdmin = false;
  bool _isLoading = true;

  bool get isPro => _isPro;
  bool get isAdmin => _isAdmin;
  bool get isLoading => _isLoading;
  
  /// Returns true if user can create online tournaments (Pro or Admin)
  bool get canCreateOnlineTournament => _isPro || _isAdmin;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Initialize and listen to auth state changes
  Future<void> initialize() async {
    // Listen for auth state changes to refresh Pro status
    _auth.authStateChanges().listen((user) {
      _checkProStatus(user);
    });

    // Check initial status
    await _checkProStatus(_auth.currentUser);
    
    _isLoading = false;
    notifyListeners();
  }

  /// Check Firestore for subscription: "pro" or role: "admin"
  Future<void> _checkProStatus(User? user) async {
    if (user == null || user.email == null) {
      _isPro = false;
      _isAdmin = false;
      notifyListeners();
      return;
    }

    try {
      final userDoc = await _firestore
          .collection('users')
          .doc(user.email)
          .get();

      if (userDoc.exists) {
        final data = userDoc.data();
        _isPro = data?['subscription'] == 'pro';
        _isAdmin = data?['role'] == 'admin';
        print('Pro Status: $_isPro, Admin Status: $_isAdmin');
      } else {
        _isPro = false;
        _isAdmin = false;
        print('User document not found for: ${user.email}');
      }
    } catch (e) {
      print('Error checking Pro status: $e');
      _isPro = false;
      _isAdmin = false;
    }

    notifyListeners();
  }

  /// Manually refresh Pro status (call after user updates their profile)
  Future<void> refreshProStatus() async {
    await _checkProStatus(_auth.currentUser);
  }
}

