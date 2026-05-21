import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:unity/models/event_gallery_model.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/event_gallery_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/platform_back_button.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:shimmer/shimmer.dart';

class EventGalleryScreen extends StatefulWidget {
  const EventGalleryScreen({super.key});

  @override
  State<EventGalleryScreen> createState() => _EventGalleryScreenState();
}

class _EventGalleryScreenState extends State<EventGalleryScreen> {
  final EventGalleryService _galleryService = EventGalleryService();
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  String? _errorMessage;
  List<EventGallery> _events = [];
  Map<String, String> _authHeaders = {};

  @override
  void initState() {
    super.initState();
    _loadAuthHeaders();
    _loadEventGalleries();
  }

  Future<void> _loadAuthHeaders() async {
    final token = await _apiService.getToken();
    if (!mounted) return;
    if (token != null && token.isNotEmpty) {
      setState(() {
        _authHeaders = {'Authorization': 'Bearer $token'};
      });
    }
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
      const videosOnlyEventId = '019cfbce-9f86-723c-9e44-3bb86ceb4719';
      final events = items
          .whereType<Map<String, dynamic>>()
          .map(EventGallery.fromListJson)
          .where((event) =>
              event.imageCount > 0 &&
              event.id != videosOnlyEventId)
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

  void _openEventDetail(EventGallery event) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EventGalleryDetailScreen(
          eventId: event.id,
          initialEvent: event,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundSecondary,
      appBar: SharedAppBar(title: Text('Event Gallery')),
      body: RefreshIndicator(
        onRefresh: _loadEventGalleries,
        child: _buildBody(),
      ),
      // bottomNavigationBar: BottomNavBar(currentIndex: 0, onTap: (_) {}),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return _buildEventListShimmer();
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
                  style: AppTypography.h4.copyWith(color: Colors.grey.shade800),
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
                  style: AppTypography.h4.copyWith(color: Colors.grey.shade800),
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
          onTap: () => _openEventDetail(event),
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
                          headers: _authHeaders,
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, progress) {
                            if (progress == null) return child;
                            return _EventGalleryShimmers.imageFill(
                              borderRadius: 0,
                            );
                          },
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              color: const Color(0xFFE8E8E8),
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
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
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
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () => _openEventDetail(event),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'View More',
                                style: AppTypography.bodySmall.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ],
                          ),
                        ),
                      ],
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

  Widget _buildEventListShimmer() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
      children: List.generate(
        4,
        (_) => Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColor.cardBorder),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: _EventGalleryShimmers.imageFill(borderRadius: 0),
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
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  String? _errorMessage;
  EventGallery? _event;
  Map<String, String> _authHeaders = {};

  @override
  void initState() {
    super.initState();
    _event = widget.initialEvent;
    _loadAuthHeaders();
    _loadEventDetail();
  }

  Future<void> _loadAuthHeaders() async {
    final token = await _apiService.getToken();
    if (!mounted) return;
    if (token != null && token.isNotEmpty) {
      setState(() {
        _authHeaders = {'Authorization': 'Bearer $token'};
      });
    }
  }

  Future<void> _loadEventDetail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await _galleryService.fetchEventGalleryDetail(
      widget.eventId,
    );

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
      appBar: SharedAppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: PlatformBackButton(
          color: Colors.black,
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          event?.eventName ?? 'Event Gallery',
          style: AppTypography.appBarTitle.copyWith(color: Colors.black),
        ),
      ),
      body: RefreshIndicator(onRefresh: _loadEventDetail, child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return _buildDetailGridShimmer();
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
                  style: AppTypography.h4.copyWith(color: Colors.grey.shade800),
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
        .where(
          (item) =>
              item.mediaType.toLowerCase() != 'video' &&
              item.fullUrl.isNotEmpty,
        )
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
                  style: AppTypography.h4.copyWith(color: Colors.grey.shade800),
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
              return _buildMediaItem(item, imageMedia, _authHeaders);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMediaItem(
    EventMediaItem item,
    List<EventMediaItem> imageMedia,
    Map<String, String> authHeaders,
  ) {
    final isVideo = item.mediaType.toLowerCase() == 'video';
    final imageUrl = item.displayUrl;

    return GestureDetector(
      onTap: () {
        if (!isVideo && item.fullUrl.isNotEmpty) {
          final initialImageIndex = imageMedia.indexWhere(
            (mediaItem) => mediaItem.id == item.id,
          );
          final imageUrls = imageMedia
              .map((mediaItem) => mediaItem.fullUrl)
              .toList();

          if (initialImageIndex == -1 || imageUrls.isEmpty) {
            return;
          }

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => _FullScreenImageViewer(
                imageUrls: imageUrls,
                initialIndex: initialImageIndex,
                headers: authHeaders,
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
                    headers: authHeaders,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return _EventGalleryShimmers.imageFill(
                        borderRadius: 8,
                        baseColor: const Color(0xFFE8E8E8),
                        highlightColor: Colors.white,
                      );
                    },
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
                color: Colors.black.withValues(alpha: 0.25),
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

  Widget _buildDetailGridShimmer() {
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: 8,
      itemBuilder: (_, __) => _EventGalleryShimmers.imageFill(),
    );
  }
}

class _FullScreenImageViewer extends StatefulWidget {
  final List<String> imageUrls;
  final int initialIndex;
  final Map<String, String> headers;

  const _FullScreenImageViewer({
    required this.imageUrls,
    required this.initialIndex,
    this.headers = const {},
  });

  @override
  State<_FullScreenImageViewer> createState() => _FullScreenImageViewerState();
}

class _FullScreenImageViewerState extends State<_FullScreenImageViewer> {
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  ImageProvider _imageProvider(String url) {
    if (widget.headers.isEmpty) {
      return NetworkImage(url);
    }
    return CachedNetworkImageProvider(url, headers: widget.headers);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PhotoViewGallery.builder(
            scrollPhysics: const BouncingScrollPhysics(),
            pageController: _pageController,
            itemCount: widget.imageUrls.length,
            loadingBuilder: (context, event) {
              if (event == null) {
                return const SizedBox.shrink();
              }
              final size = MediaQuery.sizeOf(context);
              return Center(
                child: SizedBox(
                  width: size.width,
                  height: size.height,
                  child: _EventGalleryShimmers.imageFill(
                    borderRadius: 0,
                    baseColor: const Color(0xFF3A3A3A),
                    highlightColor: const Color(0xFF6A6A6A),
                  ),
                ),
              );
            },
            builder: (context, index) {
              final imageUrl = widget.imageUrls[index];
              return PhotoViewGalleryPageOptions(
                imageProvider: _imageProvider(imageUrl),
                initialScale: PhotoViewComputedScale.contained,
                minScale: PhotoViewComputedScale.contained,
                maxScale: PhotoViewComputedScale.covered * 3,
                basePosition: Alignment.center,
                errorBuilder: (context, error, stackTrace) {
                  return const Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white,
                      size: 64,
                    ),
                  );
                },
              );
            },
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: PlatformBackButton(
                color: Colors.white,
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Light shimmer placeholders using the shimmer package.
class _EventGalleryShimmers {
  static const Color lightBase = Color(0xFFE0E0E0);
  static const Color lightHighlight = Color(0xFFF8F8F8);

  static Widget imageFill({
    double borderRadius = 8,
    Color baseColor = lightBase,
    Color highlightColor = lightHighlight,
  }) {
    return Shimmer.fromColors(
      baseColor: baseColor,
      highlightColor: highlightColor,
      period: const Duration(milliseconds: 1200),
      child: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}
