import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingProvider extends ChangeNotifier {
  static const String _onboardingKey = 'has_seen_onboarding';
  
  final SharedPreferences _prefs;
  bool _hasSeenOnboarding = false;

  OnboardingProvider(this._prefs) {
    _loadOnboardingState();
  }

  bool get hasSeenOnboarding => _hasSeenOnboarding;

  Future<void> _loadOnboardingState() async {
    _hasSeenOnboarding = _prefs.getBool(_onboardingKey) ?? false;
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    _hasSeenOnboarding = true;
    await _prefs.setBool(_onboardingKey, true);
    notifyListeners();
  }

  Future<void> resetOnboarding() async {
    _hasSeenOnboarding = false;
    await _prefs.remove(_onboardingKey);
    notifyListeners();
  }
}

