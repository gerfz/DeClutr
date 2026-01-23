import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StatsProvider extends ChangeNotifier {
  final SharedPreferences _prefs;

  static const String _totalReviewedKey = 'total_reviewed';
  static const String _totalDeletedKey = 'total_deleted';
  static const String _totalKeptKey = 'total_kept';
  static const String _spaceSavedKey = 'space_saved_bytes';

  int _totalReviewed = 0;
  int _totalDeleted = 0;
  int _totalKept = 0;
  int _spaceSavedBytes = 0;
  
  int _sessionReviewed = 0;
  int _sessionDeleted = 0;
  int _sessionKept = 0;

  StatsProvider(this._prefs) {
    _loadStats();
  }

  // Getters for total stats
  int get totalReviewed => _totalReviewed;
  int get totalDeleted => _totalDeleted;
  int get totalKept => _totalKept;
  int get spaceSavedBytes => _spaceSavedBytes;

  // Getters for session stats
  int get sessionReviewed => _sessionReviewed;
  int get sessionDeleted => _sessionDeleted;
  int get sessionKept => _sessionKept;

  // Formatted space saved
  String get spaceSavedFormatted {
    if (_spaceSavedBytes < 1024) {
      return '$_spaceSavedBytes B';
    } else if (_spaceSavedBytes < 1024 * 1024) {
      return '${(_spaceSavedBytes / 1024).toStringAsFixed(1)} KB';
    } else if (_spaceSavedBytes < 1024 * 1024 * 1024) {
      return '${(_spaceSavedBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    } else {
      return '${(_spaceSavedBytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
    }
  }

  Future<void> _loadStats() async {
    _totalReviewed = _prefs.getInt(_totalReviewedKey) ?? 0;
    _totalDeleted = _prefs.getInt(_totalDeletedKey) ?? 0;
    _totalKept = _prefs.getInt(_totalKeptKey) ?? 0;
    _spaceSavedBytes = _prefs.getInt(_spaceSavedKey) ?? 0;
    notifyListeners();
  }

  Future<void> _saveStats() async {
    await _prefs.setInt(_totalReviewedKey, _totalReviewed);
    await _prefs.setInt(_totalDeletedKey, _totalDeleted);
    await _prefs.setInt(_totalKeptKey, _totalKept);
    await _prefs.setInt(_spaceSavedKey, _spaceSavedBytes);
  }

  void recordDelete({int estimatedSizeBytes = 0}) {
    _totalReviewed++;
    _totalDeleted++;
    _sessionReviewed++;
    _sessionDeleted++;
    
    if (estimatedSizeBytes > 0) {
      _spaceSavedBytes += estimatedSizeBytes;
    }
    
    _saveStats();
    notifyListeners();
  }

  void recordKeep() {
    _totalReviewed++;
    _totalKept++;
    _sessionReviewed++;
    _sessionKept++;
    
    _saveStats();
    notifyListeners();
  }

  void undoDelete({int estimatedSizeBytes = 0}) {
    if (_totalDeleted > 0) {
      _totalDeleted--;
      _totalReviewed--;
      _sessionDeleted--;
      _sessionReviewed--;
      
      if (estimatedSizeBytes > 0 && _spaceSavedBytes >= estimatedSizeBytes) {
        _spaceSavedBytes -= estimatedSizeBytes;
      }
      
      _saveStats();
      notifyListeners();
    }
  }

  void undoKeep() {
    if (_totalKept > 0) {
      _totalKept--;
      _totalReviewed--;
      _sessionKept--;
      _sessionReviewed--;
      
      _saveStats();
      notifyListeners();
    }
  }

  Future<void> clearAllStats() async {
    _totalReviewed = 0;
    _totalDeleted = 0;
    _totalKept = 0;
    _spaceSavedBytes = 0;
    _sessionReviewed = 0;
    _sessionDeleted = 0;
    _sessionKept = 0;

    await _prefs.remove(_totalReviewedKey);
    await _prefs.remove(_totalDeletedKey);
    await _prefs.remove(_totalKeptKey);
    await _prefs.remove(_spaceSavedKey);
    
    notifyListeners();
  }

  void resetSession() {
    _sessionReviewed = 0;
    _sessionDeleted = 0;
    _sessionKept = 0;
    notifyListeners();
  }
}
