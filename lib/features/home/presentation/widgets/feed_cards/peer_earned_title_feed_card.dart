import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/utils/media_url_utils.dart';
import 'package:unity_app/core/widgets/app_snack_bar.dart';
import 'package:unity_app/features/peers/domain/entities/peer_entity.dart';
import 'theme/timeline_card_theme.dart';

/// 04 A Peer Earned a Title (Wave 1 | Layout: L8 Celebration)
///
/// Social proof and positive reinforcement when a Circle peer reaches
/// a major title like Diamond Peer or Platinum Peer.
class PeerEarnedTitleFeedCard extends StatefulWidget {
  final PeerEntity? peer;
  final String? peerId;
  final String? peerName;
  final String? companyName;
  final String? circleName;
  final String? earnedTitle;
  final String? avatarUrl;
  final int initialCongratulateCount;
  final VoidCallback? onDismiss;

  const PeerEarnedTitleFeedCard({
    super.key,
    this.peer,
    this.peerId,
    this.peerName,
    this.companyName,
    this.circleName,
    this.earnedTitle = 'Diamond Peer',
    this.avatarUrl,
    this.initialCongratulateCount = 14,
    this.onDismiss,
  });

  @override
  State<PeerEarnedTitleFeedCard> createState() => _PeerEarnedTitleFeedCardState();
}

class _PeerEarnedTitleFeedCardState extends State<PeerEarnedTitleFeedCard> {
  late int _congratulateCount;
  bool _hasCongratulated = false;

  @override
  void initState() {
    super.initState();
    _congratulateCount = widget.initialCongratulateCount;
  }

  String get _resolvedId => widget.peerId ?? widget.peer?.id ?? '';
  String get _resolvedName =>
      widget.peerName ??
      widget.peer?.displayName ??
      widget.peer?.firstName ??
      'Fellow Peer';
  String get _resolvedCompany =>
      widget.companyName ?? widget.peer?.companyName ?? 'Enterprise';
  String get _resolvedCircle =>
      widget.circleName ??
      (widget.peer?.city != null ? '${widget.peer!.city} Circle' : 'Unity Circle');
  String get _resolvedTitle => widget.earnedTitle ?? 'Diamond Peer';

  String? get _resolvedAvatarUrl {
    final photo = widget.avatarUrl ?? widget.peer?.profilePhotoUrl;
    if (photo != null && photo.isNotEmpty) {
      return MediaUrlUtils.resolve(photo);
    }
    return null;
  }

  void _onCongratulate() {
    if (_hasCongratulated) return;
    setState(() {
      _hasCongratulated = true;
      _congratulateCount += 1;
    });
    AppSnackBar.showSuccess(
      context,
      '🎉 You congratulated $_resolvedName on achieving $_resolvedTitle!',
    );
  }

  void _onShare() {
    SharePlus.instance.share(
      ShareParams(
        text:
            '🎉 Congratulations to $_resolvedName ($_resolvedCompany) for achieving $_resolvedTitle on PeersGlobal Unity!',
      ),
    );
  }

  void _onViewProfile() {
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
      padding: const EdgeInsets.all(18),
      decoration: TimelineCardTheme.celebrationNavyDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // ── 1. Top Bar: Milestone Badge & Dismiss ───────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: TimelineCardTheme.gold.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: TimelineCardTheme.gold.withValues(alpha: 0.5),
                    width: 0.8,
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.military_tech_rounded,
                      size: 13,
                      color: TimelineCardTheme.gold,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'MILESTONE',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: TimelineCardTheme.gold,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.onDismiss != null)
                GestureDetector(
                  onTap: widget.onDismiss,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: Colors.white60,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 14),

          // ── 2. Gold Ring Avatar with Medal Badge ────────────────────────────
          Stack(
            alignment: Alignment.center,
            children: [
              // Outer gold glow aura
              Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: TimelineCardTheme.gold.withValues(alpha: 0.25),
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),

              // Gold ring border
              GestureDetector(
                onTap: _onViewProfile,
                child: Container(
                  padding: const EdgeInsets.all(3.5),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Color(0xFFFFDF88), TimelineCardTheme.gold, Color(0xFFC48821)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: CircleAvatar(
                    radius: 34,
                    backgroundColor: const Color(0xFF1B2E5A),
                    backgroundImage: _resolvedAvatarUrl != null
                        ? CachedNetworkImageProvider(_resolvedAvatarUrl!)
                        : null,
                    child: _resolvedAvatarUrl == null
                        ? Text(
                            _resolvedName.isNotEmpty ? _resolvedName[0].toUpperCase() : 'P',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: TimelineCardTheme.gold,
                            ),
                          )
                        : null,
                  ),
                ),
              ),

              // Bottom Medal Badge
              Positioned(
                bottom: -2,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: TimelineCardTheme.gold,
                    shape: BoxShape.circle,
                    border: Border.all(color: TimelineCardTheme.navy, width: 2),
                  ),
                  child: const Icon(
                    Icons.workspace_premium_rounded,
                    size: 14,
                    color: TimelineCardTheme.navy,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // ── 3. Peer Name & Company ──────────────────────────────────────────
          GestureDetector(
            onTap: _onViewProfile,
            child: Text(
              _resolvedName,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.3,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$_resolvedCompany · $_resolvedCircle',
            style: TextStyle(
              fontSize: 12,
              color: Colors.white.withValues(alpha: 0.72),
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 10),

          // ── 4. "has achieved" + Gold Serif Title ─────────────────────────────
          Text(
            'has achieved',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: TimelineCardTheme.gold.withValues(alpha: 0.9),
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 3),
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [Color(0xFFFFF6DD), Color(0xFFFFDF88), TimelineCardTheme.gold],
            ).createShader(bounds),
            child: Text(
              _resolvedTitle,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: -0.5,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Celebrate their milestone.',
            style: TextStyle(
              fontSize: 12,
              color: Colors.white.withValues(alpha: 0.65),
            ),
          ),

          const SizedBox(height: 16),

          // ── 5. Actions: Congratulate & Share ─────────────────────────────────
          Row(
            children: [
              Expanded(
                flex: 3,
                child: ElevatedButton.icon(
                  onPressed: _onCongratulate,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _hasCongratulated
                        ? const Color(0xFF1E3A8A)
                        : TimelineCardTheme.primaryBlue,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  icon: Icon(
                    _hasCongratulated
                        ? Icons.check_circle_rounded
                        : Icons.celebration_rounded,
                    size: 17,
                  ),
                  label: Text(
                    _hasCongratulated ? 'Congratulated' : 'Congratulate',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: OutlinedButton.icon(
                  onPressed: _onShare,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.25),
                      width: 1.0,
                    ),
                    minimumSize: const Size(double.infinity, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.share_outlined, size: 16),
                  label: const Text(
                    'Share',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // ── 6. Live Congratulated Subtext ───────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.favorite_rounded,
                size: 13,
                color: TimelineCardTheme.red,
              ),
              const SizedBox(width: 5),
              Text(
                '$_congratulateCount peers congratulated',
                style: TextStyle(
                  fontSize: 11.5,
                  color: Colors.white.withValues(alpha: 0.65),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
