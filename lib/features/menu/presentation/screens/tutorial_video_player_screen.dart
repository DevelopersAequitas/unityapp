import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import '../../../../core/theme/app_color.dart';

/// In-app tutorial video player supporting both YouTube URLs (youtube_player_flutter)
/// and direct video URLs (Chewie + VideoPlayer), with play/pause, seek, and fullscreen controls.
class TutorialVideoPlayerScreen extends StatefulWidget {
  final String title;
  final String videoUrl;

  const TutorialVideoPlayerScreen({
    super.key,
    required this.title,
    required this.videoUrl,
  });

  @override
  State<TutorialVideoPlayerScreen> createState() =>
      _TutorialVideoPlayerScreenState();
}

class _TutorialVideoPlayerScreenState extends State<TutorialVideoPlayerScreen> {
  YoutubePlayerController? _ytController;
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  String? _extractYoutubeId(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null) return null;
    final host = uri.host.toLowerCase();
    if (host.contains('youtu.be') && uri.pathSegments.isNotEmpty) {
      return uri.pathSegments.first;
    }
    if (host.contains('youtube.com')) {
      if (uri.queryParameters['v']?.isNotEmpty == true) {
        return uri.queryParameters['v'];
      }
      if (uri.pathSegments.length >= 2 &&
          (uri.pathSegments.first == 'embed' ||
              uri.pathSegments.first == 'shorts')) {
        return uri.pathSegments[1];
      }
    }
    return null;
  }

  Future<void> _initPlayer() async {
    final rawUrl = widget.videoUrl.trim();
    if (rawUrl.isEmpty) {
      setState(() => _errorText = 'Invalid tutorial video URL.');
      return;
    }

    final ytId = _extractYoutubeId(rawUrl);
    if (ytId != null && ytId.isNotEmpty) {
      _ytController = YoutubePlayerController.fromVideoId(
        videoId: ytId,
        autoPlay: true,
        params: const YoutubePlayerParams(
          showControls: true,
          showFullscreenButton: true,
          mute: false,
          strictRelatedVideos: true,
        ),
      );
      setState(() {});
      return;
    }

    // Direct video file (.mp4, .m3u8, etc.)
    try {
      final vc = VideoPlayerController.networkUrl(Uri.parse(rawUrl));
      await vc.initialize();
      if (!mounted) {
        await vc.dispose();
        return;
      }
      final cc = ChewieController(
        videoPlayerController: vc,
        autoPlay: true,
        looping: false,
        allowFullScreen: true,
        allowMuting: true,
        allowPlaybackSpeedChanging: true,
        showControls: true,
        materialProgressColors: ChewieProgressColors(
          playedColor: AppColor.primaryBlue,
          handleColor: AppColor.primaryPink,
          backgroundColor: Colors.white24,
          bufferedColor: Colors.white54,
        ),
      );
      setState(() {
        _videoController = vc;
        _chewieController = cc;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _errorText = 'Unable to play this video.');
      }
    }
  }

  @override
  void dispose() {
    _ytController?.close();
    _chewieController?.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_ytController != null) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: Text(
            widget.title.isNotEmpty ? widget.title : 'Tutorial',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: Center(
          child: YoutubePlayer(controller: _ytController!),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          widget.title.isNotEmpty ? widget.title : 'Tutorial',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Center(
        child: _errorText != null
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _errorText!,
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
              )
            : _chewieController != null
                ? Chewie(controller: _chewieController!)
                : const CircularProgressIndicator(color: Colors.white),
      ),
    );
  }
}
