import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/user_status_avatar.dart';

class PeerDetailsTile extends StatelessWidget {
  final dynamic member;
  final Widget? action;
  final VoidCallback? onTap;
  final bool showRank;

  const PeerDetailsTile({
    super.key,
    required this.member,
    this.action,
    this.onTap,
    this.showRank = true,
  });

  @override
  Widget build(BuildContext context) {
    final displayName =
        _getProp(member, 'displayName') ??
        _getProp(member, 'name') ??
        'Unity Member';
    final avatarUrl =
        _getProp(member, 'profilePhotoUrl') ?? _getProp(member, 'avatar') ?? '';
    final id = _getProp(member, 'id') ?? '';
    final medalRank = _getProp(member, 'medalRank') ?? '';

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 16.0),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                UserStatusAvatar(
                  userId: id.toString(),
                  avatarUrl: avatarUrl.toString(),
                  userName: displayName.toString(),
                  medalRank: medalRank?.toString(),
                  size: 48,
                ),
                if (showRank && _getProp(member, 'rank') != null)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      decoration: BoxDecoration(
                        color: AppColor.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        "${_getProp(member, 'rank')}",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName.toString().toUpperCase(),
                    style: const TextStyle(
                      // fontWeight: FontWeight.w800,
                      fontSize: 14,
                      letterSpacing: 0.5,
                      color: AppColor.textPrimary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  _buildSubInfo(),
                ],
              ),
            ),
            if (action != null) ...[const SizedBox(width: 8), action!],
          ],
        ),
      ),
    );
  }

  dynamic _getProp(dynamic obj, String propName) {
    try {
      if (obj == null) return null;

      // Handle Map objects (for direct JSON data)
      if (obj is Map<String, dynamic>) {
        final user = (obj['user'] is Map) ? obj['user'] as Map<String, dynamic> : null;
        if (propName == 'displayName') {
          return user?['name'] ?? user?['display_name'] ?? obj['name'] ?? obj['display_name'];
        }
        if (propName == 'profilePhotoUrl') {
          return user?['profile_photo_url'] ?? user?['avatar'] ?? obj['profile_photo_url'] ?? obj['avatar'];
        }
        if (propName == 'companyName') {
          return user?['company_name'] ?? user?['company'] ?? obj['company_name'] ?? obj['company'];
        }
        if (propName == 'designation') {
          return user?['designation'] ?? obj['designation'];
        }
        if (propName == 'cityName') {
          return user?['city_name'] ?? user?['city'] ?? obj['city_name'] ?? obj['city'];
        }
        if (propName == 'category') {
          final cats = user?['categories'] ?? obj['categories'];
          if (cats is List && cats.isNotEmpty) {
            final List<String> paths = [];
            for (var cat in cats) {
              if (cat is Map) {
                final List<String> segments = [];
                final l1 = cat['level1_category'];
                if (l1 is Map && l1['name'] != null) segments.add(l1['name'].toString());
                final l2 = cat['level2_category'];
                if (l2 is Map && l2['name'] != null) segments.add(l2['name'].toString());
                final l3 = cat['level3_category'];
                if (l3 is Map && l3['name'] != null) segments.add(l3['name'].toString());
                final l4 = cat['level4_category'];
                if (l4 is Map && l4['name'] != null) segments.add(l4['name'].toString());
                if (segments.isNotEmpty) paths.add(segments.join(' > '));
              }
            }
            if (paths.isNotEmpty) return paths.join('\n');
          }
          return user?['category'] ?? obj['category'];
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
              return obj.location;
            } catch (_) {
              try {
                return obj.description;
              } catch (_) {
                return null;
              }
            }
          }
        }
      }

      if (propName == 'rank') {
        try {
          return obj.rank;
        } catch (_) {
          return null;
        }
      }
      if (propName == 'id') {
        try {
          return obj.id;
        } catch (_) {
          return null;
        }
      }
      if (propName == 'medalRank') {
        try {
          return obj.medalRank;
        } catch (_) {
          return null;
        }
      }
      if (propName == 'designation') {
        try {
          return obj.designation;
        } catch (_) {
          return null;
        }
      }
      if (propName == 'category') {
        try {
          return obj.category;
        } catch (_) {
          return null;
        }
      }

      return null;
    } catch (e) {
      return null;
    }
  }

  Widget _buildSubInfo() {
    final List<String> parts = [];

    final company = _getProp(member, 'companyName');
    if (company != null && company.toString().isNotEmpty) {
      parts.add(company.toString());
    }

    final designation = _getProp(member, 'designation');
    if (designation != null && designation.toString().isNotEmpty) {
      parts.add(designation.toString());
    }

    final category = _getProp(member, 'category');
    if (category != null && category.toString().isNotEmpty) {
      parts.add(category.toString());
    }

    final city = _getProp(member, 'cityName');
    if (city != null && city.toString().isNotEmpty) {
      parts.add(city.toString());
    }

    if (parts.isEmpty) {
      // Check for 'reason' (RecommendationModel) or 'status' (SentRequestModel)
      final reason = _getProp(member, 'reason');
      if (reason != null)
        return Text(
          reason.toString(),
          style: const TextStyle(color: AppColor.textSecondary, fontSize: 11),
        );

      final status = _getProp(member, 'status');
      if (status != null)
        return Text(
          "Status: $status",
          style: const TextStyle(color: AppColor.textSecondary, fontSize: 11),
        );

      return const Text(
        "Unity Member",
        style: TextStyle(color: AppColor.textSecondary, fontSize: 11),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: parts
          .map(
            (text) => Padding(
              padding: const EdgeInsets.only(top: 1.0),
              child: Text(
                text,
                style: const TextStyle(
                  color: AppColor.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(),
    );
  }
}
