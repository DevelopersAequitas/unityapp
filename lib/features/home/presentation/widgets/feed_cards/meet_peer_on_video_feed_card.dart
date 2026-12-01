import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/utils/media_url_utils.dart';
import 'package:unity_app/features/home/presentation/widgets/feed_cards/theme/timeline_card_theme.dart';

/// Wave 3 - Widget 11: Meet a Peer on 1-on-1 Video (`L2 Spotlight`)
/// Recommends a high-synergy peer for a structured 15-minute 1-on-1 video call.
class MeetPeerOnVideoFeedCard extends StatelessWidget {
  final String peerId;
  final String peerName;
  final String? peerPhotoUrl;
  final String companyName;
  final String city;
  final String industry;
  final String matchReason;
  final String nextSlotText;
  final VoidCallback? onBookTap;

  const MeetPeerOnVideoFeedCard({
    super.key,
    required this.peerId,
    required this.peerName,
    this.peerPhotoUrl,
    required this.companyName,
    this.city = '',
    this.industry = 'Business Collaboration',
    this.matchReason =
        'Cross-chapter peer match: complementary business synergy in your network.',
    this.nextSlotText = 'Open for 1-on-1 networking',
    this.onBookTap,
  });

  void _openChat(BuildContext context) {
    if (peerId.isNotEmpty) {
      Navigator.pushNamed(
        context,
        AppRoutes.directChat,
        arguments: {
          'peerUserId': peerId,
          'peerName': peerName,
          'initialMessage':
              'Hi $peerName, Unity matched us for a 1-on-1 catchup regarding $industry. Would love to connect!',
        },
      );
    }
  }

  void _openProfile(BuildContext context) {
    if (peerId.isNotEmpty) {
      Navigator.pushNamed(context, AppRoutes.peerProfile, arguments: peerId);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (peerId.isEmpty || peerName.isEmpty) return const SizedBox.shrink();
    final resolvedPhoto = peerPhotoUrl != null
        ? MediaUrlUtils.resolve(peerPhotoUrl!)
        : null;

    return Container(
      margin: TimelineCardTheme.cardMargin,
      decoration: TimelineCardTheme.standardCardDecoration,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: TimelineCardTheme.actionBlue.withOpacity(0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.video_call_rounded,
                    size: 20,
                    color: TimelineCardTheme.actionBlue,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '1-ON-1 VIDEO NETWORKING',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: TimelineCardTheme.actionBlue,
                        ),
                      ),
                      Text(
                        'Smart Peer Synergy Match',
                        style: TimelineCardTheme.captionStyle.copyWith(
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Peer Identity & Match Reason
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () => _openProfile(context),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: TimelineCardTheme.feedMist,
                        backgroundImage: resolvedPhoto != null
                            ? CachedNetworkImageProvider(resolvedPhoto)
                            : null,
                        child: resolvedPhoto == null
                            ? Text(
                                peerName.isNotEmpty
                                    ? peerName[0].toUpperCase()
                                    : 'P',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: TimelineCardTheme.navy,
                                  fontSize: 18,
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              peerName,
                              style: TimelineCardTheme.titleMedium.copyWith(
                                fontSize: 16,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$companyName · $city',
                              style: TimelineCardTheme.captionStyle.copyWith(
                                fontSize: 12.5,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              industry,
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: TimelineCardTheme.actionBlue,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Match Reason Card
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: TimelineCardTheme.feedMist.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: TimelineCardTheme.feedMist),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.auto_awesome,
                        size: 16,
                        color: TimelineCardTheme.gold,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          matchReason,
                          style: TimelineCardTheme.bodyRegular.copyWith(
                            fontSize: 12.5,
                            color: TimelineCardTheme.navy,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Next Available Slot Tag
                Row(
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 15,
                      color: TimelineCardTheme.actionBlue,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      nextSlotText,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: TimelineCardTheme.navy,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Primary CTA Button
                SizedBox(
                  width: double.infinity,
                  height: TimelineCardTheme.buttonHeight,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      if (onBookTap != null) {
                        onBookTap!();
                      } else {
                        _openChat(context);
                      }
                    },
                    icon: const Icon(
                      Icons.videocam_rounded,
                      size: 20,
                      color: Colors.white,
                    ),
                    label: const Text(
                      'Book 15-Min Video Catchup',
                      style: TimelineCardTheme.buttonText,
                    ),
                    style: TimelineCardTheme.primaryButtonStyle.copyWith(
                      backgroundColor: WidgetStateProperty.all(
                        TimelineCardTheme.actionBlue,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Secondary CTA Button: Message First
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _openChat(context),
                    icon: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 16,
                      color: TimelineCardTheme.navy,
                    ),
                    label: const Text(
                      'Message First',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: TimelineCardTheme.navy,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      side: const BorderSide(
                        color: TimelineCardTheme.feedMist,
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          TimelineCardTheme.buttonRadius,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
