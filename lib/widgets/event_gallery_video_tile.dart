import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/event_gallery_video_fullscreen.dart';

class EventGalleryVideoTile extends StatelessWidget {
  const EventGalleryVideoTile({
    super.key,
    required this.itemId,
    required this.videoUrl,
    required this.thumbnailUrl,
    required this.headers,
    this.borderRadius = 12,
  });

  final String itemId;
  final String videoUrl;
  final String thumbnailUrl;
  final Map<String, String> headers;
  final double borderRadius;

  Widget _buildThumbnail() {
    if (thumbnailUrl.isNotEmpty) {
      return Image.network(
        thumbnailUrl,
        headers: headers,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
            const ColoredBox(color: Color(0xFFBDBDBD)),
      );
    }

    // No thumbnail (your API returns null); show a lightweight placeholder.
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4A4A4A), Color(0xFF1F1F1F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }

  Widget _buildPlayOverlay() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: Colors.black.withValues(alpha: 0.35),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.25),
            width: 1,
          ),
        ),
        child: const Icon(
          Icons.play_arrow_rounded,
          color: Colors.white70,
          size: 28,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => EventGalleryVideoFullScreen(
                  videoUrl: videoUrl,
                  headers: headers,
                  placeholder: _buildThumbnail(),
                ),
              ),
            );
          },
          splashColor: Colors.white12,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _buildThumbnail(),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.0),
                      Colors.black.withValues(alpha: 0.28),
                    ],
                  ),
                ),
              ),
              _buildPlayOverlay(),
            ],
          ),
        ),
      ),
    );
  }
}
