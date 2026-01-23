import 'dart:async';
import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PurchaseProvider extends ChangeNotifier {
  final SharedPreferences _prefs;
  final InAppPurchase _inAppPurchase = InAppPurchase.instance;
  
  static const String _removeAdsProductId = 'remove_ads'; // Product ID from Google Play Console
  static const String _hasRemovedAdsKey = 'has_removed_ads';
  
  bool _hasRemovedAds = false;
  bool _isLoading = false;
  String? _error;
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  
  List<ProductDetails> _products = [];

  PurchaseProvider(this._prefs) {
    _loadPurchaseStatus();
    _initializePurchases();
  }

  bool get hasRemovedAds => _hasRemovedAds;
  bool get isLoading => _isLoading;
  String? get error => _error;
  List<ProductDetails> get products => _products;

  Future<void> _loadPurchaseStatus() async {
    _hasRemovedAds = _prefs.getBool(_hasRemovedAdsKey) ?? false;
    notifyListeners();
  }

  Future<void> _savePurchaseStatus(bool value) async {
    _hasRemovedAds = value;
    await _prefs.setBool(_hasRemovedAdsKey, value);
    notifyListeners();
  }

  Future<void> _initializePurchases() async {
    // Check if in-app purchases are available
    final bool available = await _inAppPurchase.isAvailable();
    if (!available) {
      debugPrint('In-app purchases not available');
      return;
    }

    // Listen to purchase updates
    _subscription = _inAppPurchase.purchaseStream.listen(
      _onPurchaseUpdate,
      onDone: () => _subscription?.cancel(),
      onError: (error) {
        debugPrint('Purchase stream error: $error');
        _error = error.toString();
        notifyListeners();
      },
    );

    // Load products
    await loadProducts();
    
    // Restore previous purchases
    await restorePurchases();
  }

  Future<void> loadProducts() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      const Set<String> productIds = {_removeAdsProductId};
      final ProductDetailsResponse response = 
          await _inAppPurchase.queryProductDetails(productIds);

      if (response.error != null) {
        _error = response.error!.message;
        debugPrint('Error loading products: ${response.error}');
      } else if (response.productDetails.isEmpty) {
        _error = 'No products found. Make sure the product ID is correct in Google Play Console.';
        debugPrint('No products found for IDs: $productIds');
      } else {
        _products = response.productDetails;
        debugPrint('Loaded ${_products.length} products');
      }
    } catch (e) {
      _error = 'Failed to load products: $e';
      debugPrint('Exception loading products: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> purchaseRemoveAds() async {
    if (_products.isEmpty) {
      _error = 'Product not available';
      notifyListeners();
      return;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final ProductDetails productDetails = _products.first;
      final PurchaseParam purchaseParam = PurchaseParam(
        productDetails: productDetails,
      );
      
      final bool success = await _inAppPurchase.buyNonConsumable(
        purchaseParam: purchaseParam,
      );

      if (!success) {
        _error = 'Purchase failed to start';
      }
    } catch (e) {
      _error = 'Purchase error: $e';
      debugPrint('Exception during purchase: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> restorePurchases() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _inAppPurchase.restorePurchases();
      debugPrint('Purchases restored');
    } catch (e) {
      _error = 'Failed to restore purchases: $e';
      debugPrint('Exception restoring purchases: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  void _onPurchaseUpdate(List<PurchaseDetails> purchaseDetailsList) {
    for (final PurchaseDetails purchaseDetails in purchaseDetailsList) {
      debugPrint('Purchase update: ${purchaseDetails.status} for ${purchaseDetails.productID}');
      
      if (purchaseDetails.status == PurchaseStatus.purchased ||
          purchaseDetails.status == PurchaseStatus.restored) {
        // Verify and deliver the purchase
        if (purchaseDetails.productID == _removeAdsProductId) {
          _savePurchaseStatus(true);
          debugPrint('Remove ads purchased/restored');
        }
      } else if (purchaseDetails.status == PurchaseStatus.error) {
        _error = purchaseDetails.error?.message ?? 'Purchase error';
        debugPrint('Purchase error: ${purchaseDetails.error}');
        notifyListeners();
      }

      // Complete the purchase
      if (purchaseDetails.pendingCompletePurchase) {
        _inAppPurchase.completePurchase(purchaseDetails);
      }
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
