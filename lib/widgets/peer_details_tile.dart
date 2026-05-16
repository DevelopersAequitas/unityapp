import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/models/profile_match_model.dart';
import 'package:unity/utils/media_url_utils.dart';

class PeerDetailsTile extends StatelessWidget {
  final dynamic member;
  final Widget? action;
  final VoidCallback? onTap;
  final VoidCallback? onConnectTap;
  final VoidCallback? onViewProfileTap;
  final VoidCallback? onFollowTap;
  final VoidCallback? onMessageTap;
  final String? connectButtonText;
  final String? followButtonText;
  final bool isFollowing;
  final bool isConnected;

  const PeerDetailsTile({
    super.key,
    required this.member,
    this.action,
    this.onTap,
    this.onConnectTap,
    this.onViewProfileTap,
    this.onFollowTap,
    this.onMessageTap,
    this.connectButtonText,
    this.followButtonText,
    this.isFollowing = false,
    this.isConnected = false,
  });

  @override
  Widget build(BuildContext context) {
    final displayName = _getProp(member, 'displayName') ?? 'Unity Member';
    final avatarUrl = _getProp(member, 'profilePhotoUrl') ?? '';
    final companyName = _getProp(member, 'companyName');
    final designation = _getProp(member, 'designation');
    final category = _getProp(member, 'category');
    final city = _getProp(member, 'cityName');
    final profileMatch = _getProp(member, 'profileMatch') as ProfileMatchModel?;

    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(
            color: AppColor.borderLight.withValues(alpha: 0.5),
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Avatar Section
                  _buildAvatar(avatarUrl, displayName),
                  const SizedBox(width: 8),

                  // Info Section
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 16,
                            color: AppColor.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (companyName != null &&
                            companyName.toString().isNotEmpty)
                          Text(
                            companyName.toString(),
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColor.textSecondary.withValues(
                                alpha: 0.8,
                              ),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        if (designation != null &&
                            designation.toString().isNotEmpty)
                          Text(
                            designation.toString(),
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColor.textTertiary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        if (category != null && category.toString().isNotEmpty)
                          Text(
                            category.toString(),
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColor.textTertiary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        // const SizedBox(height: 4),
                        if (city != null && city.toString().isNotEmpty)
                          Row(
                            children: [
                              // Icon(
                              //   Icons.location_on_outlined,
                              //   size: 14,
                              //   color: AppColor.textTertiary,
                              // ),
                              // const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  city.toString(),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColor.textTertiary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),

                  // Match Percentage Section
                  if (profileMatch != null)
                    _buildMatchIndicator(profileMatch.percentage),
                ],
              ),
            ),

            // Action Buttons
            Padding(
              padding: const EdgeInsets.only(left: 8, right: 8, bottom: 8),
              child: Row(
                children: [
                  if (action != null)
                    Expanded(child: action!)
                  else ...[
                    // Primary Action (Connect or Message)
                    Expanded(
                      child: _buildPrimaryButton(
                        onPressed: onMessageTap ?? onConnectTap,
                        icon: (onMessageTap != null || isConnected)
                            ? Icons.message_outlined
                            : Icons.person_add,
                        label:
                            connectButtonText ??
                            ((onMessageTap != null || isConnected)
                                ? 'Message'
                                : 'Connect'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Secondary Action (Follow or View Profile)
                    Expanded(
                      child: _buildSecondaryButton(
                        onPressed: onFollowTap ?? onViewProfileTap ?? onTap,
                        icon: (onFollowTap != null || isFollowing)
                            ? Icons.add_circle_outline
                            : Icons.visibility_outlined,
                        label:
                            followButtonText ??
                            ((onFollowTap != null || isFollowing)
                                ? (isFollowing ? 'Following' : 'Follow')
                                : 'View Profile'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar(String url, String name) {
    final resolvedUrl = MediaUrlUtils.resolveMediaUrl(url);
    final hasImage =
        resolvedUrl.isNotEmpty &&
        !resolvedUrl.contains('peersuser.png') &&
        (resolvedUrl.startsWith('http') || resolvedUrl.startsWith('assets/'));

    String initials = '?';
    if (name.isNotEmpty) {
      final parts = name.trim().split(RegExp(r'\s+'));
      if (parts.length > 1) {
        initials = (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
      } else {
        initials = parts[0][0].toUpperCase();
      }
    }

    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        color: AppColor.primaryUltraLight,
        borderRadius: BorderRadius.circular(40),
        image: hasImage
            ? DecorationImage(
                image: resolvedUrl.startsWith('http')
                    ? NetworkImage(resolvedUrl)
                    : AssetImage(resolvedUrl) as ImageProvider,
                fit: BoxFit.cover,
              )
            : null,
      ),
      child: !hasImage
          ? Center(
              child: Text(
                initials,
                style: const TextStyle(
                  color: AppColor.primary,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildMatchIndicator(int percentage) {
    return CustomPaint(
      painter: _MatchBorderPainter(
        percentage: percentage.toDouble(),
        color: AppColor.success,
        strokeWidth: 2,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$percentage%',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColor.textPrimary,
              ),
            ),
            const Text(
              'match',
              style: TextStyle(
                fontSize: 9,
                color: AppColor.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrimaryButton({
    required VoidCallback? onPressed,
    required IconData icon,
    required String label,
  }) {
    final isPending = label.toLowerCase() == 'pending';
    return Container(
      height: 32,
      decoration: BoxDecoration(
        gradient: isPending
            ? null
            : LinearGradient(colors: [AppColor.primary, AppColor.primaryLight]),
        color: isPending ? AppColor.borderLight : null,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(
          icon,
          size: 16,
          color: isPending ? Colors.black : Colors.white,
        ),
        label: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 12,
            color: isPending ? Colors.black : Colors.white,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: isPending ? Colors.black : Colors.white,
          shadowColor: Colors.transparent,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: const StadiumBorder(),
        ),
      ),
    );
  }

  Widget _buildSecondaryButton({
    required VoidCallback? onPressed,
    required IconData icon,
    required String label,
  }) {
    final isFollowingState =
        label.toLowerCase().contains('following') || isFollowing;
    final activeColor = isFollowingState ? Colors.green : AppColor.textPrimary;

    return SizedBox(
      height: 36,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 16, color: activeColor),
        label: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 12,
            color: activeColor,
          ),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: activeColor,
          side: BorderSide(
            color: isFollowingState ? Colors.green : AppColor.borderLight,
            width: 1.5,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}

class _MatchBorderPainter extends CustomPainter {
  final double percentage;
  final Color color;
  final double strokeWidth;

  _MatchBorderPainter({
    required this.percentage,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final r = 12.0; // Radius

    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(r));

    // Background light border
    final bgPaint = Paint()
      ..color = color.withValues(alpha: 0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawRRect(rrect, bgPaint);

    // Active percentage border
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    // Define path starting from top center
    final path = Path();
    path.moveTo(w / 2, 0);
    path.lineTo(w - r, 0);
    path.arcToPoint(Offset(w, r), radius: Radius.circular(r));
    path.lineTo(w, h - r);
    path.arcToPoint(Offset(w - r, h), radius: Radius.circular(r));
    path.lineTo(r, h);
    path.arcToPoint(Offset(0, h - r), radius: Radius.circular(r));
    path.lineTo(0, r);
    path.arcToPoint(Offset(r, 0), radius: Radius.circular(r));
    path.lineTo(w / 2, 0);

    final metrics = path.computeMetrics().first;
    final extractPath = metrics.extractPath(
      0,
      metrics.length * (percentage / 100),
    );

    canvas.drawPath(extractPath, paint);
  }

  @override
  bool shouldRepaint(covariant _MatchBorderPainter oldDelegate) {
    return oldDelegate.percentage != percentage || oldDelegate.color != color;
  }
}

dynamic _getProp(dynamic obj, String propName) {
  try {
    if (obj == null) return null;

    if (obj is Map<String, dynamic>) {
      final user = (obj['user'] is Map)
          ? obj['user'] as Map<String, dynamic>
          : null;
      if (propName == 'displayName') {
        return user?['name'] ??
            user?['display_name'] ??
            user?['full_name'] ??
            user?['fullName'] ??
            obj['name'] ??
            obj['display_name'] ??
            obj['full_name'] ??
            obj['fullName'];
      }
      if (propName == 'profilePhotoUrl') {
        return user?['profile_photo_url'] ??
            user?['avatar'] ??
            obj['profile_photo_url'] ??
            obj['avatar'];
      }
      if (propName == 'companyName') {
        return user?['company_name'] ??
            user?['company'] ??
            obj['company_name'] ??
            obj['company'];
      }
      if (propName == 'designation') {
        return user?['designation'] ??
            user?['position'] ??
            obj['designation'] ??
            obj['position'];
      }
      if (propName == 'cityName') {
        return user?['city_name'] ??
            user?['city'] ??
            user?['description'] ??
            obj['city_name'] ??
            obj['city'] ??
            obj['description'];
      }
      if (propName == 'category') {
        final cats = user?['categories'] ?? obj['categories'];
        if (cats is List && cats.isNotEmpty) {
          final List<String> segments = [];
          final cat = cats.first;
          if (cat is Map) {
            if (cat['level1_category']?['name'] != null) {
              segments.add(cat['level1_category']['name'].toString());
            }
            if (cat['level2_category']?['name'] != null) {
              segments.add(cat['level2_category']['name'].toString());
            }
          }
          if (segments.isNotEmpty) return segments.join(' > ');
        }
        return user?['category'] ?? obj['category'];
      }
      if (propName == 'profileMatch') {
        return user?['profileMatch'] ?? obj['profileMatch'];
      }
      return user?[propName] ?? obj[propName];
    }

    if (propName == 'displayName') {
      try {
        return obj.displayName;
      } catch (_) {
        try {
          return obj.name;
        } catch (_) {
          try {
            return obj.fullName;
          } catch (_) {
            return null;
          }
        }
      }
    }
    if (propName == 'profilePhotoUrl') {
      try {
        return obj.profilePhotoUrl;
      } catch (_) {
        try {
          return obj.avatar;
        } catch (_) {
          return null;
        }
      }
    }
    if (propName == 'companyName') {
      try {
        return obj.companyName;
      } catch (_) {
        try {
          return obj.company;
        } catch (_) {
          return null;
        }
      }
    }
    if (propName == 'cityName') {
      try {
        return obj.cityName;
      } catch (_) {
        try {
          return obj.city;
        } catch (_) {
          try {
            return obj.description;
          } catch (_) {
            return null;
          }
        }
      }
    }
    if (propName == 'designation') {
      try {
        return obj.designation;
      } catch (_) {
        try {
          return obj.position;
        } catch (_) {
          return null;
        }
      }
    }
    if (propName == 'category') {
      try {
        return obj.category;
      } catch (_) {
        return null;
      }
    }
    if (propName == 'profileMatch') {
      try {
        return obj.profileMatch;
      } catch (_) {
        return null;
      }
    }

    return null;
  } catch (e) {
    return null;
  }
}
