import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:math';

enum SwipeDirection { left, right }

enum PhotoSortOrder {
  newest,    // Latest photos first
  oldest,    // Earliest photos first
  random,    // Random order
}

class SwipeAction {
  final AssetEntity photo;
  final SwipeDirection direction;
  final DateTime timestamp;

  SwipeAction({
    required this.photo,
    required this.direction,
    required this.timestamp,
  });
}

class PhotoProvider extends ChangeNotifier {
  final SharedPreferences _prefs;
  
  List<AssetEntity> _allPhotos = [];
  List<AssetEntity> _photos = [];
  int _currentIndex = 0;
  List<SwipeAction> _undoStack = [];
  bool _isLoading = false;
  String? _error;
  PhotoSortOrder _sortOrder = PhotoSortOrder.oldest;
  int _totalAssetsCount = 0;
  
  static const int _maxUndoStack = 10;
  static const int _batchSize = 20;
  static const String _sortOrderKey = 'photo_sort_order';

  // NEW: Track processed photo IDs
  Set<String> _processedIds = {};
  static const String _processedIdsKey = 'processed_photo_ids';

  PhotoProvider(this._prefs) {
    _loadSortOrder();
    _loadProcessedIds();
  }

  void _loadProcessedIds() {
    final List<String>? saved = _prefs.getStringList(_processedIdsKey);
    if (saved != null) {
      _processedIds = saved.toSet();
    }
  }

  Future<void> _saveProcessedId(String id) async {
    _processedIds.add(id);
    await _prefs.setStringList(_processedIdsKey, _processedIds.toList());
  }

  List<AssetEntity> get photos => _photos;
  int get currentIndex => _currentIndex;
  List<SwipeAction> get undoStack => _undoStack;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasMorePhotos => _currentIndex < _photos.length;
  AssetEntity? get currentPhoto => 
      _currentIndex < _photos.length ? _photos[_currentIndex] : null;
  PhotoSortOrder get sortOrder => _sortOrder;
  int get totalAssetsCount => _totalAssetsCount;

  Future<void> _loadSortOrder() async {
    final savedOrder = _prefs.getInt(_sortOrderKey);
    if (savedOrder != null && savedOrder < PhotoSortOrder.values.length) {
      _sortOrder = PhotoSortOrder.values[savedOrder];
    }
    notifyListeners();
  }

  Future<void> setSortOrder(PhotoSortOrder order) async {
    _sortOrder = order;
    await _prefs.setInt(_sortOrderKey, order.index);
    
    // Reload photos with new sort order
    loadPhotos();
  }

  // Helper to get sort option for PhotoManager
  FilterOptionGroup _getFilterOption() {
    return FilterOptionGroup(
      orders: [
        OrderOption(
          type: OrderOptionType.createDate,
          asc: _sortOrder == PhotoSortOrder.oldest,
        ),
      ],
    );
  }

  // Removed _sortPhotos() as we now sort via DB query

