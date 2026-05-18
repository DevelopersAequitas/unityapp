import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/user_status_avatar.dart';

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
                ),
                if (rank != null)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: AppColor.primary,
                        shape: BoxShape.circle,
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
                  Text(
                    displayName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColor.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  if (designation != null || companyName != null)
                    Text(
                      [designation, companyName]
                          .where((e) => e != null && e.toString().isNotEmpty)
                          .join(' @ '),
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColor.textSecondary.withValues(alpha: 0.8),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  if (category != null || city != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        [category, city]
                            .where((e) => e != null && e.toString().isNotEmpty)
                            .join(' | '),
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColor.textTertiary.withValues(alpha: 0.7),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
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
              obj['profile_photo_url'] ??
              user?['image'] ??
              obj['image'];
        }
        if (propName == 'id' || propName == 'userId') {
          return obj['id'] ?? obj['userId'] ?? user?['id'] ?? user?['userId'] ?? obj['memberId'];
        }
        if (propName == 'city') return obj['city'] ?? obj['cityName'] ?? obj['city_name'] ?? obj['description'] ?? user?['city'] ?? user?['cityName'] ?? user?['city_name'] ?? user?['description'];
        if (propName == 'designation') return obj['designation'] ?? obj['position'] ?? user?['designation'] ?? user?['position'];
        if (propName == 'category') return obj['category'] ?? user?['category'];
        
        return obj[propName] ?? user?[propName];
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
        return obj.profilePhotoUrl ?? obj.image;
      }
      if (propName == 'companyName') return obj.companyName ?? obj.company;
      if (propName == 'designation') return obj.designation;
      if (propName == 'city') return obj.city ?? obj.cityName ?? obj.description;
      if (propName == 'designation') return obj.designation ?? obj.position;
      if (propName == 'category') return obj.category;
      
      if (propName == 'id' || propName == 'userId') {
        try { return obj.id; } catch (_) {
          try { return obj.userId; } catch (_) {
            try { return obj.memberId; } catch (_) { return null; }
          }
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}

