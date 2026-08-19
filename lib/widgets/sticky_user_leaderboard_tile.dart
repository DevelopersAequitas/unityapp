import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/user_status_avatar.dart';

class StickyUserLeaderboardTile extends StatelessWidget {
  final dynamic member;
  final String rankText;
  final Widget action;
  final VoidCallback onTap;

  const StickyUserLeaderboardTile({
    super.key,
    required this.member,
    required this.rankText,
    required this.action,
    required this.onTap,
  });

  static const Color themeColor = Color(0xFF4A56A7);

  @override
  Widget build(BuildContext context) {
    final displayName = _getProp(member, 'displayName') ?? 'You';
    final avatarUrl = _getProp(member, 'profilePhotoUrl') ?? '';
    final companyName = _getProp(member, 'companyName')?.toString().trim();
    final category = _getProp(member, 'category')?.toString().trim();
    final city = _getProp(member, 'city')?.toString().trim();
    final userId = _getProp(member, 'id') ?? _getProp(member, 'userId') ?? '';

    final subtitleParts = <String>[];
    if (companyName != null && companyName.isNotEmpty) {
      subtitleParts.add(companyName);
    }
    if (category != null && category.isNotEmpty) {
      subtitleParts.add(category);
    }
    if (city != null && city.isNotEmpty) {
      subtitleParts.add(city);
    }
    final subtitleText = subtitleParts.join(' • ');

    final formattedRank = rankText.startsWith('#') || rankText.contains('+')
        ? rankText
        : '#$rankText';

    return Container(
      color: Colors.transparent,
      padding: EdgeInsets.only(
        left: 14,
        right: 14,
        top: 6,
        bottom: MediaQuery.of(context).padding.bottom + 8,
      ),
      child: Material(
        color: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: themeColor.withValues(alpha: 0.25),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: themeColor.withValues(alpha: 0.15),
                blurRadius: 16,
                spreadRadius: 1,
                offset: const Offset(0, 6),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  // Avatar with Screen-Matching Rank Badge Overlay
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: themeColor.withValues(alpha: 0.4),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: themeColor.withValues(alpha: 0.12),
                              blurRadius: 6,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: UserStatusAvatar(
                          avatarUrl: avatarUrl,
                          size: 46,
                          userId: userId.toString(),
                          userName: displayName,
                          backgroundColor: themeColor,
                        ),
                      ),
                      Positioned(
                        right: -5,
                        top: -5,
                        child: _buildRankBadge(rankText, formattedRank),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  // User Details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                displayName.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColor.textPrimary,
                                  letterSpacing: 0.2,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            // YOU Badge matching Screen Theme Color
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: themeColor,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'YOU',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (subtitleText.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitleText,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColor.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Action Chip
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F5FF),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: themeColor.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: action,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRankBadge(String rawRank, String displayRank) {
    Color badgeBgColor;
    if (rawRank == '1') {
      badgeBgColor = const Color(0xFFF59E0B);
    } else if (rawRank == '2') {
      badgeBgColor = const Color(0xFF94A3B8);
    } else if (rawRank == '3') {
      badgeBgColor = const Color(0xFFD97706);
    } else {
      badgeBgColor = themeColor;
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: badgeBgColor,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      constraints: const BoxConstraints(
        minWidth: 22,
        minHeight: 22,
      ),
      child: Center(
        child: Text(
          displayRank,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 9.5,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  dynamic _getProp(dynamic obj, String propName) {
    try {
      if (obj == null) return null;
      if (obj is Map) {
        final mapObj = obj;
        final user = (mapObj['user'] is Map)
            ? mapObj['user'] as Map<dynamic, dynamic>
            : null;

        if (propName == 'displayName') {
          return user?['name'] ??
              user?['display_name'] ??
              user?['full_name'] ??
              user?['fullName'] ??
              mapObj['name'] ??
              mapObj['display_name'] ??
              mapObj['full_name'] ??
              mapObj['fullName'];
        }
        if (propName == 'profilePhotoUrl') {
          final photoMap = (user?['profile_photo'] is Map)
              ? user!['profile_photo'] as Map
              : ((mapObj['profile_photo'] is Map)
                    ? mapObj['profile_photo'] as Map
                    : null);
          return photoMap?['url'] ??
              user?['profile_photo_url'] ??
              (user?['profile_photo'] is String
                  ? user!['profile_photo']
                  : null) ??
              user?['avatar'] ??
              mapObj['profile_photo_url'] ??
              (mapObj['profile_photo'] is String
                  ? mapObj['profile_photo']
                  : null) ??
              mapObj['avatar'];
        }
        if (propName == 'companyName') {
          return user?['business_name'] ??
              user?['company_name'] ??
              user?['company'] ??
              mapObj['business_name'] ??
              mapObj['company_name'] ??
              mapObj['company'];
        }
        if (propName == 'id' || propName == 'userId') {
          return mapObj['id'] ??
              mapObj['userId'] ??
              user?['id'] ??
              user?['userId'];
        }
        if (propName == 'city') {
          final rawCity =
              mapObj['city'] ??
              mapObj['cityName'] ??
              user?['city'] ??
              user?['cityName'];
          if (rawCity is Map) {
            return rawCity['name']?.toString();
          }
          return rawCity?.toString();
        }
        if (propName == 'category') {
          final rawCat =
              user?['level4_category'] ??
              user?['category'] ??
              mapObj['level4_category'] ??
              mapObj['category'];
          if (rawCat is Map) {
            return rawCat['name']?.toString();
          }
          return rawCat?.toString();
        }
        return mapObj[propName] ?? user?[propName];
      }

      if (propName == 'displayName') {
        try {
          return obj.displayName;
        } catch (_) {
          try {
            return obj.name;
          } catch (_) {
            return null;
          }
        }
      }
      if (propName == 'profilePhotoUrl') {
        try {
          return obj.profilePhotoUrl;
        } catch (_) {
          return null;
        }
      }
      if (propName == 'companyName') {
        try {
          return obj.companyName;
        } catch (_) {
          return null;
        }
      }
      if (propName == 'city') {
        try {
          final c = obj.cityName;
          if (c != null) return c.toString();
        } catch (_) {}
        try {
          final c = obj.city;
          if (c is Map) return c['name']?.toString();
          return c?.toString();
        } catch (_) {}
        return null;
      }
      if (propName == 'category') {
        try {
          final cat = obj.category;
          if (cat is Map) return cat['name']?.toString();
          return cat?.toString();
        } catch (_) {}
        return null;
      }
      if (propName == 'id' || propName == 'userId') {
        try {
          return obj.id;
        } catch (_) {
          try {
            return obj.userId;
          } catch (_) {
            return null;
          }
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