  Future<bool> requestPermissions() async {
    try {
      debugPrint('DeClutr: Requesting photo permissions...');
      final PermissionState ps = await PhotoManager.requestPermissionExtend();
      debugPrint('DeClutr: Permission state: $ps');
      debugPrint('DeClutr: isAuth: ${ps.isAuth}, hasAccess: ${ps.hasAccess}');
      
      // Check if we have any level of access
      if (ps.isAuth || ps.hasAccess) {
        debugPrint('DeClutr: Permission granted!');
        return true;
      }
      
      // If limited access, that's still okay for our use case
      if (ps == PermissionState.limited) {
        debugPrint('DeClutr: Limited permission granted!');
        return true;
      }
      
      debugPrint('DeClutr: Permission denied');
      _error = 'Photo access permission denied. Please grant photo access in Settings.';
      notifyListeners();
      return false;
    } catch (e) {
      debugPrint('DeClutr: Permission error: $e');
      _error = 'Permission error: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> loadPhotos() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Request permission first
      final hasPermission = await requestPermissions();
      if (!hasPermission) {
        _isLoading = false;
        notifyListeners();
        return;
      }

      // Double check we can access photos
      final PermissionState currentState = await PhotoManager.requestPermissionExtend();
      if (!currentState.hasAccess && !currentState.isAuth && currentState != PermissionState.limited) {
        _error = 'Cannot access photos. Please check app permissions in Settings.';
        _isLoading = false;
        notifyListeners();
        return;
      }

      // First, get the total count WITHOUT any filters
      final List<AssetPathEntity> albumsForCount = await PhotoManager.getAssetPathList(
        type: RequestType.image,
        onlyAll: true,
      );

      if (albumsForCount.isEmpty) {
        _error = 'No photos found on device';
        _isLoading = false;
        notifyListeners();
        return;
      }

      // Save the TRUE total count (unfiltered)
      final int totalCount = await albumsForCount.first.assetCountAsync;
      _totalAssetsCount = totalCount;

      // Now get albums with sort option for loading
      final filterOption = _sortOrder == PhotoSortOrder.random 
          ? FilterOptionGroup() 
          : _getFilterOption();

      final List<AssetPathEntity> albums = await PhotoManager.getAssetPathList(
        type: RequestType.image,
        onlyAll: true,
        filterOption: filterOption,
      );

      // Get photos from the first album (usually "All Photos")
      final AssetPathEntity allPhotos = albums.first;

      // Load first batch - fetch more than batch size to allow for filtering
      // Fetch up to 100 initially to ensure we have enough after filtering
      final int fetchCount = totalCount > 100 ? 100 : totalCount;
      
      _allPhotos = await allPhotos.getAssetListRange(
        start: 0,
        end: fetchCount,
      );
      
      // Filter out processed photos
      _allPhotos.removeWhere((photo) => _processedIds.contains(photo.id));
      
      _photos = List.from(_allPhotos);
      
      // If we filtered everything out, try to load more immediately
      if (_photos.isEmpty && fetchCount < totalCount) {
        // This is a simplified approach. Ideally we'd loop until we find photos.
        // For now, let's just try one more larger batch if needed
         final int nextBatchEnd = totalCount > 500 ? 500 : totalCount;
         final morePhotos = await allPhotos.getAssetListRange(
          start: fetchCount,
          end: nextBatchEnd,
        );
        morePhotos.removeWhere((photo) => _processedIds.contains(photo.id));
        _allPhotos.addAll(morePhotos);
        _photos = List.from(_allPhotos);
      }
      
      // Apply sorting (only needed for random now)
      if (_sortOrder == PhotoSortOrder.random) {
         _photos.shuffle(Random());
      }
      
      _currentIndex = 0;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to load photos: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMorePhotos() async {
    if (_isLoading || _allPhotos.isEmpty) return;

    try {
      final List<AssetPathEntity> albums = await PhotoManager.getAssetPathList(
        type: RequestType.image,
        onlyAll: true,
      );

      if (albums.isEmpty) return;

      final AssetPathEntity allPhotos = albums.first;
      final int totalCount = await allPhotos.assetCountAsync;
      final int currentLoaded = _allPhotos.length;

      if (currentLoaded >= totalCount) return;

      final int endIndex = currentLoaded + _batchSize;
      final List<AssetEntity> newPhotos = await allPhotos.getAssetListRange(
        start: currentLoaded,
        end: endIndex > totalCount ? totalCount : endIndex,
      );

      _allPhotos.addAll(newPhotos);
      _photos.addAll(newPhotos);
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading more photos: $e');
    }
  }

  Future<void> swipeLeft() async {
    if (currentPhoto == null) return;

    final photo = currentPhoto!;
    
    // Save ID so we don't see it again
    await _saveProcessedId(photo.id);

    _undoStack.add(SwipeAction(
      photo: photo,
      direction: SwipeDirection.left,
      timestamp: DateTime.now(),
    ));

    // Keep only last N actions in undo stack
    if (_undoStack.length > _maxUndoStack) {
      _undoStack.removeAt(0);
    }

    // Delete the photo
    await _deletePhoto(photo);

    _photos.removeAt(_currentIndex);
    
    // Load more if needed
    if (_photos.length - _currentIndex < 5) {
      loadMorePhotos();
    }

    notifyListeners();
  }

  Future<void> swipeRight() async {
    if (currentPhoto == null) return;

    final photo = currentPhoto!;
    
    // Save ID so we don't see it again
    await _saveProcessedId(photo.id);

    _undoStack.add(SwipeAction(
      photo: photo,
      direction: SwipeDirection.right,
      timestamp: DateTime.now(),
    ));

    if (_undoStack.length > _maxUndoStack) {
      _undoStack.removeAt(0);
    }

    _currentIndex++;
    
    // Load more if needed
    if (_photos.length - _currentIndex < 5) {
      loadMorePhotos();
    }

    notifyListeners();
  }

  Future<void> undo() async {
    if (_undoStack.isEmpty) return;

    final lastAction = _undoStack.removeLast();

    switch (lastAction.direction) {
      case SwipeDirection.left:
        // Photo was deleted, can't undo actual deletion
        // But we can remove it from our tracking
        break;
      case SwipeDirection.right:
        // Photo was kept, move back
        if (_currentIndex > 0) {
          _currentIndex--;
        }
        break;
    }

    notifyListeners();
  }

  Future<void> _deletePhoto(AssetEntity photo) async {
    try {
      final List<String> result = await PhotoManager.editor.deleteWithIds([photo.id]);
      if (result.isEmpty) {
        debugPrint('Failed to delete photo');
      }
    } catch (e) {
      debugPrint('Error deleting photo: $e');
    }
  }

  void reset() {
    _currentIndex = 0;
    _undoStack.clear();
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
