import 'package:flutter/material.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';

class TutorialPlayerScreen extends StatefulWidget {
  final Map<String, String> video;

  const TutorialPlayerScreen({super.key, required this.video});

  @override
  State<TutorialPlayerScreen> createState() => _TutorialPlayerScreenState();
}

class _TutorialPlayerScreenState extends State<TutorialPlayerScreen> {
  late YoutubePlayerController _controller;
  bool _isPlayerReady = false;

  @override
  void initState() {
    super.initState();
    _controller = YoutubePlayerController(
      initialVideoId: widget.video['id']!,
      flags: const YoutubePlayerFlags(autoPlay: true, mute: false),
    )..addListener(_listener);
  }

  void _listener() {
    if (_isPlayerReady && mounted && !_controller.value.isFullScreen) {
      setState(() {});
    }
  }

  @override
  void deactivate() {
    _controller.pause();
    super.deactivate();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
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

    return YoutubePlayerBuilder(
      onExitFullScreen: () {
        // The player forces portraitUp after exiting fullscreen. This is expected.
      },
      player: YoutubePlayer(
        controller: _controller,
        showVideoProgressIndicator: true,
        progressIndicatorColor: AppColor.primary,
        topActions: <Widget>[
          const SizedBox(width: 8.0),
          Expanded(
            child: Text(
              _controller.metadata.title,
              style: const TextStyle(color: Colors.white, fontSize: 18.0),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
        onReady: () {
          _isPlayerReady = true;
        },
      ),
      builder: (context, player) {
        return Scaffold(
          backgroundColor: const Color(0xFFF8F9FA),
          appBar: SharedAppBar(title: Text('Now Playing')),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              player,
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(scaleFor(20)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.video['title'] ?? '',
                        style: AppTypography.title.bold.withColor(
                          AppColor.textHeading,
                        ),
                      ),
                      SizedBox(height: scaleFor(12)),
                      // Row(
                      //   children: [
                      //     CircleAvatar(
                      //       radius: scaleFor(16),
                      //       backgroundColor: AppColor.primaryUltraLight,
                      //       backgroundImage: NetworkImage(
                      //         widget.video['channelAvatar'] ?? 'https://ui-avatars.com/api/?name=Peers+Global&background=0D8ABC&color=fff&size=128',
                      //       ),
                      //     ),
                      //     SizedBox(width: scaleFor(12)),
                      //     Expanded(
                      //       child: Column(
                      //         crossAxisAlignment: CrossAxisAlignment.start,
                      //         children: [
                      //           Text(
                      //             widget.video['channelName'] ?? 'Peers Global',
                      //             style: AppTypography.titleSmall.bold.withColor(AppColor.textHeading),
                      //           ),
                      //           SizedBox(height: scaleFor(2)),
                      //           Text(
                      //             '${widget.video['views']} • ${widget.video['duration']}',
                      //             style: AppTypography.bodyMedium.withColor(AppColor.textSecondary),
                      //           ),
                      //         ],
                      //       ),
                      //     ),
                      //   ],
                      // ),
                      // SizedBox(height: scaleFor(24)),
                      // Container(
                      //   padding: EdgeInsets.all(scaleFor(16)),
                      //   decoration: BoxDecoration(
                      //     color: Colors.white,
                      //     borderRadius: BorderRadius.circular(scaleFor(12)),
                      //     border: Border.all(color: AppColor.borderLight),
                      //   ),
                      //   child: Text(
                      //     'Enjoy this comprehensive tutorial! Make sure to follow along with maximize your learning.',
                      //     style: AppTypography.body.withColor(AppColor.textSecondary),
                      //   ),
                      // ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
