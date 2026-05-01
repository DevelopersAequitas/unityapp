import 'package:flutter/material.dart';
import 'package:unity/utils/rank_utils.dart';
import 'package:unity/utils/media_url_utils.dart';
import 'package:unity/theme/color/app_color.dart';

/// Instagram-style animated profile avatar.
///
/// Sequence:
/// 1. Initially shows the Rank Medal full-size.
/// 2. Animates (shrinks and moves) the medal to the corner.
/// 3. Reveals the Profile Image in the center.
class AnimatedRankAvatar extends StatelessWidget {
  final String avatarUrl;
  final String? userName;
  final int completionPercentage;
  final dynamic medalRank;
  final double size;
  final bool showRank;

  const AnimatedRankAvatar({
    super.key,
    required this.avatarUrl,
    this.userName,
    this.completionPercentage = 0,
    this.medalRank,
    this.size = 80,
    this.showRank = true,
  });

  String _getResolvedUrl() {
    return MediaUrlUtils.resolveMediaUrl(avatarUrl);
  }

  bool _isDefaultAvatar() {
    final raw = avatarUrl.trim().toLowerCase();
    final keywords = ['project', 'design', 'flame', 'nature', 'book', 'default'];
    if (keywords.contains(raw)) return true;

    final t = _getResolvedUrl();
    return t.isEmpty || t == 'assets/peersuser.png' || (!t.startsWith('http') && !t.startsWith('assets/'));
  }

  ImageProvider? _resolveImage() {
    final t = _getResolvedUrl();
    if (t.isEmpty || t == 'assets/peersuser.png') return null;
    if (t.startsWith('http')) return NetworkImage(t);
    if (t.startsWith('assets/')) return AssetImage(t);
    return null;
  }

  Color _getBackgroundColor(String name) {
    return AppColor.buttonbackgroundcolor;
  }

  @override
  Widget build(BuildContext context) {
    final hasRank =
        medalRank != null &&
        medalRank.toString().isNotEmpty &&
        RankUtils.getRankAsset(medalRank) != null;

    final badgeSize = size * 0.68; // Increased from 0.60 for better visibility
    final avatarRadius = (size / 2) - 2;
    final isDefault = _isDefaultAvatar();
    final initial = (userName != null && userName!.isNotEmpty) 
        ? userName![0].toUpperCase() 
        : '?';

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // Profile Photo / Initial
          Container(
            width: avatarRadius * 2,
            height: avatarRadius * 2,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isDefault ? _getBackgroundColor(userName ?? 'User') : Colors.grey.shade100,
              image: !isDefault ? DecorationImage(
                image: _resolveImage()!,
                fit: BoxFit.cover,
              ) : null,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: isDefault ? Center(
              child: Text(
                initial,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: avatarRadius * 0.8,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ) : null,
          ),

          /*
          // Medal Badge
          if (hasRank && showRank)
            Positioned(
              bottom: -size * 0.15,
              right: -size * 0.1,
              child:
                  Image.asset(
                        RankUtils.getRankAsset(medalRank)!,
                        width: badgeSize,
                        height: badgeSize,
                        fit: BoxFit.contain,
                      )
                      .animate()
                      .scale(
                        begin: const Offset(0, 0),
                        end: const Offset(1, 1),
                        duration: 500.ms,
                        curve: Curves.elasticOut,
                      )
                      .fadeIn(duration: 300.ms),
            ),
          */
        ],
      ),
    );
  }
}
