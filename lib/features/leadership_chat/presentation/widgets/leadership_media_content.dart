import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';
import 'package:unity/features/home/presentation/widgets/post_card/optimized_video_player.dart';
import 'package:unity/features/leadership_chat/domain/entities/leadership_message.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/voice_message_player.dart';

class LeadershipMediaContent extends StatelessWidget {
  final LeadershipMessage message;
  final bool isMe;

  const LeadershipMediaContent({
    super.key,
    required this.message,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    if (message.messageType == 'image') {
      return _buildImageContent(context);
    } else if (message.messageType == 'audio' ||
        message.messageType == 'voice' ||
        message.messageType == 'voice_note') {
      return _buildVoiceContent();
    } else if (message.messageType == 'video') {
      return _buildVideoContent(context);
    }
    return Text(
      message.messageText,
      style: AppTypography.bodyMedium.withColor(
        isMe ? Colors.black : Colors.black,
      ),
    );
  }

  Widget _buildImageContent(BuildContext context) {
    final url = message.attachment ?? '';
    final bool hasValidUrl = url.isNotEmpty && url.startsWith('http');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: hasValidUrl ? () => _showFullScreenImage(context, url) : null,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: hasValidUrl
                ? Image.network(
                    url,
                    height: 200,
                    width: 200,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        _buildErrorPlaceholder(),
                  )
                : _buildErrorPlaceholder(),
          ),
        ),
        if (message.messageText.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              message.messageText,
              style: AppTypography.bodyMedium.withColor(
                isMe ? const Color.fromARGB(255, 0, 0, 0) : Colors.black,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildErrorPlaceholder() {
    return Container(
      height: 200,
      width: 200,
      color: Colors.grey[100],
      child: const Icon(Icons.broken_image_outlined, color: Colors.grey),
    );
  }

  Widget _buildVideoContent(BuildContext context) {
    final url = message.attachment ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => _playVideo(context, url),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                height: 150,
                width: 200,
                decoration: BoxDecoration(
                  color: Colors.black12,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.video_library_outlined,
                  size: 40,
                  color: Colors.grey,
                ),
              ),
              const CircleAvatar(
                backgroundColor: Colors.white70,
                child: Icon(Icons.play_arrow, color: Colors.black87),
              ),
            ],
          ),
        ),
        if (message.messageText.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              message.messageText,
              style: AppTypography.bodyMedium.withColor(
                isMe ? Colors.white : Colors.black,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildVoiceContent() {
    return VoiceMessagePlayer(
      audioUrl: message.attachment ?? '',
      duration: "0:00",
    );
  }

  void _showFullScreenImage(BuildContext context, String url) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            iconTheme: const IconThemeData(color: Colors.white),
          ),
          body: Center(
            child: PhotoView(
              imageProvider: NetworkImage(url),
              minScale: PhotoViewComputedScale.contained,
            ),
          ),
        ),
      ),
    );
  }

  void _playVideo(BuildContext context, String url) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            iconTheme: const IconThemeData(color: Colors.white),
          ),
          body: Center(child: OptimizedVideoPlayer(videoUrl: url)),
        ),
      ),
    );
  }
}
