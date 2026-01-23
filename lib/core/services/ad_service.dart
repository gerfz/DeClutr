import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdService {
  static final AdService _instance = AdService._internal();
  factory AdService() => _instance;
  AdService._internal();

  InterstitialAd? _interstitialAd;
  bool _isAdLoaded = false;
  int _photosReviewedSinceLastAd = 0;
  static const int _adsFrequency = 10; // Show ad every 10 photos

  // Real Ad Unit IDs from AdMob
  static String get _interstitialAdUnitId {
    if (Platform.isAndroid) {
      return 'ca-app-pub-4793797408858786/8954308390'; // Your real Ad Unit ID
    } else if (Platform.isIOS) {
      // TODO: Replace with your real AdMob Interstitial Ad Unit ID for iOS when you publish on iOS
      return 'ca-app-pub-3940256099942544/4411468910'; // Test ID (iOS)
    }
    return '';
  }

  /// Initialize AdMob SDK
  static Future<void> initialize() async {
    await MobileAds.instance.initialize();
    debugPrint('AdMob initialized');
  }

  /// Load an interstitial ad
  void loadInterstitialAd() {
    if (_isAdLoaded) {
      debugPrint('Ad already loaded');
      return;
    }

    InterstitialAd.load(
      adUnitId: _interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          debugPrint('Interstitial ad loaded');
          _interstitialAd = ad;
          _isAdLoaded = true;

          // Set up ad callbacks
          _interstitialAd?.fullScreenContentCallback = FullScreenContentCallback(
            onAdShowedFullScreenContent: (ad) {
              debugPrint('Interstitial ad showed full screen');
            },
            onAdDismissedFullScreenContent: (ad) {
              debugPrint('Interstitial ad dismissed');
              ad.dispose();
              _interstitialAd = null;
              _isAdLoaded = false;
              // Preload next ad
              loadInterstitialAd();
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              debugPrint('Interstitial ad failed to show: $error');
              ad.dispose();
              _interstitialAd = null;
              _isAdLoaded = false;
              // Try to load another ad
              loadInterstitialAd();
            },
          );
        },
        onAdFailedToLoad: (error) {
          debugPrint('Interstitial ad failed to load: $error');
          _isAdLoaded = false;
          _interstitialAd = null;
        },
      ),
    );
  }

  /// Check if we should show an ad based on photo review count
  /// Returns true if ad was shown, false otherwise
  Future<bool> maybeShowAd({required bool hasRemovedAds}) async {
    if (hasRemovedAds) {
      debugPrint('Ads removed via purchase, skipping');
      return false;
    }

    _photosReviewedSinceLastAd++;
    debugPrint('Photos reviewed since last ad: $_photosReviewedSinceLastAd');

    if (_photosReviewedSinceLastAd >= _adsFrequency) {
      if (_isAdLoaded && _interstitialAd != null) {
        debugPrint('Showing interstitial ad');
        await _interstitialAd?.show();
        _photosReviewedSinceLastAd = 0;
        return true;
      } else {
        debugPrint('Ad not loaded yet, loading now');
        loadInterstitialAd();
        return false;
      }
    }

    return false;
  }

  /// Dispose of current ad
  void dispose() {
    _interstitialAd?.dispose();
    _interstitialAd = null;
    _isAdLoaded = false;
  }

  /// Reset the counter (useful when testing)
  void resetCounter() {
    _photosReviewedSinceLastAd = 0;
  }
}
