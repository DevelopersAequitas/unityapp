import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:iconsax/iconsax.dart';

class FullScreenMediaPreview extends StatefulWidget {
  final String mediaUrl;
  final bool isVideo;
  final String? heroTag;

  const FullScreenMediaPreview({
    super.key,
    required this.mediaUrl,
    required this.isVideo,
    this.heroTag,
  });

  @override
  State<FullScreenMediaPreview> createState() => _FullScreenMediaPreviewState();
}

class _FullScreenMediaPreviewState extends State<FullScreenMediaPreview> {
  VideoPlayerController? _videoPlayerController;
  ChewieController? _chewieController;

  @override
  void initState() {
    super.initState();
    if (widget.isVideo) {
      _initVideo();
    }
  }

  Future<void> _initVideo() async {
    _videoPlayerController = VideoPlayerController.networkUrl(Uri.parse(widget.mediaUrl));
    
    try {
      await _videoPlayerController!.initialize();
      
      _chewieController = ChewieController(
        videoPlayerController: _videoPlayerController!,
        autoPlay: true,
        looping: true,
        aspectRatio: _videoPlayerController!.value.aspectRatio,
        allowFullScreen: false, // Already in full screen
        allowMuting: true,
        showControls: true,
        placeholder: const Center(child: CircularProgressIndicator(color: Colors.white)),
        errorBuilder: (context, errorMessage) {
          return Center(
            child: Text(
              errorMessage,
              style: const TextStyle(color: Colors.white),
            ),
          );
        },
      );
      
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint("Error initializing video: $e");
    }
  }

  @override
  void dispose() {
    _videoPlayerController?.dispose();
    _chewieController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Content
          widget.isVideo
              ? Center(
                  child: _chewieController != null &&
                          _chewieController!
                              .videoPlayerController.value.isInitialized
                      ? Chewie(controller: _chewieController!)
                      : const CircularProgressIndicator(color: Colors.white),
                )
              : _buildImageViewer(),

          // Back Button
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 10,
            child: InkWell(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.all(8),
                margin: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Colors.black26,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  widget.isVideo ? Icons.arrow_back : Icons.close,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageViewer() {
    final isNetworkImage = widget.mediaUrl.startsWith('http://') ||
        widget.mediaUrl.startsWith('https://');
    return SizedBox.expand(
      child: InteractiveViewer(
        minScale: 0.5,
        maxScale: 4.0,
        child: Center(
          child: Hero(
            tag: widget.heroTag ?? widget.mediaUrl,
            child: isNetworkImage
                ? Image.network(
                    widget.mediaUrl,
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Center(
                        child: CircularProgressIndicator(
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded /
                                  loadingProgress.expectedTotalBytes!
                              : null,
                          color: Colors.white,
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) =>
                        _buildErrorPlaceholder(),
                  )
                : Image.asset(
                    widget.mediaUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) =>
                        _buildErrorPlaceholder(),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorPlaceholder() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Iconsax.image, color: Colors.white54, size: 64),
        const SizedBox(height: 16),
        Text(
          'Failed to load image',
          style: AppTypography.bodySmall.copyWith(color: Colors.white70),
        ),
      ],
    );
  }
}
