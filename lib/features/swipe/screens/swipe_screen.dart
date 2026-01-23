import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:animate_do/animate_do.dart';
import 'package:photo_manager/photo_manager.dart';
import '../../../core/providers/photo_provider.dart';
import '../../../core/providers/stats_provider.dart';
import '../../../core/providers/purchase_provider.dart';
import '../../../core/services/ad_service.dart';
import '../../../core/theme/app_colors.dart';

class SwipeScreen extends StatefulWidget {
  const SwipeScreen({super.key});

  @override
  State<SwipeScreen> createState() => _SwipeScreenState();
}

class _SwipeScreenState extends State<SwipeScreen> {
  double _dragDistance = 0;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadPhotos();
    });
  }

  Future<void> _loadPhotos() async {
    final photoProvider = Provider.of<PhotoProvider>(context, listen: false);
    await photoProvider.loadPhotos();
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    setState(() {
      _isDragging = true;
      _dragDistance += details.delta.dx;
    });
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    final photoProvider = Provider.of<PhotoProvider>(context, listen: false);
    final statsProvider = Provider.of<StatsProvider>(context, listen: false);

    if (_dragDistance.abs() > 100) {
      // Swipe left (delete) or right (keep)
      if (_dragDistance < 0) {
        _handleDelete(photoProvider, statsProvider);
      } else {
        _handleKeep(photoProvider, statsProvider);
      }
    }

    setState(() {
      _dragDistance = 0;
      _isDragging = false;
    });
  }

  Future<void> _handleDelete(PhotoProvider photoProvider, StatsProvider statsProvider) async {
    HapticFeedback.mediumImpact();
    await photoProvider.swipeLeft();
    statsProvider.recordDelete(estimatedSizeBytes: 2 * 1024 * 1024); // Estimate 2MB per photo
    await _maybeShowAd();
  }

  Future<void> _handleKeep(PhotoProvider photoProvider, StatsProvider statsProvider) async {
    HapticFeedback.lightImpact();
    await photoProvider.swipeRight();
    statsProvider.recordKeep();
    await _maybeShowAd();
  }

  Future<void> _maybeShowAd() async {
    final purchaseProvider = Provider.of<PurchaseProvider>(context, listen: false);
    await AdService().maybeShowAd(hasRemovedAds: purchaseProvider.hasRemovedAds);
  }

  Future<void> _handleUndo() async {
    final photoProvider = Provider.of<PhotoProvider>(context, listen: false);
    final statsProvider = Provider.of<StatsProvider>(context, listen: false);
    
    if (photoProvider.undoStack.isNotEmpty) {
      final lastAction = photoProvider.undoStack.last;
      
      switch (lastAction.direction) {
        case SwipeDirection.left:
          statsProvider.undoDelete(estimatedSizeBytes: 2 * 1024 * 1024);
          break;
        case SwipeDirection.right:
          statsProvider.undoKeep();
          break;
      }
      
      await photoProvider.undo();
      HapticFeedback.lightImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('DeClutr'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: Consumer2<PhotoProvider, StatsProvider>(
        builder: (context, photoProvider, statsProvider, child) {
          if (photoProvider.isLoading) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Loading your photos...'),
                ],
              ),
            );
          }

          if (photoProvider.error != null) {
            final isPermissionError = photoProvider.error!.toLowerCase().contains('permission');
            
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isPermissionError ? Icons.lock_outline : Icons.error_outline,
                      size: 64,
                      color: AppColors.error,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      photoProvider.error!,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElevatedButton(
                          onPressed: () => _loadPhotos(),
                          child: const Text('Retry'),
                        ),
                        if (isPermissionError) ...[
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            onPressed: () async {
                              await PhotoManager.openSetting();
                            },
                            icon: const Icon(Icons.settings),
                            label: const Text('Open Settings'),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            );
          }

          if (!photoProvider.hasMorePhotos) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FadeIn(
                      child: Icon(
                        Icons.check_circle_outline,
                        size: 80,
                        color: AppColors.success,
                      ),
                    ),
                    const SizedBox(height: 24),
                    FadeInUp(
                      delay: const Duration(milliseconds: 200),
                      child: Text(
                        'All Done!',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FadeInUp(
                      delay: const Duration(milliseconds: 400),
                      child: Text(
                        'You\'ve reviewed all your photos',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 32),
                    FadeInUp(
                      delay: const Duration(milliseconds: 600),
                      child: ElevatedButton.icon(
                        onPressed: () => context.push('/stats'),
                        icon: const Icon(Icons.analytics_outlined),
                        label: const Text('View Stats'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final currentPhoto = photoProvider.currentPhoto;
          if (currentPhoto == null) {
            return const Center(child: Text('No photos available'));
          }

          return Column(
            children: [
              // Stats bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _StatChip(
                      icon: Icons.photo_library,
                      label: '${statsProvider.totalReviewed}',
                      color: AppColors.primary,
                    ),
                    _StatChip(
                      icon: Icons.delete_outline,
                      label: '${statsProvider.totalDeleted}',
                      color: AppColors.error,
                    ),
                    _StatChip(
                      icon: Icons.check_circle_outline,
                      label: '${statsProvider.totalKept}',
                      color: AppColors.success,
                    ),
                  ],
                ),
              ),

              // Photo card
              Expanded(
                child: Center(
                  child: GestureDetector(
                    onHorizontalDragUpdate: _onHorizontalDragUpdate,
                    onHorizontalDragEnd: _onHorizontalDragEnd,
                    child: Transform.translate(
                      offset: Offset(_dragDistance, 0),
                      child: Transform.rotate(
                        angle: _dragDistance / 1000,
                        child: Stack(
                          children: [
                            _PhotoCard(photo: currentPhoto),
                            
                            // Swipe indicators
                            if (_isDragging)
                              Positioned.fill(
                                child: _SwipeIndicator(
                                  dragDistance: _dragDistance,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Sort selector
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _SortChip(
                      label: 'Oldest',
                      icon: Icons.access_time,
                      isSelected: photoProvider.sortOrder == PhotoSortOrder.oldest,
                      onTap: () => photoProvider.setSortOrder(PhotoSortOrder.oldest),
                    ),
                    const SizedBox(width: 8),
                    _SortChip(
                      label: 'Newest',
                      icon: Icons.new_releases,
                      isSelected: photoProvider.sortOrder == PhotoSortOrder.newest,
                      onTap: () => photoProvider.setSortOrder(PhotoSortOrder.newest),
                    ),
                    const SizedBox(width: 8),
                    _SortChip(
                      label: 'Random',
                      icon: Icons.shuffle,
                      isSelected: photoProvider.sortOrder == PhotoSortOrder.random,
                      onTap: () => photoProvider.setSortOrder(PhotoSortOrder.random),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Action buttons
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _ActionButton(
                      icon: Icons.close,
                      color: AppColors.error,
                      size: 70,
                      onPressed: () => _handleDelete(photoProvider, statsProvider),
                    ),
                    _ActionButton(
                      icon: Icons.undo,
                      color: AppColors.textSecondary,
                      size: 60,
                      onPressed: photoProvider.undoStack.isNotEmpty
                          ? _handleUndo
                          : null,
                    ),
                    _ActionButton(
                      icon: Icons.check,
                      color: AppColors.success,
                      size: 70,
                      onPressed: () => _handleKeep(photoProvider, statsProvider),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PhotoCard extends StatelessWidget {
  final AssetEntity photo;

  const _PhotoCard({required this.photo});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: MediaQuery.of(context).size.width * 0.85,
      height: MediaQuery.of(context).size.height * 0.6,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: FutureBuilder<Uint8List?>(
          future: photo.thumbnailDataWithSize(
            const ThumbnailSize(800, 800),
            quality: 90,
          ),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.done &&
                snapshot.data != null) {
              return Image.memory(
                snapshot.data!,
                fit: BoxFit.cover,
              );
            }
            return Container(
              color: Colors.grey[300],
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SwipeIndicator extends StatelessWidget {
  final double dragDistance;

  const _SwipeIndicator({
    required this.dragDistance,
  });

  @override
  Widget build(BuildContext context) {
    String text = '';
    Color color = Colors.transparent;
    IconData? icon;

    if (dragDistance < -50) {
      text = 'DELETE';
      color = AppColors.error;
      icon = Icons.delete_outline;
    } else if (dragDistance > 50) {
      text = 'KEEP';
      color = AppColors.success;
      icon = Icons.check;
    }

    if (text.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: color.withOpacity(0.3),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color, width: 3),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null)
              Icon(
                icon,
                size: 80,
                color: color,
              ),
            const SizedBox(height: 8),
            Text(
              text,
              style: TextStyle(
                color: color,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final VoidCallback? onPressed;

  const _ActionButton({
    required this.icon,
    required this.color,
    required this.size,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: onPressed != null ? color.withOpacity(0.1) : Colors.grey[200],
        border: Border.all(
          color: onPressed != null ? color : Colors.grey[400]!,
          width: 2,
        ),
      ),
      child: IconButton(
        icon: Icon(icon),
        color: onPressed != null ? color : Colors.grey[400],
        onPressed: onPressed,
        iconSize: size * 0.5,
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _SortChip({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected 
              ? AppColors.primary 
              : Colors.grey.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected 
                ? AppColors.primary 
                : Colors.grey.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon, 
              size: 16, 
              color: isSelected ? Colors.white : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : AppColors.textSecondary,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
