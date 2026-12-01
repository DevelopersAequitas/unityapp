import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/utils/media_url_utils.dart';
import 'package:unity_app/features/home/presentation/widgets/feed_cards/theme/timeline_card_theme.dart';

/// Wave 3 - Widget 13: Message from the Founder (`L5 Founder Note`)
/// Direct, personal communication from the founder to the community, establishing trust,
/// transparency, and strategic vision.
class MessageFromFounderFeedCard extends StatelessWidget {
  final String founderName;
  final String founderTitle;
  final String? founderPhotoUrl;
  final String? videoUrl;
  final String? videoThumbnailUrl;
  final String noteHeadline;
  final String noteBody;
  final String noteDate;
  final VoidCallback? onReplyTap;
  final VoidCallback? onReadLetterTap;

  const MessageFromFounderFeedCard({
    super.key,
    this.founderName = 'Dr. Pravin Parmar',
    this.founderTitle = 'Founder, PeersGlobal',
    this.founderPhotoUrl,
    this.videoUrl,
    this.videoThumbnailUrl,
    this.noteHeadline = 'Why Peer Trust is Your Most Scalable Capital in 2026',
    this.noteBody = 'Every MSME has the capacity to build a national footprint. In this community, we do not trade transactions — we invest in long-term relationships and mutual integrity.',
    this.noteDate = 'November 2026 Edition',
    this.onReplyTap,
    this.onReadLetterTap,
  });

  void _handleReply(BuildContext context) {
    if (onReplyTap != null) {
      onReplyTap!();
    } else {
      Navigator.pushNamed(
        context,
        AppRoutes.directChat,
        arguments: {
          'peerUserId': 'founder_desk',
          'peerName': founderName,
          'initialMessage': 'Respected $founderName, reading your note on "$noteHeadline". Here are my thoughts:',
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final resolvedPhoto = founderPhotoUrl != null ? MediaUrlUtils.resolve(founderPhotoUrl!) : null;

    return Container(
      margin: TimelineCardTheme.cardMargin,
      decoration: TimelineCardTheme.standardCardDecoration,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Accent Foil
          Container(
            height: 3.5,
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFE4B24C), Color(0xFFC8932A), Color(0xFFE4B24C)],
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Founder Identity Row (Top)
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: TimelineCardTheme.gold,
                      ),
                      child: CircleAvatar(
                        radius: 22,
                        backgroundColor: TimelineCardTheme.feedMist,
                        backgroundImage: resolvedPhoto != null
                            ? CachedNetworkImageProvider(resolvedPhoto)
                            : null,
                        child: resolvedPhoto == null
                            ? const Text(
                                'P',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: TimelineCardTheme.navy,
                                  fontSize: 18,
                                ),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            founderName,
                            style: TimelineCardTheme.titleMedium.copyWith(fontSize: 15),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            founderTitle,
                            style: TimelineCardTheme.captionStyle.copyWith(fontSize: 11.5),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Optional Founder Video (supports any aspect ratio)
                if (videoUrl != null && videoUrl!.trim().isNotEmpty) ...[
                  GestureDetector(
                    onTap: onReadLetterTap ??
                        () => Navigator.pushNamed(context, AppRoutes.shorts),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: 160,
                          maxHeight: 320,
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: double.infinity,
                              color: Colors.black,
                              child: (videoThumbnailUrl != null &&
                                      videoThumbnailUrl!.trim().isNotEmpty)
                                  ? CachedNetworkImage(
                                      imageUrl: MediaUrlUtils.resolve(
                                        videoThumbnailUrl!,
                                      ),
                                      fit: BoxFit.contain,
                                      errorWidget: (_, _, _) =>
                                          const SizedBox(height: 180),
                                    )
                                  : const SizedBox(height: 180),
                            ),
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.65),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 32,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Note Headline
                Text(
                  noteHeadline,
                  style: TimelineCardTheme.titleLarge.copyWith(fontSize: 16, height: 1.3),
                ),
                const SizedBox(height: 10),

                // Note Body / Quote Box
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: TimelineCardTheme.feedMist.withOpacity(0.35),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: TimelineCardTheme.feedMist),
                  ),
                  child: Text(
                    '"$noteBody"',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                      color: TimelineCardTheme.navy,
                      height: 1.45,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Primary CTA: Reply to Founder
                SizedBox(
                  width: double.infinity,
                  height: TimelineCardTheme.buttonHeight,
                  child: ElevatedButton.icon(
                    onPressed: () => _handleReply(context),
                    icon: const Icon(Icons.reply_rounded, size: 20, color: Colors.white),
                    label: const Text(
                      'Reply to Founder Desk',
                      style: TimelineCardTheme.buttonText,
                    ),
                    style: TimelineCardTheme.primaryButtonStyle.copyWith(
                      backgroundColor: WidgetStateProperty.all(TimelineCardTheme.navy),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
