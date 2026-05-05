import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:unity/screen/tutorial_player_screen.dart';

class TutorialsScreen extends StatefulWidget {
  const TutorialsScreen({super.key});

  @override
  State<TutorialsScreen> createState() => _TutorialsScreenState();
}

class _TutorialsScreenState extends State<TutorialsScreen> {
  final List<Map<String, String>> _videos = [
    {
      'id': '_uQrJ0TkZlc',
      'title': 'Python Tutorial for Beginners [Full Course]',
      'duration': '6:14:07',
      'views': '35M views',
    },
    {
      'id': 'W6NZfCO5SIk',
      'title': 'JavaScript Tutorial for Beginners: Learn JavaScript in 1 Hour',
      'duration': '48:16',
      'views': '12M views',
    },
    {
      'id': 'Ke90Tje7VS0',
      'title': 'React Tutorial for Beginners',
      'duration': '2:25:26',
      'views': '7M views',
    },
    {
      'id': 'gfkTfcpWqAY',
      'title': 'C# Tutorial For Beginners - Learn C# Basics in 1 Hour',
      'duration': '1:12:35',
      'views': '6M views',
    },
    {
      'id': 'SqcY0GlETPk',
      'title': 'React Native Tutorial for Beginners - Build a React Native App',
      'duration': '2:07:05',
      'views': '3M views',
    },
    {
      'id': 'pTB0EiLXUC8',
      'title': 'Object-oriented Programming in 7 minutes | Mosh',
      'duration': '7:32',
      'views': '4M views',
    },
  ];

  static bool _hasLoadedOnce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_hasLoadedOnce) {
      _precacheAllData();
      _hasLoadedOnce = true;
    }
  }

  void _precacheAllData() {
    for (var video in _videos) {
      final url = 'https://img.youtube.com/vi/${video['id']}/maxresdefault.jpg';
      precacheImage(CachedNetworkImageProvider(url), context);
    }
    precacheImage(
      const NetworkImage(
        'https://ui-avatars.com/api/?name=Mosh&background=0D8ABC&color=fff&size=128',
      ),
      context,
    );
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
      body: CustomScrollView(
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
                  _hasLoadedOnce
                      ? Text(
                          'Learn with Mosh',
                          style: AppTypography.title.bold.withColor(
                            AppColor.textHeading,
                          ),
                        )
                      : Text(
                              'Learn with Mosh',
                              style: AppTypography.title.bold.withColor(
                                AppColor.textHeading,
                              ),
                            )
                            .animate()
                            .fadeIn(duration: 400.ms)
                            .slideY(begin: 0.2, end: 0),
                  SizedBox(height: scaleFor(8)),
                  _hasLoadedOnce
                      ? Text(
                          'Master programming and become a professional software engineer with these selected tutorials.',
                          style: AppTypography.body.withColor(
                            AppColor.textSecondary,
                          ),
                        )
                      : Text(
                              'Master programming and become a professional software engineer with these selected tutorials.',
                              style: AppTypography.body.withColor(
                                AppColor.textSecondary,
                              ),
                            )
                            .animate()
                            .fadeIn(duration: 400.ms, delay: 100.ms)
                            .slideY(begin: 0.2, end: 0),
                ],
              ),
            ),
          ),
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
                          backgroundImage: const NetworkImage(
                            'https://ui-avatars.com/api/?name=Mosh&background=0D8ABC&color=fff&size=128',
                          ),
                        ),
                        SizedBox(width: scaleFor(8)),
                        Expanded(
                          child: Text(
                            'Programming with Mosh • ${video['views']}',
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
