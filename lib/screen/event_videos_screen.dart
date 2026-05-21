import 'package:flutter/material.dart';
import 'package:unity/features/home/presentation/widgets/post_card/optimized_video_player.dart';
import 'package:unity/models/event_gallery_model.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/event_gallery_service.dart';
import 'package:unity/services/video_cache_service.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/event_gallery_video_fullscreen.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:visibility_detector/visibility_detector.dart';

class EventVideosScreen extends StatefulWidget {
  final String eventId;
  final String title;

  const EventVideosScreen({
    super.key,
    this.eventId = '019cfbce-9f86-723c-9e44-3bb86ceb4719',
    this.title = 'Videos',
  });

  @override
  State<EventVideosScreen> createState() => _EventVideosScreenState();
}

class _EventVideosScreenState extends State<EventVideosScreen> {
  final EventGalleryService _galleryService = EventGalleryService();
  final ApiService _apiService = ApiService();

  bool _isLoading = true;
  String? _errorMessage;
  List<EventMediaItem> _videos = [];
  Map<String, String> _authHeaders = {};

  @override
  void initState() {
    super.initState();
    _initData();
  }

  Future<void> _initData() async {
    await _loadAuthHeaders();
    if (mounted) {
      _loadVideos();
    }
  }

  Future<void> _loadAuthHeaders() async {
    final token = await _apiService.getToken();
    if (token != null && token.isNotEmpty) {
      if (mounted) {
        setState(() {
          _authHeaders = {'Authorization': 'Bearer $token'};
        });
      } else {
        _authHeaders = {'Authorization': 'Bearer $token'};
      }
    }
  }

  Future<void> _loadVideos() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    if (_authHeaders.isEmpty) {
      await _loadAuthHeaders();
    }

    final result = await _galleryService.fetchEventGalleryDetail(
      widget.eventId,
    );

    if (!mounted) return;

    if (result['success'] == true) {
      final data = result['data'] as Map<String, dynamic>? ?? {};
      final event = EventGallery.fromDetailJson(data);
      final videos = event.media
          .where(
            (item) =>
                item.mediaType.toLowerCase() == 'video' &&
                item.fullUrl.isNotEmpty,
          )
          .toList();

      setState(() {
        _videos = videos;
        _isLoading = false;
      });

      _prefetchUpcomingVideos(0);
    } else {
      setState(() {
        _errorMessage =
            result['message']?.toString() ?? 'Failed to load videos';
        _isLoading = false;
      });
    }
  }

  void _prefetchUpcomingVideos(int currentIndex) {
    final cacheService = VideoCacheService.instance;
    final urls = <String>[];
    for (var i = currentIndex; i < _videos.length && urls.length < 3; i++) {
      urls.add(_videos[i].fullUrl);
    }
    if (urls.isNotEmpty) {
      cacheService.prefetchMany(urls, headers: _authHeaders, limit: 3);
    }
  }

  void _openVideoPlayer(EventMediaItem video) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EventGalleryVideoFullScreen(
          videoUrl: video.url,
          headers: _authHeaders,
          placeholder: _buildThumbnailWidget(video),
        ),
      ),
    );
  }

  Widget? _buildThumbnailWidget(EventMediaItem video) {
    final thumbUrl = video.fullThumbnailUrl;
    if (thumbUrl.isEmpty) return null;

    return Image.network(
      thumbUrl,
      headers: _authHeaders,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: SharedAppBar(title: Text(widget.title)),
      body: RefreshIndicator(
        onRefresh: _loadVideos,
        color: AppColor.buttonbackgroundcolor,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return _buildShimmerLoader();
    }

    if (_errorMessage != null) {
      return _buildErrorState();
    }

    if (_videos.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 24),
      itemCount: _videos.length,
      itemBuilder: (context, index) {
        final video = _videos[index];
        return VisibilityDetector(
          key: Key('video-tile-${video.id}'),
          onVisibilityChanged: (info) {
            if (info.visibleFraction > 0.5) {
              _prefetchUpcomingVideos(index);
            }
          },
          child: _VideoCard(video: video, headers: _authHeaders),
        );
      },
    );
  }

  Widget _buildShimmerLoader() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: List.generate(4, (index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: ShimmerContainer(
            width: double.infinity,
            height: 200,
            borderRadius: 16,
          ),
        );
      }),
    );
  }

  Widget _buildErrorState() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        SizedBox(
          height: MediaQuery.of(context).size.height * 0.5,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 64,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  'Could not load videos',
                  style: AppTypography.cardTitle.copyWith(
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
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: _loadVideos,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Retry'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.buttonbackgroundcolor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        SizedBox(
          height: MediaQuery.of(context).size.height * 0.5,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.videocam_off_outlined,
                  size: 64,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  'No Videos Yet',
                  style: AppTypography.cardTitle.copyWith(
                    color: Colors.grey.shade800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Videos will appear here once available.',
                  style: AppTypography.bodySmall.copyWith(
                    color: Colors.grey.shade600,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _VideoCard extends StatefulWidget {
  final EventMediaItem video;
  final Map<String, String> headers;

  const _VideoCard({required this.video, required this.headers});

  @override
  State<_VideoCard> createState() => _VideoCardState();
}

class _VideoCardState extends State<_VideoCard> {
  bool _isPlaying = false;

  bool get _hasThumbnail {
    final thumb = widget.video.thumbnailUrl;
    return thumb != null && thumb.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: AppColor.shadowLight,
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Material(
          color: Colors.black,
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: _isPlaying
                ? OptimizedVideoPlayer(
                    videoUrl: widget.video.fullUrl,
                    autoPlay: true,
                    loop: false,
                    startMuted: false,
                  )
                : InkWell(
                    onTap: () {
                      setState(() {
                        _isPlaying = true;
                      });
                    },
                    splashColor: Colors.white12,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _buildPreview(),
                        _buildGradientOverlay(),
                        _buildPlayButton(),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildPreview() {
    if (_hasThumbnail) {
      return Image.network(
        widget.video.fullThumbnailUrl,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return _buildPlaceholder(showLoading: true, progress: progress);
        },
        errorBuilder: (context, error, stackTrace) {
          // Fallback: If clean network loading fails, retry with auth headers
          return Image.network(
            widget.video.fullThumbnailUrl,
            headers: widget.headers,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _buildPlaceholder(),
          );
        },
      );
    }
    return _buildPlaceholder();
  }

  Widget _buildPlaceholder({
    bool showLoading = false,
    ImageChunkEvent? progress,
  }) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1A1A2E), Color(0xFF16213E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: showLoading
            ? SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white.withValues(alpha: 0.6),
                  value: progress != null && progress.expectedTotalBytes != null
                      ? progress.cumulativeBytesLoaded /
                            progress.expectedTotalBytes!
                      : null,
                ),
              )
            : Icon(
                Icons.videocam_rounded,
                color: Colors.white.withValues(alpha: 0.25),
                size: 48,
              ),
      ),
    );
  }

  Widget _buildGradientOverlay() {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: 0.0),
              Colors.black.withValues(alpha: 0.05),
              Colors.black.withValues(alpha: 0.3),
            ],
            stops: const [0.0, 0.6, 1.0],
          ),
        ),
      ),
    );
  }

  Widget _buildPlayButton() {
    return Center(
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black.withValues(alpha: 0.4),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        child: const Icon(
          Icons.play_arrow_rounded,
          color: Colors.white,
          size: 30,
        ),
      ),
    );
  }
}
