       import 'package:flutter/material.dart';
import 'package:unity/models/event_gallery_model.dart';
import 'package:unity/services/event_gallery_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';

class EventGalleryScreen extends StatefulWidget {
  const EventGalleryScreen({super.key});

  @override
  State<EventGalleryScreen> createState() => _EventGalleryScreenState();
}

class _EventGalleryScreenState extends State<EventGalleryScreen> {
  final EventGalleryService _galleryService = EventGalleryService();
  bool _isLoading = true;
  String? _errorMessage;
  List<EventGallery> _events = [];

  @override
  void initState() {
    super.initState();
    _loadEventGalleries();
  }

  Future<void> _loadEventGalleries() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await _galleryService.fetchEventGalleries(page: 1);

    if (!mounted) return;

    if (result['success'] == true) {
      final data = result['data'] as Map<String, dynamic>? ?? {};
      final items = data['items'] as List<dynamic>? ?? [];
      final events = items
          .whereType<Map<String, dynamic>>()
          .map(EventGallery.fromListJson)
          .where((event) => event.imageCount > 0)
          .toList();

      setState(() {
        _events = events;
        _isLoading = false;
      });
    } else {
      setState(() {
        _errorMessage =
            result['message']?.toString() ?? 'Failed to load galleries';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundSecondary,
      appBar: AppBar(
        backgroundColor: AppColor.backgroundSecondary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Event Gallery',
          style: AppTypography.appBarTitle.copyWith(color: Colors.black),
        ),
      ),
      body: RefreshIndicator(onRefresh: _loadEventGalleries, child: _buildBody()),
      bottomNavigationBar: BottomNavBar(
        currentIndex: 0,
        onTap: (_) {},
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor:
              AlwaysStoppedAnimation<Color>(AppColor.buttonbackgroundcolor),
        ),
      );
    }

