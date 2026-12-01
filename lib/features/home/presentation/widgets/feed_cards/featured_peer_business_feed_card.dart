import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/utils/media_url_utils.dart';
import 'package:unity_app/features/peers/domain/entities/peer_entity.dart';
import 'theme/timeline_card_theme.dart';

/// 01 Today's Featured Peer Business (Wave 1 | Layout: L2 Spotlight)
///
/// An organic, unpaid daily spotlight that gives verified businesses visibility
/// and drives inquiries inside the network.
class FeaturedPeerBusinessFeedCard extends StatelessWidget {
  final PeerEntity? peer;
  final String? peerId;
  final String? companyName;
  final String? ownerName;
  final String? ownerDesignation;
  final String? ownerAvatarUrl;
  final String? category;
  final String? city;
  final String? circleName;
  final String? coverImageUrl;
  final String? businessDescription;
  final bool isVerified;
  final VoidCallback? onDismiss;

  const FeaturedPeerBusinessFeedCard({
    super.key,
    this.peer,
    this.peerId,
    this.companyName,
    this.ownerName,
    this.ownerDesignation,
    this.ownerAvatarUrl,
    this.category,
    this.city,
    this.circleName,
    this.coverImageUrl,
    this.businessDescription,
    this.isVerified = true,
    this.onDismiss,
  });

  String get _resolvedId => peerId ?? peer?.id ?? '';
  String get _resolvedCompany =>
      companyName ??
      peer?.companyName ??
      (peer != null ? '${peer!.displayName}\'s Enterprise' : 'Peer Business');
  String get _resolvedOwnerName =>
      ownerName ?? peer?.displayName ?? 'Fellow Peer';
  String get _resolvedOwnerDesignation =>
      ownerDesignation ??
      peer?.designation ??
      (peer?.category != null ? 'Founder · ${peer!.category}' : 'Founder');
  String get _resolvedCategory =>
      category ?? peer?.category ?? peer?.designation ?? 'Business';
  String get _resolvedCity => city ?? peer?.city ?? 'India';
  String get _resolvedCircle =>
      circleName ?? (peer?.city != null ? '$_resolvedCity Community' : 'Peers Global');

  String? get _resolvedCoverPhoto {
    final photo = coverImageUrl ?? peer?.profilePhotoUrl;
    if (photo != null && photo.isNotEmpty) {
      return MediaUrlUtils.resolve(photo);
    }
    return null;
  }

  String? get _resolvedAvatarUrl {
    final photo = ownerAvatarUrl ?? peer?.profilePhotoUrl;
    if (photo != null && photo.isNotEmpty) {
      return MediaUrlUtils.resolve(photo);
    }
    return null;
  }

  String get _resolvedDescription {
    if (businessDescription != null && businessDescription!.trim().isNotEmpty) {
      return businessDescription!.trim();
    }
    return 'Specializing in quality services, consulting, and end-to-end client execution.';
  }

  void _onEnquireConnect(BuildContext context) {
    if (_resolvedId.isNotEmpty) {
      Navigator.of(context).pushNamed(
        AppRoutes.directChat,
        arguments: {
          'peer_id': _resolvedId,
          'recipient_name': _resolvedOwnerName,
          'recipient_avatar': _resolvedAvatarUrl,
        },
      );
    } else {
      Navigator.of(context).pushNamed(AppRoutes.peers);
    }
  }

  void _onViewVisitingCard(BuildContext context) {
    if (_resolvedId.isNotEmpty) {
      Navigator.of(context).pushNamed(
        AppRoutes.peerProfile,
        arguments: _resolvedId,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: TimelineCardTheme.cardDecoration(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── 1. Top Cover / Workplace Spotlight ──────────────────────────────
          Stack(
            children: [
              Container(
                height: 170,
                width: double.infinity,
                color: TimelineCardTheme.navy,
                child: _resolvedCoverPhoto != null
                    ? CachedNetworkImage(
                        imageUrl: _resolvedCoverPhoto!,
                        fit: BoxFit.cover,
                        errorWidget: (context, url, error) => _buildFallbackCover(),
                      )
                    : _buildFallbackCover(),
              ),

              // Gradient Scrim overlay
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.35),
                        Colors.black.withValues(alpha: 0.75),
                      ],
                    ),
                  ),
                ),
              ),

              // Top Organic Tag ("Featured today") & Dismiss Button
              Positioned(
                top: 12,
                left: 12,
                right: 12,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: TimelineCardTheme.gold,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'Featured today',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: TimelineCardTheme.navy,
                              letterSpacing: 0.2,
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
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.4),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Bottom Title inside the Scrim
              Positioned(
                bottom: 12,
                left: 14,
                right: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: TimelineCardTheme.primaryBlue.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _resolvedCategory.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _resolvedCompany,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.3,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '$_resolvedCity · $_resolvedCircle',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.88),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // ── 2. Owner Identity Row ───────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 19,
                  backgroundColor: TimelineCardTheme.mist,
                  backgroundImage: _resolvedAvatarUrl != null
                      ? CachedNetworkImageProvider(_resolvedAvatarUrl!)
                      : null,
                  child: _resolvedAvatarUrl == null
                      ? Text(
                          _resolvedOwnerName.isNotEmpty
                              ? _resolvedOwnerName[0].toUpperCase()
                              : 'P',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: TimelineCardTheme.navy,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              _resolvedOwnerName,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: TimelineCardTheme.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isVerified) ...[
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.verified_rounded,
                              size: 14,
                              color: TimelineCardTheme.primaryBlue,
                            ),
                          ],
                        ],
                      ),
                      Text(
                        _resolvedOwnerDesignation,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: TimelineCardTheme.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── 3. Pull-Line & Business Description ─────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: TimelineCardTheme.surfaceSubtle,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: TimelineCardTheme.cardBorder,
                  width: 0.8,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Meet $_resolvedCompany today. Who in your network needs this?',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: TimelineCardTheme.navy,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _resolvedDescription,
                    style: const TextStyle(
                      fontSize: 12,
                      color: TimelineCardTheme.textSecondary,
                      height: 1.35,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // ── 4. Action Buttons ───────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Column(
              children: [
                // Primary Filled Button: Enquire / Connect
                ElevatedButton(
                  onPressed: () => _onEnquireConnect(context),
                  style: TimelineCardTheme.primaryFilledButtonStyle(),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.chat_bubble_outline_rounded, size: 16),
                      SizedBox(width: 8),
                      Text('Enquire / Connect'),
                    ],
                  ),
                ),

                const SizedBox(height: 8),

                // Secondary Outlined Button: View Visiting Card
                OutlinedButton(
                  onPressed: () => _onViewVisitingCard(context),
                  style: TimelineCardTheme.secondaryOutlinedButtonStyle(),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.badge_outlined, size: 16),
                      SizedBox(width: 8),
                      Text('View Visiting Card'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackCover() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0F2042), Color(0xFF1E3A8A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(
          Icons.storefront_rounded,
          size: 48,
          color: Colors.white.withValues(alpha: 0.3),
        ),
      ),
    );
  }
}
