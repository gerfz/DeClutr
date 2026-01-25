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
      backgroundColor: Colors.grey[50], // Lighter, cleaner background
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'DeClutr',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.settings_outlined, color: AppColors.textPrimary),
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

          // Calculate Progress
          final totalProcessed = statsProvider.totalReviewed;
          final totalAssets = photoProvider.totalAssetsCount;
          // Progress is processed / (processed + remaining on device)
          // Since totalAssets includes processed ones if we didn't filter them out from the count? 
          // Actually assetCountAsync returns current count.
          // If we delete, assetCount decreases. If we keep, it stays.
          // This is tricky. Let's simplify:
          // We want to show "how many I have done" vs "total I started with" OR "total currently on phone".
          // "Total currently on phone" is totalAssets.
          // "Total I have done" is totalProcessed.
          
          // Let's show: "Processed: X / Total on Phone: Y"
          // Or just "X photos organized" and the bar represents... what?
          // If the goal is "DeClutr", maybe the goal is to reach 0? 
          // Or maybe just show progress of the *current session*?
          
          // User asked for "total photo".
          // Let's use totalAssets as the denominator for context.
          
          // Ideally: You have 5000 photos. You processed 100.
          // Bar shouldn't be 100/5000 because that's tiny.
          // Maybe just show the text "Total: 5342"
          
          // Let's stick to the user request: "make top progress bar show total photo aswell"
          
          return Column(
            children: [
              // 1. Gamified Progress Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                child: Column(
                  children: [
                    // We'll remove the linear indicator if it's confusing, or just make it indeterminate?
                    // No, let's make it reflect the "batch" progress or just show the counts.
                    // User said "progress bar is like almost half... if that just progress bar not being accurate".
                    // They want accuracy. 
                    // Let's show the counts clearly.
                    
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                         Text(
                          '$totalProcessed sorted',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '$totalAssets total',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        // If we want a "progress", what is the goal? 
                        // Maybe "Session Progress"? Or just show 0 if undefined.
                        // Let's make it a "level" bar based on processed count (gamification)
                        // e.g. Level up every 100 photos.
                        value: (totalProcessed % 100) / 100, 
                        minHeight: 8,
                        backgroundColor: Colors.grey[200],
                        valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                      ),
                    ),
                  ],
                ),
              ),

              // 2. Main Photo Area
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
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            // Background Card (Next Photo Hint)
                            if (photoProvider.hasMorePhotos && photoProvider.currentIndex + 1 < photoProvider.photos.length)
                              Positioned(
                                top: 20,
                                child: Transform.scale(
                                  scale: 0.9,
                                  child: Opacity(
                                    opacity: 0.5,
                                    child: _PhotoCard(
                                      photo: photoProvider.photos[photoProvider.currentIndex + 1],
                                    ),
                                  ),
                                ),
                              ),
                              
                            // Current Photo
                            _PhotoCard(photo: photoProvider.currentPhoto!),
                            
                            // Swipe Indicators
                            if (_isDragging)
                              Positioned.fill(
                                child: _SwipeIndicator(dragDistance: _dragDistance),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // 3. Sort & Controls Container
              Container(
                padding: const EdgeInsets.only(top: 20, bottom: 30),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 20,
                      offset: const Offset(0, -5),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Sort Chips (Modernized)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _SortChip(
                            label: 'Oldest',
                            icon: Icons.history,
                            isSelected: photoProvider.sortOrder == PhotoSortOrder.oldest,
                            onTap: () => photoProvider.setSortOrder(PhotoSortOrder.oldest),
                          ),
                          const SizedBox(width: 12),
                          _SortChip(
                            label: 'Newest',
                            icon: Icons.new_releases_outlined,
                            isSelected: photoProvider.sortOrder == PhotoSortOrder.newest,
                            onTap: () => photoProvider.setSortOrder(PhotoSortOrder.newest),
                          ),
                          const SizedBox(width: 12),
                          _SortChip(
                            label: 'Random',
                            icon: Icons.shuffle,
                            isSelected: photoProvider.sortOrder == PhotoSortOrder.random,
                            onTap: () => photoProvider.setSortOrder(PhotoSortOrder.random),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 24),

                    // Action Buttons (Bigger & Better)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _ActionButton(
                          icon: Icons.close_rounded,
                          color: const Color(0xFFFF5252), // Softer Red
                          size: 65,
                          onPressed: () => _handleDelete(photoProvider, statsProvider),
                        ),
                        
                        // Undo Button (Smaller)
                        _ActionButton(
                          icon: Icons.replay_rounded,
                          color: Colors.amber[700]!,
                          size: 50,
                          onPressed: photoProvider.undoStack.isNotEmpty ? _handleUndo : null,
                        ),
                        
                        _ActionButton(
                          icon: Icons.favorite_rounded, // Heart or Check
                          color: const Color(0xFF4CAF50), // Softer Green
                          size: 65,
                          onPressed: () => _handleKeep(photoProvider, statsProvider),
                        ),
                      ],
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
