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
      // Use NoSuchMethodError or similar check if needed, but for simplicity:
      // We can use a map approach if obj is a map, or reflection if allowed (not in Flutter)
      // Since we know the types, we can use if-else or just catch the error.

      // ConnectionModel / RequestModel use 'name', 'avatar'
      // MemberListItem uses 'displayName', 'profilePhotoUrl'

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

      // Fallback for other properties
      final mirror = obj.toString(); // Just to trigger a check
      // This is hacky. Better approach is to check type.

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
