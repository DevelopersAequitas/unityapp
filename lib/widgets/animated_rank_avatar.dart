import 'package:flutter/material.dart';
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
  final bool isOnline;
  // City, Company and designation of the user
  final String? city;
  final String? company;
  final String? designation;
  final Color? backgroundColor;
  final Color? initialsTextColor;

  const AnimatedRankAvatar({
    super.key,
    required this.avatarUrl,
    this.userName,
    this.completionPercentage = 0,
    this.medalRank,
    this.size = 100,
    this.showRank = true,
    this.isOnline = false,
    this.city,
    this.company,
    this.designation,
    this.backgroundColor,
    this.initialsTextColor,
  });

  String _getResolvedUrl() {
    return MediaUrlUtils.resolveMediaUrl(avatarUrl);
  }

  bool _isDefaultAvatar() {
    final raw = avatarUrl.trim().toLowerCase();
    final keywords = [
      'project',
      'design',
      'flame',
      'nature',
      'book',
      'default',
    ];
    if (keywords.contains(raw)) return true;

    final t = _getResolvedUrl();
    return t.isEmpty ||
        t == 'assets/peersuser.png' ||
        t.contains('peersuser.png') ||
        (!t.startsWith('http') && !t.startsWith('assets/'));
  }

  ImageProvider? _resolveImage() {
    final t = _getResolvedUrl();
    if (t.isEmpty || t == 'assets/peersuser.png') return null;
    if (t.startsWith('http')) return NetworkImage(t);
    if (t.startsWith('assets/')) return AssetImage(t);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    // final hasRank =
    //     medalRank != null &&
    //     medalRank.toString().isNotEmpty &&
    //     RankUtils.getRankAsset(medalRank) != null;

    // final badgeSize = size * 0.68; // Increased from 0.60 for better visibility
    final avatarRadius = (size / 2) - 0.2;
    final isDefault = _isDefaultAvatar();
    String initials = '?';
    if (userName != null && userName!.trim().isNotEmpty) {
      final parts = userName!.trim().split(RegExp(r'\s+'));
      if (parts.length > 1) {
        initials = (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
      } else {
        initials = parts[0][0].toUpperCase();
      }
    }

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
              color: backgroundColor ?? AppColor.primary,
            ),
            child: ClipOval(
              child: !isDefault
                  ? (() {
                      final resolvedUrl = _getResolvedUrl();
                      final bool isNetwork = resolvedUrl.startsWith('http');
                      final bool isAsset = resolvedUrl.startsWith('assets/');
                      if (isNetwork) {
                        return Image.network(
                          resolvedUrl,
                          width: avatarRadius * 2,
                          height: avatarRadius * 2,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Center(
                            child: Text(
                              initials,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: initialsTextColor ?? Colors.white,
                                fontSize:
                                    avatarRadius * (initials.length > 1 ? 0.6 : 0.8),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        );
                      } else if (isAsset) {
                        return Image.asset(
                          resolvedUrl,
                          width: avatarRadius * 2,
                          height: avatarRadius * 2,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Center(
                            child: Text(
                              initials,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: initialsTextColor ?? Colors.white,
                                fontSize:
                                    avatarRadius * (initials.length > 1 ? 0.6 : 0.8),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        );
                      } else {
                        return Center(
                          child: Text(
                            initials,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: initialsTextColor ?? Colors.white,
                              fontSize:
                                  avatarRadius * (initials.length > 1 ? 0.6 : 0.8),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        );
                      }
                    })()
                  : Center(
                      child: Text(
                        initials,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: initialsTextColor ?? Colors.white,
                          fontSize:
                              avatarRadius * (initials.length > 1 ? 0.6 : 0.8),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
            ),
          ),

          // Online Status Indicator (Larger & More Prominent)
          if (isOnline)
            Positioned(
              bottom: size * 0.02,
              right: size * 0.02,
              child: Container(
                width: size * 0.32,
                height: size * 0.32,
                decoration: BoxDecoration(
                  color: const Color(0xFF22C55E), // Vibrant green
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 5,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
