import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/user_status_avatar.dart';
import 'package:unity/services/app_config_service.dart';

class PeerDetailsLeaderboardTile extends StatelessWidget {
  final dynamic member;
  final Widget? action;
  final VoidCallback? onTap;
  final int? rank;

  const PeerDetailsLeaderboardTile({
    super.key,
    required this.member,
    this.action,
    this.onTap,
    this.rank,
  });

  @override
  Widget build(BuildContext context) {
    final displayName = _getProp(member, 'displayName') ?? 'Unity Member';
    final avatarUrl = _getProp(member, 'profilePhotoUrl') ?? '';
    final companyName = _getProp(member, 'companyName');
    final designation = _getProp(member, 'designation');
    final city = _getProp(member, 'city');
    final category = _getProp(member, 'category');
    final int lifeImpacted =
        int.tryParse(
          (_getProp(member, 'lifeImpactedCount') ?? '0').toString(),
        ) ??
        0;

    final userId = _getProp(member, 'id') ?? _getProp(member, 'userId') ?? '';

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                UserStatusAvatar(
                  avatarUrl: avatarUrl,
                  size: 50,
                  userId: userId,
                  userName: displayName,
                  backgroundColor: const Color.fromARGB(255, 4, 78, 236),
                ),
                if (rank != null)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color.fromARGB(255, 144, 139, 139),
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
                        minWidth: 20,
                        minHeight: 20,
                      ),
                      child: Center(
                        child: Text(
                          '$rank',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // User Name + Impact Score
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          displayName.toUpperCase(),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: AppColor.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (AppConfigService.instance.isFeatureEnabled('impact_score')) ...[
                        const SizedBox(width: 6),
                        Image.asset(
                          'assets/coin.png',
                          width: 12,
                          height: 12,
                          fit: BoxFit.contain,
                          color: AppColor.primary,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '$lifeImpacted',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColor.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),

                  // City
                  if (city != null && city.toString().trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      city.toString().trim(),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColor.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],

                  // Category (Level 4)
                  if (category != null &&
                      category.toString().trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      category.toString().trim(),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColor.primary,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],

                  // Business Name (Company)
                  if (companyName != null &&
                      companyName.toString().trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      companyName.toString().trim(),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColor.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],

                  // Designation
                  if (designation != null &&
                      designation.toString().trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      designation.toString().trim(),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColor.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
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
      if (obj is Map<String, dynamic> || obj is Map) {
        final mapObj = obj as Map;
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
              user?['profile_photo_image'] ??
              user?['avatar'] ??
              mapObj['profile_photo_url'] ??
              (mapObj['profile_photo'] is String
                  ? mapObj['profile_photo']
                  : null) ??
              mapObj['profile_photo_image'] ??
              mapObj['avatar'] ??
              user?['image'] ??
              mapObj['image'];
        }
        if (propName == 'companyName') {
          return user?['business_name'] ??
              user?['business'] ??
              user?['company_name'] ??
              user?['company'] ??
              mapObj['business_name'] ??
              mapObj['business'] ??
              mapObj['company_name'] ??
              mapObj['company'];
        }
        if (propName == 'id' || propName == 'userId') {
          return mapObj['id'] ??
              mapObj['userId'] ??
              user?['id'] ??
              user?['userId'] ??
              mapObj['memberId'];
        }
        if (propName == 'city') {
          final rawCity =
              mapObj['city'] ??
              mapObj['cityName'] ??
              mapObj['city_name'] ??
              mapObj['description'] ??
              user?['city'] ??
              user?['cityName'] ??
              user?['city_name'] ??
              user?['description'];
          if (rawCity is Map) {
            return rawCity['name']?.toString() ??
                rawCity['city_name']?.toString();
          }
          return rawCity?.toString();
        }
        if (propName == 'designation') {
          return mapObj['designation'] ??
              mapObj['position'] ??
              user?['designation'] ??
              user?['position'];
        }
        if (propName == 'category') {
          final directL4 =
              user?['level4_category'] ??
              user?['level_4_category'] ??
              mapObj['level4_category'] ??
              mapObj['level_4_category'] ??
              user?['level4Category'] ??
              mapObj['level4Category'] ??
              user?['level4'] ??
              mapObj['level4'] ??
              user?['business_sub_category'] ??
              mapObj['business_sub_category'];
          if (directL4 != null && directL4.toString().trim().isNotEmpty) {
            if (directL4 is Map) {
              final name = directL4['name']?.toString();
              if (name != null && name.trim().isNotEmpty) return name.trim();
            }
            return directL4.toString().trim();
          }
          final cats = user?['categories'] ?? mapObj['categories'];
          if (cats is List && cats.isNotEmpty) {
            final cat = cats.first;
            if (cat is Map) {
              final l4 = cat['level4_category'] ?? cat['level4'];
              if (l4 is Map && l4['name'] != null) {
                return l4['name'].toString().trim();
              } else if (l4 != null && l4.toString().trim().isNotEmpty) {
                return l4.toString().trim();
              }
              final l3 = cat['level3_category'];
              if (l3 is Map && l3['name'] != null) {
                return l3['name'].toString().trim();
              }
              final l2 = cat['level2_category'];
              if (l2 is Map && l2['name'] != null) {
                return l2['name'].toString().trim();
              }
              final l1 = cat['level1_category'];
              if (l1 is Map && l1['name'] != null) {
                return l1['name'].toString().trim();
              }
            }
          }
          final rawCat =
              mapObj['category'] ??
              user?['category'] ??
              mapObj['business_type'] ??
              user?['business_type'];
          if (rawCat != null && rawCat.toString().trim().isNotEmpty) {
            final str = rawCat.toString().trim();
            if (str.contains('>')) {
              final parts = str
                  .split('>')
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList();
              if (parts.length >= 4) return parts[3];
              if (parts.isNotEmpty) return parts.last;
            }
            return str;
          }
          return null;
        }
        if (propName == 'lifeImpactedCount') {
          return user?['life_impacted_count'] ??
              user?['total_life_impact'] ??
              user?['lifeImpactedCount'] ??
              user?['coins_balance'] ??
              user?['impact_score'] ??
              mapObj['life_impacted_count'] ??
              mapObj['total_life_impact'] ??
              mapObj['lifeImpactedCount'] ??
              mapObj['coins_balance'] ??
              mapObj['impact_score'];
        }

        return mapObj[propName] ?? user?[propName];
      }
      // Try reflection-like access for objects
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
            return obj.image;
          } catch (_) {
            return null;
          }
        }
      }
      if (propName == 'companyName') {
        try {
          return obj.businessName;
        } catch (_) {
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
      }
      if (propName == 'city') {
        try {
          final rawCity = obj.city;
          if (rawCity is Map) {
            return rawCity['name']?.toString() ??
                rawCity['city_name']?.toString();
          }
          if (rawCity != null) {
            try {
              return (rawCity as dynamic).name?.toString();
            } catch (_) {
              return rawCity.toString();
            }
          }
        } catch (_) {}
        try {
          return obj.cityName;
        } catch (_) {}
        try {
          return obj.description;
        } catch (_) {}
        return null;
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
          final l4 = obj.level4Category;
          if (l4 != null && l4.toString().trim().isNotEmpty) {
            return l4.toString().trim();
          }
        } catch (_) {}
        try {
          final cat = obj.category;
          if (cat != null && cat.toString().trim().isNotEmpty) {
            final str = cat.toString().trim();
            if (str.contains('>')) {
              final parts = str
                  .split('>')
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList();
              if (parts.length >= 4) return parts[3];
              if (parts.isNotEmpty) return parts.last;
            }
            return str;
          }
        } catch (_) {}
        try {
          return (obj as dynamic).businessType;
        } catch (_) {
          return null;
        }
      }
      if (propName == 'lifeImpactedCount') {
        try {
          return obj.lifeImpactedCount;
        } catch (_) {
          try {
            return obj.totalLifeImpact;
          } catch (_) {
            try {
              return obj.coinsBalance;
            } catch (_) {
              return null;
            }
          }
        }
      }

      if (propName == 'id' || propName == 'userId') {
        try {
          return obj.id;
        } catch (_) {
          try {
            return obj.userId;
          } catch (_) {
            try {
              return obj.memberId;
            } catch (_) {
              return null;
            }
          }
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
