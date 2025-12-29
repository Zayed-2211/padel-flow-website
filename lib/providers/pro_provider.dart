import 'dart:io';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProProvider extends ChangeNotifier {
  bool _isPro = false;
  bool _isAdmin = false;
  bool _isLoading = true;
  Offerings? _offerings;

  bool get isPro => _isPro;
  bool get isAdmin => _isAdmin;
  bool get isLoading => _isLoading;
  Offerings? get offerings => _offerings;

  /// Returns true if user can create online tournaments (Pro or Admin)
  bool get canCreateOnlineTournament => _isPro || _isAdmin;

  /// Get maximum tournaments per month based on plan
  int getMaxTournaments() {
    if (_isAdmin) return -1; // Unlimited
    return _isPro ? 20 : 3;
  }

  /// Get maximum players per tournament based on plan
  int getMaxPlayers() {
    if (_isAdmin) return -1; // Unlimited
    return _isPro ? 16 : 7;
  }

  /// Get maximum active devices based on plan
  int getMaxDevices() {
    if (_isAdmin) return -1; // Unlimited
    return _isPro ? 3 : 2;
  }

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Initialize and listen to auth state changes
  Future<void> initialize() async {
    // 1. Initialize RevenueCat
    await _initRevenueCat();

    // 2. Listen for auth state changes
    _auth.authStateChanges().listen((user) {
      _checkProStatus(user);
      if (user != null) {
        Purchases.logIn(user.uid);
      } else {
        Purchases.logOut();
      }
    });

    // 3. Check initial status
    await _checkProStatus(_auth.currentUser);

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _initRevenueCat() async {
    try {
      // TODO: USER_ACTION - Replace with your actual RevenueCat API Keys
      // You can get these from the RevenueCat Dashboard -> API Keys
      if (Platform.isAndroid) {
        // API Key from RevenueCat (Padel Flow)
        await Purchases.configure(
          PurchasesConfiguration('goog_ksjyrnvpdlLgCmtGVpCWOcWFFboR'),
        );
      } else if (Platform.isIOS) {
        // API Key from RevenueCat (Padel Flow)
        await Purchases.configure(
          PurchasesConfiguration('appl_ksjyrnvpdlLgCmtGVpCWOcWFFboR'),
        );
      }

      // Listen for updates (renewals, cancellations, etc.)
      Purchases.addCustomerInfoUpdateListener((info) {
        _updateProStatusFromRevenueCat(info);
      });

      // Fetch offerings (products)
      _offerings = await Purchases.getOfferings();
    } catch (e) {
      print('Error initializing RevenueCat: $e');
    }
  }

  /// Check Status: RevenueCat Entitlements OR Firestore 'admin'/'pro'
  Future<void> _checkProStatus(User? user) async {
    if (user == null) {
      _isPro = false;
      _isAdmin = false;
      notifyListeners();
      return;
    }

    try {
      // 1. Check Firestore (Admin / Legacy Pro)
      // Use email as document ID (matches Firestore rules)
      final userEmail = user.email;
      if (userEmail == null) {
        _isPro = false;
        _isAdmin = false;
        notifyListeners();
        return;
      }

      final userDoc = await _firestore.collection('users').doc(userEmail).get();
      bool firestorePro = false;

      if (userDoc.exists) {
        final data = userDoc.data();
        firestorePro = data?['subscription'] == 'pro';
        // ENHANCED: Check both role and plan for admin status
        _isAdmin = data?['role'] == 'admin' || data?['plan'] == 'admin';
      }

      // 2. Check RevenueCat (Real Pro Status)
      bool revenueCatPro = false;
      try {
        final customerInfo = await Purchases.getCustomerInfo();
        // Check for an entitlement named 'pro' (Ensure this matches your RevenueCat setup)
        revenueCatPro = customerInfo.entitlements.all['pro']?.isActive ?? false;
      } catch (e) {
        print('Error getting customer info: $e');
      }

      _isPro = firestorePro || revenueCatPro;

      print(
        'Status Updated - Pro: $_isPro (Firestore: $firestorePro, RC: $revenueCatPro), Admin: $_isAdmin',
      );
    } catch (e) {
      print('Error checking Pro status: $e');
      _isPro = false; // Default to safety
    }

    notifyListeners();
  }

  void _updateProStatusFromRevenueCat(CustomerInfo info) {
    final revenueCatPro = info.entitlements.all['pro']?.isActive ?? false;
    // We only update if it grants access. If it expires, we rely on _checkProStatus
    // to verify if Firestore still grants access (e.g. lifetime legacy).
    if (revenueCatPro && !_isPro) {
      _isPro = true;
      notifyListeners();
    } else if (!revenueCatPro) {
      // If RC says inactive, we must re-check everything to ensure we don't accidentally
      // remove access from an Admin or Firestore-pro user.
      _checkProStatus(_auth.currentUser);
    }
  }

  /// Purchase a package
  Future<bool> purchasePro(Package package) async {
    try {
      _isLoading = true;
      notifyListeners();

      final purchaseResult = await Purchases.purchasePackage(package);
      final isPro =
          purchaseResult.customerInfo.entitlements.all['pro']?.isActive ??
          false;

      if (isPro) {
        _isPro = true;
        // Optional: Sync to Firestore for backup/legacy
        if (_auth.currentUser?.email != null) {
          _firestore.collection('users').doc(_auth.currentUser!.email!).update({
            'subscription': 'pro', // Mark as pro in DB too
            'lastPurchase': FieldValue.serverTimestamp(),
          });
        }
      }

      return isPro;
    } catch (e) {
      print('Purchase failed: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Restore purchases
  Future<bool> restorePurchases() async {
    try {
      _isLoading = true;
      notifyListeners();

      final customerInfo = await Purchases.restorePurchases();
      final isPro = customerInfo.entitlements.all['pro']?.isActive ?? false;

      if (isPro) {
        _isPro = true;
        // Sync to Firestore
        if (_auth.currentUser?.email != null) {
          _firestore.collection('users').doc(_auth.currentUser!.email!).update({
            'subscription': 'pro',
          });
        }
      }

      return isPro;
    } catch (e) {
      print('Restore failed: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
