import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/utils/media_url_utils.dart';
import 'package:unity_app/core/widgets/app_snack_bar.dart';
import 'package:unity_app/features/peers/domain/entities/peer_entity.dart';
import 'theme/timeline_card_theme.dart';

/// 02 Welcome Newest Peers (Wave 1 | Layout: L1 Face rail)
///
/// Surfaces 3 to 5 new entrepreneurs who recently joined the platform.
/// A warm welcome in the first 7 days significantly improves member retention.
class WelcomeNewestPeersFeedCard extends StatelessWidget {
  final List<PeerEntity> newestPeers;
  final VoidCallback? onDismiss;

  const WelcomeNewestPeersFeedCard({
    super.key,
    required this.newestPeers,
    this.onDismiss,
  });

  void _onSayWelcome(BuildContext context, PeerEntity peer) {
    final peerName = peer.displayName.isNotEmpty ? peer.displayName : 'Peer';
    final peerId = peer.id;

    if (peerId.isNotEmpty) {
      Navigator.of(context).pushNamed(
        AppRoutes.directChat,
        arguments: {
          'peerId': peerId,
          'peerName': peerName,
          'peerAvatar': peer.profilePhotoUrl != null
              ? MediaUrlUtils.resolve(peer.profilePhotoUrl!)
              : null,
          'initial_message':
              'Welcome to PeersGlobal, $peerName! Excited to connect and grow together.',
        },
      );
    } else {
      AppSnackBar.showSuccess(context, 'Welcome note sent to $peerName!');
    }
  }

  void _onViewProfile(BuildContext context, PeerEntity peer) {
    if (peer.id.isNotEmpty) {
      Navigator.of(context).pushNamed(
        AppRoutes.peerProfile,
        arguments: peer.id,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (newestPeers.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: TimelineCardTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── 1. Header Row ───────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: TimelineCardTheme.red.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'COMMUNITY',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: TimelineCardTheme.red,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            '· New Joiners',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: TimelineCardTheme.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Welcome our newest peers',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: TimelineCardTheme.navy,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'New entrepreneurs just joined PeersGlobal. Say hello and welcome them.',
                        style: TextStyle(
                          fontSize: 12,
                          color: TimelineCardTheme.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onDismiss != null)
                  GestureDetector(
                    onTap: onDismiss,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: TimelineCardTheme.surfaceSubtle,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: TimelineCardTheme.textMuted,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // ── 2. Horizontal Face Rail ─────────────────────────────────────────
          SizedBox(
            height: 228,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: newestPeers.length,
              separatorBuilder: (context, index) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final peer = newestPeers[index];
                final photoUrl = peer.profilePhotoUrl != null
                    ? MediaUrlUtils.resolve(peer.profilePhotoUrl!)
                    : null;
                final name = peer.displayName.isNotEmpty ? peer.displayName : 'Peer';
                final business = peer.companyName ?? peer.category ?? 'Entrepreneur';
                final location = peer.city ?? 'India';
                const joined = 'Joined recently';

                return Container(
                  width: 180,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: TimelineCardTheme.cardBorder,
                      width: 1.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Avatar with red "New" ribbon
                      Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: TimelineCardTheme.mist,
                            backgroundImage: photoUrl != null
                                ? CachedNetworkImageProvider(photoUrl)
                                : null,
                            child: photoUrl == null
                                ? Text(
                                    name.isNotEmpty ? name[0].toUpperCase() : 'P',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: TimelineCardTheme.navy,
                                    ),
                                  )
                                : null,
                          ),
                          Positioned(
                            bottom: -4,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: TimelineCardTheme.red,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Colors.white,
                                  width: 1.5,
                                ),
                              ),
                              child: const Text(
                                'NEW',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      // Name
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: TimelineCardTheme.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),

                      // Business / Designation line
                      Text(
                        business,
                        style: const TextStyle(
                          fontSize: 11,
                          color: TimelineCardTheme.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),

                      if (peer.category != null &&
                          peer.category!.trim().isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: TimelineCardTheme.mist,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            peer.category!.trim(),
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                              color: TimelineCardTheme.navy,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],

                      // City
                      Text(
                        location,
                        style: const TextStyle(
                          fontSize: 10,
                          color: TimelineCardTheme.textMuted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),

                      const Spacer(),

                      // Primary Button: Say Welcome
                      SizedBox(
                        width: double.infinity,
                        height: 32,
                        child: ElevatedButton(
                          onPressed: () => _onSayWelcome(context, peer),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: TimelineCardTheme.primaryBlue,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            elevation: 0,
                          ),
                          child: const Text(
                            'Say Welcome',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 4),

                      // Secondary Link: View Profile
                      GestureDetector(
                        onTap: () => _onViewProfile(context, peer),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 2),
                          child: Text(
                            'View Profile',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: TimelineCardTheme.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