    if (_errorMessage != null) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.broken_image_outlined,
                  size: 64,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  'Could not load event galleries',
                  style: AppTypography.h4.copyWith(
                    color: Colors.grey.shade800,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  _errorMessage!,
                  style: AppTypography.bodySmall.copyWith(
                    color: Colors.grey.shade600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _loadEventGalleries,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.buttonbackgroundcolor,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (_events.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.photo_library_outlined,
                  size: 64,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  'No Event Galleries',
                  style: AppTypography.h4.copyWith(
                    color: Colors.grey.shade800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Event photos and videos will appear here once available.',
                  style: AppTypography.bodySmall.copyWith(
                    color: Colors.grey.shade600,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
      itemCount: _events.length,
      itemBuilder: (context, index) {
        final event = _events[index];
        return _buildEventCard(event);
      },
    );
  }

  Widget _buildEventCard(EventGallery event) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColor.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColor.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColor.shadowLight,
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => EventGalleryDetailScreen(
                  eventId: event.id,
                  initialEvent: event,
                ),
              ),
            );
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  event.fullCoverUrl.isNotEmpty
                      ? Image.network(
                          event.fullCoverUrl,
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, progress) {
                            if (progress == null) return child;
                            return Container(
                              color: AppColor.backgroundDark,
                              alignment: Alignment.center,
                              child: const SizedBox(
                                width: 26,
                                height: 26,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    AppColor.primary,
                                  ),
                                ),
                              ),
                            );
                          },
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              color: AppColor.backgroundDark,
                              child: const Icon(
                                Icons.broken_image_outlined,
                                color: AppColor.iconSecondary,
                                size: 40,
                              ),
                            );
                          },
                        )
                      : Container(
                          color: AppColor.backgroundDark,
                          child: const Icon(
                            Icons.event,
                            color: AppColor.iconSecondary,
                            size: 40,
                          ),
                        ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x00000000),
                          Color(0x22000000),
                          Color(0xAA000000),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 12,
                    child: Text(
                      event.eventName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.h5.copyWith(
                        color: AppColor.textOnPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class EventGalleryDetailScreen extends StatefulWidget {
  final String eventId;
  final EventGallery? initialEvent;

  const EventGalleryDetailScreen({
    super.key,
    required this.eventId,
    this.initialEvent,
  });

  @override
  State<EventGalleryDetailScreen> createState() =>
      _EventGalleryDetailScreenState();
}

class _EventGalleryDetailScreenState extends State<EventGalleryDetailScreen> {
  final EventGalleryService _galleryService = EventGalleryService();
  bool _isLoading = true;
  String? _errorMessage;
  EventGallery? _event;

  @override
  void initState() {
    super.initState();
    _event = widget.initialEvent;
    _loadEventDetail();
  }

  Future<void> _loadEventDetail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result =
        await _galleryService.fetchEventGalleryDetail(widget.eventId);

    if (!mounted) return;

    if (result['success'] == true) {
      final data = result['data'] as Map<String, dynamic>? ?? {};
      final event = EventGallery.fromDetailJson(data);
      setState(() {
        _event = event;
        _isLoading = false;
      });
    } else {
      setState(() {
        _errorMessage =
            result['message']?.toString() ?? 'Failed to load event gallery';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final event = _event;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          event?.eventName ?? 'Event Gallery',
          style: AppTypography.appBarTitle.copyWith(color: Colors.black),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadEventDetail,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _event == null) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor:
              AlwaysStoppedAnimation<Color>(AppColor.buttonbackgroundcolor),
        ),
      );
    }

    if (_errorMessage != null && _event == null) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.broken_image_outlined,
                  size: 64,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  'Could not load event',
                  style: AppTypography.h4.copyWith(
                    color: Colors.grey.shade800,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  _errorMessage!,
                  style: AppTypography.bodySmall.copyWith(
                    color: Colors.grey.shade600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _loadEventDetail,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.buttonbackgroundcolor,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final event = _event;
    if (event == null) {
      return const SizedBox.shrink();
    }

    final media = event.media;
    final imageMedia = media
        .where((item) =>
            item.mediaType.toLowerCase() != 'video' && item.fullUrl.isNotEmpty)
        .toList();

    if (media.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.photo_library_outlined,
                  size: 64,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  'No Media Yet',
                  style: AppTypography.h4.copyWith(
                    color: Colors.grey.shade800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Photos and videos for this event will appear here.',
                  style: AppTypography.bodySmall.copyWith(
                    color: Colors.grey.shade600,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(8),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: media.length,
            itemBuilder: (context, index) {
              final item = media[index];
              return _buildMediaItem(item, imageMedia);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMediaItem(EventMediaItem item, List<EventMediaItem> imageMedia) {
    final isVideo = item.mediaType.toLowerCase() == 'video';
    final imageUrl = item.fullThumbnailUrl;

    return GestureDetector(
      onTap: () {
        if (!isVideo && imageUrl.isNotEmpty) {
          final initialImageIndex = imageMedia.indexWhere(
            (mediaItem) => mediaItem.id == item.id,
          );
          final imageUrls = imageMedia.map((mediaItem) => mediaItem.fullUrl).toList();

          if (initialImageIndex == -1 || imageUrls.isEmpty) {
            return;
          }

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => _FullScreenImageViewer(
                imageUrls: imageUrls,
                initialIndex: initialImageIndex,
              ),
            ),
          );
        }
        // For videos we just show the thumbnail with play icon for now.
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(8),
            ),
            clipBehavior: Clip.antiAlias,
            child: imageUrl.isNotEmpty
                ? Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: Colors.grey.shade300,
                        child: const Icon(
                          Icons.broken_image_outlined,
                          color: Colors.grey,
                          size: 40,
                        ),
                      );
                    },
                  )
                : Container(
                    color: Colors.grey.shade300,
                    child: Icon(
                      isVideo ? Icons.videocam_outlined : Icons.image_outlined,
                      color: Colors.grey,
                      size: 40,
                    ),
                  ),
          ),
          if (isVideo)
            Container(
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.25),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Center(
                child: Icon(
                  Icons.play_circle_fill,
                  color: Colors.white,
                  size: 46,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FullScreenImageViewer extends StatefulWidget {
  final List<String> imageUrls;
  final int initialIndex;

  const _FullScreenImageViewer({
    required this.imageUrls,
    required this.initialIndex,
  });

  @override
  State<_FullScreenImageViewer> createState() => _FullScreenImageViewerState();
}

class _FullScreenImageViewerState extends State<_FullScreenImageViewer>
    with SingleTickerProviderStateMixin {
  static const double _doubleTapZoomScale = 2.5;
  late final PageController _pageController;
  late final AnimationController _zoomAnimationController;
  final Map<int, TransformationController> _controllers = {};
  Animation<Matrix4>? _zoomAnimation;
  int _currentIndex = 0;
  bool _isCurrentImageZoomed = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
    _zoomAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
  }

  @override
  void dispose() {
    _zoomAnimationController.dispose();
    _pageController.dispose();
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TransformationController _controllerForIndex(int index) {
    if (_controllers.containsKey(index)) {
      return _controllers[index]!;
    }

    final controller = TransformationController();
    controller.addListener(() {
      if (!mounted || index != _currentIndex) return;
      final zoomed = controller.value.getMaxScaleOnAxis() > 1.01;
      if (zoomed != _isCurrentImageZoomed) {
        setState(() {
          _isCurrentImageZoomed = zoomed;
        });
      }
    });

    _controllers[index] = controller;
    return controller;
  }

  void _onPageChanged(int index) {
    final controller = _controllers[index];
    final zoomed = controller != null
        ? controller.value.getMaxScaleOnAxis() > 1.01
        : false;

    setState(() {
      _currentIndex = index;
      _isCurrentImageZoomed = zoomed;
    });
  }

  void _handleDoubleTap(TapDownDetails details, BoxConstraints constraints) {
    final controller = _controllerForIndex(_currentIndex);
    final currentScale = controller.value.getMaxScaleOnAxis();
    if (currentScale > 1.01) {
      _animateMatrix(controller, Matrix4.identity());
      return;
    }

    final tapPosition = details.localPosition;
    final x = -tapPosition.dx * (_doubleTapZoomScale - 1);
    final y = -tapPosition.dy * (_doubleTapZoomScale - 1);

    final target = Matrix4.identity()
      ..translate(x, y)
      ..scale(_doubleTapZoomScale);
    _animateMatrix(controller, target);
  }

  void _animateMatrix(TransformationController controller, Matrix4 target) {
    _zoomAnimationController.stop();
    _zoomAnimationController.reset();
    _zoomAnimation = Matrix4Tween(
      begin: controller.value,
      end: target,
    ).animate(
      CurvedAnimation(
        parent: _zoomAnimationController,
        curve: Curves.easeOutCubic,
      ),
    );

    void listener() {
      final animation = _zoomAnimation;
      if (animation == null) return;
      controller.value = animation.value;
    }

    _zoomAnimationController.addListener(listener);
    _zoomAnimationController.forward().whenCompleteOrCancel(() {
      _zoomAnimationController.removeListener(listener);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: PageView.builder(
              controller: _pageController,
              physics: _isCurrentImageZoomed
                  ? const NeverScrollableScrollPhysics()
                  : const ClampingScrollPhysics(),
              itemCount: widget.imageUrls.length,
              onPageChanged: _onPageChanged,
              itemBuilder: (context, index) {
                final imageUrl = widget.imageUrls[index];
                final controller = _controllerForIndex(index);

                return LayoutBuilder(
                  builder: (context, constraints) {
                    return GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onDoubleTapDown: (details) =>
                          _handleDoubleTap(details, constraints),
                      child: InteractiveViewer(
                        transformationController: controller,
                        minScale: 1.0,
                        maxScale: 4.0,
                        constrained: true,
                        boundaryMargin: EdgeInsets.zero,
                        panEnabled: true,
                        scaleEnabled: true,
                        panAxis: PanAxis.free,
                        clipBehavior: Clip.hardEdge,
                        child: SizedBox(
                          width: constraints.maxWidth,
                          height: constraints.maxHeight,
                          child: Image.network(
                            imageUrl,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) {
                              return const Center(
                                child: Icon(
                                  Icons.broken_image_outlined,
                                  color: Colors.white,
                                  size: 64,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}


