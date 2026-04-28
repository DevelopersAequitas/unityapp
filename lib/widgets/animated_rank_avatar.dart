import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:unity/utils/rank_utils.dart';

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

  bool _isDefaultAvatar() {
    final t = avatarUrl.trim();
    return t.isEmpty || t == 'assets/peersuser.png' || (!t.startsWith('http') && !t.startsWith('assets/'));
  }

  ImageProvider? _resolveImage() {
    final t = avatarUrl.trim();
    if (t.isEmpty || t == 'assets/peersuser.png') return null;
    if (t.startsWith('http')) return NetworkImage(t);
    if (t.startsWith('assets/')) return AssetImage(t);
    return null;
  }

  Color _getBackgroundColor(String name) {
    final colors = [
      Color(0xFF1ABC9C), Color(0xFF2ECC71), Color(0xFF3498DB),
      Color(0xFF9B59B6), Color(0xFF34495E), Color(0xFF16A085),
      Color(0xFF27AE60), Color(0xFF2980B9), Color(0xFF8E44AD),
      Color(0xFF2C3E50), Color(0xFFF1C40F), Color(0xFFE67E22),
      Color(0xFFE74C3C), Color(0xFF95A5A6), Color(0xFFD35400),
      Color(0xFFC0392B), Color(0xFFBDC3C7), Color(0xFF7F8C8D),
    ];
    return colors[name.hashCode % colors.length];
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
