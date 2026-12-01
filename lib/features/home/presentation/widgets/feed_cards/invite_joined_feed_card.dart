import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/utils/media_url_utils.dart';
import 'package:unity_app/features/home/presentation/widgets/feed_cards/theme/timeline_card_theme.dart';

/// Wave 3 - Widget 17: Someone Joined via Your Invite (`L8 Celebration`)
/// Celebrates a successful peer invitation, rewards impact points, and prompts an immediate welcome.
class InviteJoinedFeedCard extends StatelessWidget {
  final String newPeerId;
  final String newPeerName;
  final String? newPeerPhotoUrl;
  final String newPeerCompany;
  final String newPeerCity;
  final int pointsEarned;
  final VoidCallback? onInviteMore;

  const InviteJoinedFeedCard({
    super.key,
    required this.newPeerId,
    required this.newPeerName,
    this.newPeerPhotoUrl,
    required this.newPeerCompany,
    this.newPeerCity = '',
    this.pointsEarned = 50,
    this.onInviteMore,
  });

  void _openChat(BuildContext context) {
    if (newPeerId.isNotEmpty) {
      Navigator.pushNamed(
        context,
        AppRoutes.directChat,
        arguments: {
          'peerUserId': newPeerId,
          'peerName': newPeerName,
          'initialMessage':
              'Welcome to PeersGlobal Unity, $newPeerName! Glad you accepted my invite. Feel free to explore our chapter and reach out whenever you need introductions!',
        },
      );
    }
  }

  void _shareInvite() {
    const text =
        'Grow your business with verified founders and cross-city trade alliances.\n'
        'Join me on the PeersGlobal Unity App using my invite link!';
    SharePlus.instance.share(ShareParams(text: text));
  }

  @override
  Widget build(BuildContext context) {
    if (newPeerId.isEmpty || newPeerName.isEmpty)
      return const SizedBox.shrink();
    final resolvedPhoto = newPeerPhotoUrl != null
        ? MediaUrlUtils.resolve(newPeerPhotoUrl!)
        : null;

    return Container(
      margin: TimelineCardTheme.cardMargin,
      decoration: TimelineCardTheme.standardCardDecoration,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Accent Gold Foil
          Container(
            height: 3.5,
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFFE4B24C),
                  Color(0xFFC8932A),
                  Color(0xFFE4B24C),
                ],
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Top Meta: Tag + Impact Points Pill
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: TimelineCardTheme.actionBlue.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.celebration_rounded,
                            size: 14,
                            color: TimelineCardTheme.actionBlue,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'INVITE ACCEPTED!',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                              color: TimelineCardTheme.actionBlue,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: TimelineCardTheme.gold.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '+$pointsEarned Impact Points',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFB38210),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Peer Avatar with Celebration Ring
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        TimelineCardTheme.gold,
                        TimelineCardTheme.actionBlue,
                      ],
                    ),
                  ),
                  child: CircleAvatar(
                    radius: 30,
                    backgroundColor: TimelineCardTheme.feedMist,
                    backgroundImage: resolvedPhoto != null
                        ? CachedNetworkImageProvider(resolvedPhoto)
                        : null,
                    child: resolvedPhoto == null
                        ? Text(
                            newPeerName.isNotEmpty
                                ? newPeerName[0].toUpperCase()
                                : 'P',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: TimelineCardTheme.navy,
                            ),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 10),

                // Name & Headline
                Text(
                  '$newPeerName Joined Your Circle!',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: TimelineCardTheme.navy,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 3),
                Text(
                  '$newPeerCompany · $newPeerCity',
                  style: TimelineCardTheme.captionStyle.copyWith(
                    fontSize: 12.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),

                // Reward & Encouragement Notice
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: TimelineCardTheme.feedMist.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Pooja accepted your invitation link. A quick welcome message helps new peers settle in faster!',
                    style: TimelineCardTheme.bodyRegular.copyWith(
                      fontSize: 12,
                      color: TimelineCardTheme.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 16),

                // Primary CTA: Say Welcome
                SizedBox(
                  width: double.infinity,
                  height: TimelineCardTheme.buttonHeight,
                  child: ElevatedButton.icon(
                    onPressed: () => _openChat(context),
                    icon: const Icon(
                      Icons.waving_hand_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                    label: Text(
                      'Say Welcome to ${newPeerName.split(' ').first}',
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

                // Secondary CTA: Invite More Peers
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    onPressed: onInviteMore ?? _shareInvite,
                    icon: const Icon(
                      Icons.person_add_alt_1_rounded,
                      size: 16,
                      color: TimelineCardTheme.navy,
                    ),
                    label: const Text(
                      'Invite More Peers to Your Network',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: TimelineCardTheme.navy,
                      ),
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
