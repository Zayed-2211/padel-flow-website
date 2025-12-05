import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../config/revenue_cat_config.dart';

class ProProvider extends ChangeNotifier {
  bool _isPro = false;
  bool _isLoading = true;
  CustomerInfo? _customerInfo;
  Offerings? _offerings;

  // TEMPORARY: Unlocked for testing
  bool get isPro => true; // _isPro;
  bool get isLoading => _isLoading;
  CustomerInfo? get customerInfo => _customerInfo;
  Offerings? get offerings => _offerings;

  /// Initialize RevenueCat and check subscription status
  Future<void> initialize() async {
    try {
      await Purchases.setLogLevel(LogLevel.debug);

      PurchasesConfiguration configuration =
          PurchasesConfiguration(RevenueCatConfig.googlePlayApiKey);

      await Purchases.configure(configuration);

      // Listen for real-time updates (e.g., subscription expired/renewed outside app)
      Purchases.addCustomerInfoUpdateListener((customerInfo) {
        _updateProStatus(customerInfo);
      });

      // Fetch initial status
      final customerInfo = await Purchases.getCustomerInfo();
      _updateProStatus(customerInfo);

      // Fetch offerings (products to sell)
      await fetchOfferings();
    } catch (e) {
      print('Error initializing RevenueCat: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Fetch available products to sell
  Future<void> fetchOfferings() async {
    try {
      _offerings = await Purchases.getOfferings();
      notifyListeners();
    } catch (e) {
      print('Error fetching offerings: $e');
    }
  }

  /// Purchase the Pro package
  Future<bool> purchasePro(Package package) async {
    try {
      _isLoading = true;
      notifyListeners();

      final result = await Purchases.purchasePackage(package);
      _updateProStatus(result.customerInfo);
      return _isPro;
    } on PlatformException catch (e) {
      final errorCode = PurchasesErrorHelper.getErrorCode(e);
      if (errorCode != PurchasesErrorCode.purchaseCancelledError) {
        print('Purchase error: $e');
      }
      return false;
    } catch (e) {
      print('Purchase error: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Restore previous purchases (critical for reinstalls)
  Future<bool> restorePurchases() async {
    try {
      _isLoading = true;
      notifyListeners();

      final customerInfo = await Purchases.restorePurchases();
      _updateProStatus(customerInfo);
      return _isPro;
    } catch (e) {
      print('Restore error: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Update local state based on RevenueCat customer info
  void _updateProStatus(CustomerInfo customerInfo) {
    _customerInfo = customerInfo;
    
    // Check if the user has the 'pro_access' entitlement active
    final entitlement = customerInfo.entitlements.all[RevenueCatConfig.entitlementId];
    _isPro = entitlement?.isActive ?? false;
    
    print('Pro Status Updated: $_isPro');
    notifyListeners();
  }
}
