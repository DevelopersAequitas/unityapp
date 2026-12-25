import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:unity_app/features/shorts/domain/entities/intro_video_entity.dart';
import '../../../../core/services/activity_limits_service.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/video_cache_service.dart';
import '../../../../core/services/local_notification_service.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/support_prompt_sheet.dart';
import '../../../../core/widgets/video_source_picker_sheet.dart';
import '../../domain/repositories/shorts_repository.dart';
import '../bloc/shorts_bloc.dart';
import '../bloc/shorts_event.dart';
import '../bloc/shorts_state.dart';
import '../widgets/shorts_empty_view.dart';
import '../widgets/shorts_video_card.dart';

class ShortsScreen extends StatefulWidget {
  final bool showBackButton;
  final bool isVisible;
  final String? targetVideoId;
  final String? targetUserId;
  final double? bottomPadding;

  const ShortsScreen({
    super.key,
    this.showBackButton = false,
    this.isVisible = true,
    this.targetVideoId,
    this.targetUserId,
    this.bottomPadding,
  });

  @override
  State<ShortsScreen> createState() => ShortsScreenState();
}

class ShortsScreenState extends State<ShortsScreen>
    with WidgetsBindingObserver, RouteAware {
  late final PageController _pageController;
  bool _isMuted = false;
  bool _isAppInForeground = true;
  bool _isTopRoute = true;
  bool _hasScrolledToTarget = false;
  bool _isChoosingVideo = false;
  bool _isUploadActive = false;
  double _uploadProgress = 0;
  String? _uploadMessage;
  bool _uploadFailed = false;
  Timer? _bannerTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pageController = PageController();
    final bloc = context.read<ShortsBloc>();
    if (bloc.state.status == ShortsStatus.initial) {
      bloc.add(const FetchIntroVideosEvent());
    } else if (bloc.state.videos.isNotEmpty) {
      _checkAndScrollToTarget(bloc.state.videos);
      final urls = bloc.state.videos.map((v) => v.introVideoUrl).toList();
      VideoCacheService().preloadAdjacentVideos(
        urls,
        bloc.state.currentIndex % bloc.state.videos.length,
      );
    }
  }

  @override
  void didUpdateWidget(covariant ShortsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.targetVideoId != oldWidget.targetVideoId ||
        widget.targetUserId != oldWidget.targetUserId) {
      _hasScrolledToTarget = false;
      final bloc = context.read<ShortsBloc>();
      if (bloc.state.videos.isNotEmpty) {
        _checkAndScrollToTarget(bloc.state.videos);
      }
    }
  }

  void _checkAndScrollToTarget(List<IntroVideoEntity> videos) {
    if (_hasScrolledToTarget ||
        (widget.targetVideoId == null && widget.targetUserId == null) ||
        videos.isEmpty) {
      return;
    }

    final targetIndex = videos.indexWhere((v) {
      final matchesVideo =
          widget.targetVideoId != null &&
          widget.targetVideoId!.isNotEmpty &&
          (v.id == widget.targetVideoId ||
              v.introVideoId == widget.targetVideoId);
      final matchesUser =
          widget.targetUserId != null &&
          widget.targetUserId!.isNotEmpty &&
          v.userId == widget.targetUserId;
      return matchesVideo || matchesUser;
    });

    if (targetIndex != -1) {
      _hasScrolledToTarget = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_pageController.hasClients) return;
        _pageController.jumpToPage(targetIndex);
        context.read<ShortsBloc>().add(ShortsPageChangedEvent(targetIndex));
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final modalRoute = ModalRoute.of(context);
    if (modalRoute != null) {
      AppRouter.routeObserver.subscribe(this, modalRoute);
    }
  }

  @override
  void dispose() {
    AppRouter.routeObserver.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    _bannerTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    setState(() {
      _isAppInForeground = state == AppLifecycleState.resumed;
    });
  }

  @override
  void didPushNext() {
    if (mounted) setState(() => _isTopRoute = false);
  }

  @override
  void didPopNext() {
    if (mounted) setState(() => _isTopRoute = true);
  }

  Future<void> startUpload() async {
    if (!mounted || _isChoosingVideo || _isUploadActive) return;
    if (!await ActivityLimitsService.instance.allowOrUpgrade('intro_video.upload') ||
        !mounted) {
      return;
    }
    setState(() {
      _isChoosingVideo = true;
      _uploadMessage = null;
      _uploadFailed = false;
    });
    final picked = await VideoSourcePickerSheet.show(
      context,
      title: 'Upload a Short',
    );
    if (!mounted) return;
    setState(() => _isChoosingVideo = false);
    if (picked != null) await _uploadShort(picked);
  }

  Future<void> _uploadShort(XFile picked) async {
    if (_isUploadActive) return;
    setState(() {
      _isUploadActive = true;
      _uploadProgress = 0;
      _uploadMessage = 'Uploading your Short';
      _uploadFailed = false;
    });
    final repository = context.read<ShortsRepository>();
    final shortsBloc = context.read<ShortsBloc>();
    final notifications = LocalNotificationService.instance;
    var lastPercent = -1;
    var shortPublished = false;
    try {
      try {
        await notifications.requestShortsUploadNotificationPermission();
      } catch (_) {}
      await notifications.startShortsUploadForegroundService();
      final fileId = await repository.uploadShortFile(
        File(picked.path),
        onProgress: (value) {
          final percent = (value * 100).floor().clamp(0, 99).toInt();
          if (mounted)
            setState(() {
              _uploadProgress = percent / 100;
              _uploadMessage = 'Uploading your Short';
            });
          if (percent != lastPercent) {
            lastPercent = percent;
            unawaited(
              notifications
                  .showShortsUploadProgress(percent)
                  .catchError((_) {}),
            );
          }
        },
      );
      if (mounted) setState(() => _uploadMessage = 'Publishing your Short…');
      final createdShortId = await repository.createShort(fileId);
      shortPublished = true;
      final refreshed = Completer<void>();
      shortsBloc.add(
        FetchIntroVideosEvent(isRefresh: true, completer: refreshed),
      );
      await refreshed.future;
      final publishedIndex = shortsBloc.state.videos.indexWhere(
        (video) =>
            video.introVideoId == fileId ||
            video.id == createdShortId ||
            video.introVideoUrl.contains(fileId),
      );
      if (mounted && _pageController.hasClients) {
        final targetIndex = publishedIndex >= 0 ? publishedIndex : 0;
        _pageController.jumpToPage(targetIndex);
        shortsBloc.add(ShortsPageChangedEvent(targetIndex));
      }
      try {
        await notifications.finishShortsUpload(
          completedInBackground: !_isAppInForeground,
        );
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _uploadProgress = 1;
        _uploadMessage = 'Short uploaded successfully';
        _isUploadActive = false;
      });
      _bannerTimer?.cancel();
      _bannerTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) setState(() => _uploadMessage = null);
      });
    } catch (error) {
      try {
        await notifications.clearShortsUploadNotification();
      } catch (_) {}
      if (!mounted) return;
      final message = shortPublished
          ? 'Your Short was published, but the feed could not refresh. Pull down to refresh Shorts.'
          : 'Your Short could not be uploaded or published. Check your connection and try again.';
      setState(() {
        _isUploadActive = false;
        _uploadFailed = true;
        _uploadMessage = message;
      });
      _bannerTimer?.cancel();
      _bannerTimer = Timer(const Duration(seconds: 6), () {
        if (mounted) setState(() => _uploadMessage = null);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColor.error,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  void _toggleMute() {
    setState(() => _isMuted = !_isMuted);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    // Home content extends 57 px below the viewport, behind the ~52 px nav.
    final effectiveBottomPadding =
        widget.bottomPadding ??
        (widget.showBackButton ? 12 + bottomInset : 120 + bottomInset);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          BlocConsumer<ShortsBloc, ShortsState>(
            listenWhen: (previous, current) =>
                previous.videos != current.videos && current.videos.isNotEmpty,
            listener: (context, state) {
              _checkAndScrollToTarget(state.videos);
              final urls = state.videos.map((v) => v.introVideoUrl).toList();
              VideoCacheService().preloadAdjacentVideos(
                urls,
                state.currentIndex % state.videos.length,
              );
            },
            builder: (context, state) {
              if (state.videos.isNotEmpty) {
                _checkAndScrollToTarget(state.videos);
              }

              if (state.status == ShortsStatus.loading &&
                  state.videos.isEmpty) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColor.primaryBlue),
                );
              }

              if (state.status == ShortsStatus.error && state.videos.isEmpty) {
                return _buildErrorState(context);
              }

              if (state.videos.isEmpty) {
                return Padding(
                  padding: EdgeInsets.only(bottom: effectiveBottomPadding / 2),
                  child: ShortsEmptyView(onUpload: startUpload),
                );
              }

              final isLooping = state.videos.length > 1;
              final itemCount = isLooping
                  ? state.videos.length * 1000
                  : state.videos.length;

              return RefreshIndicator(
                color: AppColor.primaryBlue,
                onRefresh: () async {
                  context.read<ShortsBloc>().add(
                    const FetchIntroVideosEvent(isRefresh: true),
                  );
                },
                child: PageView.builder(
                  controller: _pageController,
                  scrollDirection: Axis.vertical,
                  itemCount: itemCount,
                  onPageChanged: (index) {
                    final actualIndex = index % state.videos.length;
                    context.read<ShortsBloc>().add(
                      ShortsPageChangedEvent(actualIndex),
                    );
                    final urls = state.videos
                        .map((v) => v.introVideoUrl)
                        .toList();
                    VideoCacheService().preloadAdjacentVideos(
                      urls,
                      actualIndex,
                    );
                  },
                  itemBuilder: (context, index) {
                    final actualIndex = index % state.videos.length;
                    final video = state.videos[actualIndex];
                    final isPlaybackActive =
                        widget.isVisible &&
                        _isAppInForeground &&
                        _isTopRoute &&
                        actualIndex ==
                            (state.currentIndex % state.videos.length);

                    return ShortsVideoCard(
                      key: ValueKey('${video.id}_$index'),
                      video: video,
                      isActive: isPlaybackActive,
                      isMuted: _isMuted,
                      isPlaybackLocked: _isUploadActive,
                      bottomPadding: effectiveBottomPadding,
                      onToggleMute: _toggleMute,
                      onToggleLike: () {
                        context.read<ShortsBloc>().add(
                          ToggleShortLikeEvent(video.id),
                        );
                      },
                      onToggleBookmark: () {
                        context.read<ShortsBloc>().add(
                          ToggleShortBookmarkEvent(video.userId),
                        );
                      },
                      onToggleFollow: () {
                        context.read<ShortsBloc>().add(
                          ToggleShortFollowEvent(video.userId),
                        );
                      },
                    );
                  },
                ),
              );
            },
          ),
          // Top Navigation Bar with Back Button (only when opened as standalone sub-screen)
          if (widget.showBackButton)
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              left: 16,
              right: 16,
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.maybePop(context),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: Colors.black45,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Peers Shorts',
                    style: AppTypography.titleMedium.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      shadows: const [
                        Shadow(color: Colors.black87, blurRadius: 8),
                      ],
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: startUpload,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        gradient: AppColor.brandGradient,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black45,
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.add_rounded,
                            color: Colors.white,
                            size: 13,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Upload Short',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (_uploadMessage != null || _isUploadActive)
            Positioned(
              top: widget.showBackButton
                  ? MediaQuery.paddingOf(context).top + 58
                  : 8,
              left: 12,
              right: 12,
              child: _buildUploadBanner(),
            ),
        ],
      ),
    );
  }

  Widget _buildUploadBanner() {
    final active = _isUploadActive;
    final color = _uploadFailed ? AppColor.error : AppColor.primaryBlue;
    return Material(
      color: Colors.black.withValues(alpha: 0.88),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  _uploadFailed
                      ? Icons.error_outline
                      : (active
                            ? Icons.cloud_upload_outlined
                            : Icons.check_circle_outline),
                  color: Colors.white,
                  size: 19,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    _uploadMessage ?? 'Uploading your Short',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (active)
                  Text(
                    '${(_uploadProgress * 100).round()}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            if (active) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: LinearProgressIndicator(
                  value: _uploadProgress,
                  minHeight: 5,
                  backgroundColor: Colors.white24,
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColor.error.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(
                  Icons.cloud_off_rounded,
                  size: 34,
                  color: AppColor.error,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Title
            Text(
              'Unable to Load Shorts',
              style: AppTypography.titleMedium.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),

            // Subtitle
            Text(
              'Unable to load data. Please check your internet connection and try again.',
              style: AppTypography.bodySmall.copyWith(
                color: Colors.white54,
                height: 1.45,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),

            // Retry button
            SizedBox(
              width: 200,
              height: 44,
              child: ElevatedButton.icon(
                onPressed: () => context.read<ShortsBloc>().add(
                  const FetchIntroVideosEvent(isRefresh: true),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.primaryBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(
                  'Retry',
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Help & Support button – styled for dark background
            SizedBox(
              width: 200,
              height: 40,
              child: OutlinedButton.icon(
                onPressed: () =>
                    SupportPromptSheet.show(context, screenName: 'Shorts'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white70,
                  side: const BorderSide(color: Colors.white24),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(
                  Icons.help_outline_rounded,
                  size: 16,
                  color: Colors.white54,
                ),
                label: Text(
                  'Help & Support',
                  style: AppTypography.bodySmall.copyWith(
                    fontWeight: FontWeight.w500,
                    color: Colors.white70,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
