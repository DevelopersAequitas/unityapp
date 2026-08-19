import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:unity/screen/tutorial_player_screen.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class TutorialsScreen extends StatefulWidget {
  const TutorialsScreen({super.key});

  @override
  State<TutorialsScreen> createState() => _TutorialsScreenState();
}

class _TutorialsScreenState extends State<TutorialsScreen> {
  static final List<Map<String, String>> _cachedVideos = [];
  final List<Map<String, String>> _videos = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    if (_cachedVideos.isNotEmpty) {
      _videos.addAll(_cachedVideos);
      _isLoading = false;
    } else {
      _fetchVideoDetails();
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _isLoading = true;
    });
    await _fetchVideoDetails(forceRefresh: true);
  }

  Future<void> _fetchVideoDetails({bool forceRefresh = false}) async {
    if (forceRefresh) {
      _cachedVideos.clear();
    }

    final List<String> fetchedVideoIds = [];

    try {
      final response = await http.get(
        Uri.parse('https://peersunity.com/api/v1/tutorials'),
      );
      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = json.decode(response.body);
        if (responseData['success'] == true && responseData['data'] != null) {
          final data = responseData['data'];
          if (data is Map && data.containsKey('tutorials')) {
            final tutorialsList = data['tutorials'] as List;
            for (var item in tutorialsList) {
              if (item['video_id'] != null) {
                fetchedVideoIds.add(item['video_id'].toString());
              }
            }
          } else if (data is Map && data.containsKey('tutorial')) {
            // Just in case it returns a single tutorial
            if (data['tutorial']['video_id'] != null) {
              fetchedVideoIds.add(data['tutorial']['video_id'].toString());
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching tutorial IDs from API: $e');
    }

    // Fallback if API fails or returns empty
    if (fetchedVideoIds.isEmpty) {
      fetchedVideoIds.add('ZazxlEXKXKw');
    }

    final yt = YoutubeExplode();
    final List<Map<String, String>> loadedVideos = [];

    for (String id in fetchedVideoIds) {
      try {
        final video = await yt.videos.get(id);
        final channel = await yt.channels.get(video.channelId);

        String durationStr = 'Live/Shorts';
        if (video.duration != null) {
          durationStr =
              '${video.duration!.inMinutes}:${(video.duration!.inSeconds % 60).toString().padLeft(2, '0')}';
        }

        String viewsStr = '';
        if (video.engagement.viewCount > 1000000) {
          viewsStr =
              '${(video.engagement.viewCount / 1000000).toStringAsFixed(1)}M views';
        } else if (video.engagement.viewCount > 1000) {
          viewsStr =
              '${(video.engagement.viewCount / 1000).toStringAsFixed(1)}K views';
        } else {
          viewsStr = '${video.engagement.viewCount} views';
        }

        loadedVideos.add({
          'id': id,
          'title': video.title,
          'duration': durationStr,
          'views': viewsStr,
          'channelName': channel.title,
          'channelAvatar': channel.logoUrl,
          'channelUrl': channel.url,
        });
      } catch (e) {
        debugPrint('Error fetching youtube video $id: $e');
      }
    }

    yt.close();

    if (mounted) {
      _cachedVideos.clear();
      _cachedVideos.addAll(loadedVideos);
      setState(() {
        _videos.clear();
        _videos.addAll(loadedVideos);
        _isLoading = false;
      });
      _precacheAllData();
    }
  }

  void _precacheAllData() {
    for (var video in _videos) {
      final url = 'https://img.youtube.com/vi/${video['id']}/maxresdefault.jpg';
      precacheImage(CachedNetworkImageProvider(url), context);
      if (video['channelAvatar'] != null &&
          video['channelAvatar']!.isNotEmpty) {
        precacheImage(NetworkImage(video['channelAvatar']!), context);
      }
    }
  }

  void _playVideo(Map<String, String> video) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TutorialPlayerScreen(video: video),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final isSmallPhone = screenWidth < 360;

    double scaleFor(double base) {
      if (isSmallPhone) return base * 0.85;
      return base;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: const SharedAppBar(title: Text('Tutorials')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        color: AppColor.primary,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  scaleFor(20),
                  scaleFor(20),
                  scaleFor(20),
                  scaleFor(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _isLoading
                        ? Text(
                            AppEnvironment.product == Product.fampreneur
                                ? 'Learn with Fempreneur'
                                : (AppEnvironment.product == Product.greenpreneur
                                    ? 'Learn with Greenpreneur'
                                    : 'Learn with Peers Global'),
                            style: AppTypography.title.bold.withColor(
                              AppColor.textHeading,
                            ),
                          )
                        : Text(
                            AppEnvironment.product == Product.fampreneur
                                ? 'Learn with Fempreneur'
                                : (AppEnvironment.product == Product.greenpreneur
                                    ? 'Learn with Greenpreneur'
                                    : 'Learn with Peers Global'),
                            style: AppTypography.title.bold.withColor(
                              AppColor.textHeading,
                            ),
                          )
                              .animate()
                              .fadeIn(duration: 400.ms)
                              .slideY(begin: 0.2, end: 0),
                    SizedBox(height: scaleFor(2)),
                  ],
                ),
              ),
            ),
            if (_isLoading)
              SliverPadding(
                padding: EdgeInsets.all(scaleFor(20)),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    return Padding(
                      padding: EdgeInsets.only(bottom: scaleFor(20)),
                      child: ShimmerContainer(
                        width: double.infinity,
                        height: scaleFor(260),
                        borderRadius: scaleFor(16),
                      ),
                    );
                  }, childCount: 3),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.all(scaleFor(20)),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final video = _videos[index];
                    return Padding(
                      padding: EdgeInsets.only(bottom: scaleFor(20)),
                      child: _buildVideoCard(video, scaleFor, index),
                    );
                  }, childCount: _videos.length),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoCard(
    Map<String, String> video,
    double Function(double) scaleFor,
    int index,
  ) {
    final thumbnailUrl =
        'https://img.youtube.com/vi/${video['id']}/maxresdefault.jpg';
    // Fallback to hqdefault.jpg if maxresdefault is not available in some cases,
    // but cached_network_image will handle the image loading gracefully.

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(scaleFor(16)),
        border: Border.all(color: AppColor.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: scaleFor(12),
            offset: Offset(0, scaleFor(4)),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _playVideo(video),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Thumbnail area
              Stack(
                alignment: Alignment.center,
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: CachedNetworkImage(
                      imageUrl: thumbnailUrl,
                      fit: BoxFit.cover,
                      errorWidget: (context, url, error) => Container(
                        color: AppColor.borderLight,
                        child: const Icon(Icons.error_outline),
                      ),
                      placeholder: (context, url) => Container(
                        color: AppColor.backgroundLight,
                        child: const Center(child: CircularProgressIndicator()),
                      ),
                    ),
                  ),
                  // Play Button Overlay
                  Container(
                    width: scaleFor(56),
                    height: scaleFor(56),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: scaleFor(36),
                    ),
                  ),
                  // Duration badge
                  Positioned(
                    bottom: scaleFor(8),
                    right: scaleFor(8),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: scaleFor(8),
                        vertical: scaleFor(4),
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(scaleFor(6)),
                      ),
                      child: Text(
                        video['duration'] ?? '',
                        style: AppTypography.bodySmall
                            .withColor(Colors.white)
                            .copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
              // Video Info
              Padding(
                padding: EdgeInsets.all(scaleFor(16)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      video['title'] ?? '',
                      style: AppTypography.titleSmall.bold.withColor(
                        AppColor.textHeading,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: scaleFor(8)),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: scaleFor(12),
                          backgroundColor: AppColor.primaryUltraLight,
                          backgroundImage: NetworkImage(
                            video['channelAvatar'] ??
                                'https://ui-avatars.com/api/?name=Peers+Global&background=0D8ABC&color=fff&size=128',
                          ),
                        ),
                        SizedBox(width: scaleFor(8)),
                        Expanded(
                          child: Text(
                            '${video['channelName'] ?? (AppEnvironment.product == Product.fampreneur ? 'Fempreneur' : (AppEnvironment.product == Product.greenpreneur ? 'Greenpreneur' : 'Peers Global'))} • ${video['views'] ?? ''}',
                            style: AppTypography.bodyMedium.withColor(
                              AppColor.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
