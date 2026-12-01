import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/utils/media_url_utils.dart';
import 'package:unity_app/features/peers/domain/entities/peer_entity.dart';
import 'theme/timeline_card_theme.dart';

/// 03 Same Business, Another City (Wave 1 | Layout: L1 Portrait rail)
///
/// Cross-city knowledge sharing between peers in the exact same business
/// category with zero client competition.
class SameBusinessAnotherCityFeedCard extends StatelessWidget {
  final String categoryName;
  final List<PeerEntity> crossCityPeers;
  final VoidCallback? onDismiss;

  const SameBusinessAnotherCityFeedCard({
    super.key,
    required this.categoryName,
    required this.crossCityPeers,
    this.onDismiss,
  });

  void _onSayHello(BuildContext context, PeerEntity peer) {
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
              'Hi $peerName, great to connect with a fellow $categoryName peer on PeersGlobal! Would love to exchange notes.',
        },
      );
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
    if (crossCityPeers.isEmpty) return const SizedBox.shrink();

    final effectiveCategory = categoryName.trim().isNotEmpty
        ? categoryName.trim()
        : (crossCityPeers.first.category ?? 'Business');

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: TimelineCardTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── 1. Header ───────────────────────────────────────────────────────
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
                              color: TimelineCardTheme.primaryBlue.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'DISCOVERY',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: TimelineCardTheme.primaryBlue,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            '· Cross-City Network',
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
                        'Same business, another city',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: TimelineCardTheme.navy,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'These $effectiveCategory peers work in other cities. Compare notes?',
                        style: const TextStyle(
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

          // ── 2. Horizontal Portrait Rail ─────────────────────────────────────
          SizedBox(
            height: 236,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: crossCityPeers.length,
              separatorBuilder: (context, index) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final peer = crossCityPeers[index];
                final photoUrl = peer.profilePhotoUrl != null
                    ? MediaUrlUtils.resolve(peer.profilePhotoUrl!)
                    : null;
                final name = peer.displayName.isNotEmpty ? peer.displayName : 'Peer';
                final company = peer.companyName ?? (peer.category != null ? '${peer.category} Studio' : 'Enterprise');
                final city = peer.city ?? 'Other City';

                return Container(
                  width: 184,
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

                      // Avatar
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

                      const SizedBox(height: 8),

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

                      // Business Name
                      Text(
                        company,
                        style: const TextStyle(
                          fontSize: 11,
                          color: TimelineCardTheme.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),

                      if (peer.designation != null &&
                          peer.designation!.trim().isNotEmpty)
                        Text(
                          peer.designation!.trim(),
                          style: const TextStyle(
                            fontSize: 10,
                            color: TimelineCardTheme.textSecondary,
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

                      if (peer.city != null && peer.city!.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            peer.city!.trim(),
                            style: const TextStyle(
                              fontSize: 10,
                              color: TimelineCardTheme.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),
                        ),

                      const Spacer(),

                      // Primary Button: Say Hello
                      SizedBox(
                        width: double.infinity,
                        height: 32,
                        child: ElevatedButton(
                          onPressed: () => _onSayHello(context, peer),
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
                            'Say Hello',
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
