import 'package:flutter/material.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/theme/app_color.dart';
import 'package:unity_app/core/widgets/app_avatar.dart';
import 'package:unity_app/core/widgets/offline_prompt_dialog.dart';
import 'package:unity_app/features/peers/domain/entities/peer_entity.dart';

class FeedPeerHeader extends StatelessWidget {
  final PeerEntity peer;
  final bool showCategory;
  final bool singleLineName;

  const FeedPeerHeader({
    super.key,
    required this.peer,
    this.showCategory = true,
    this.singleLineName = false,
  });

  void _openPeer(BuildContext context, PeerEntity peer) {
    if (!OfflineGuard.check(context, actionName: 'view this peer profile')) {
      return;
    }
    Navigator.of(context).pushNamed(
      AppRoutes.peerProfile,
      arguments: peer.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary;
    final secondaryColor = isDark ? AppColor.darkTextSecondary : AppColor.lightTextSecondary;
    final companyAndRole = [
      if (peer.designation?.trim().isNotEmpty == true) peer.designation!.trim(),
      if (peer.companyName?.trim().isNotEmpty == true) peer.companyName!.trim(),
    ].join(' · ');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openPeer(context, peer),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppAvatar(
                imageUrl: peer.profilePhotoUrl,
                name: peer.displayName,
                size: 46,
                showOnlineBadge: true,
                isOnline: peer.isOnline,
                isPro: peer.isPro,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            singleLineName
                                ? peer.displayName.toUpperCase()
                                : peer.displayName,
                            maxLines: singleLineName ? 1 : null,
                            overflow: singleLineName
                                ? TextOverflow.ellipsis
                                : TextOverflow.clip,
                            softWrap: !singleLineName,
                            style: TextStyle(
                              color: titleColor,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              height: 1.15,
                            ),
                          ),
                        ),
                        if (peer.isVerified) ...[
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.verified_rounded,
                            size: 14,
                            color: AppColor.primaryBlue,
                          ),
                        ],
                        if (peer.isPro) ...[
                          const SizedBox(width: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 2,
                            ),
                            decoration: const BoxDecoration(
                              gradient: AppColor.brandGradient,
                              borderRadius: BorderRadius.all(
                                Radius.circular(4),
                              ),
                            ),
                            child: const Text(
                              'PRO',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 8,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.25,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (companyAndRole.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.business_center_outlined,
                            size: 13,
                            color: secondaryColor,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              companyAndRole,
                              softWrap: true,
                              style: TextStyle(
                                color: secondaryColor,
                                fontSize: 11,
                                height: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (peer.city?.trim().isNotEmpty == true) ...[
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 13,
                            color: secondaryColor,
                          ),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              peer.city!.trim(),
                              softWrap: true,
                              style: TextStyle(
                                color: secondaryColor,
                                fontSize: 10.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (showCategory &&
                        peer.category?.trim().isNotEmpty == true) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE7F7F5),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          peer.category!.trim(),
                          softWrap: true,
                          style: const TextStyle(
                            color: Color(0xFF087F78),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (peer.lifeImpactedCount != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColor.darkSurfaceSubtle
                        : AppColor.lightSurfaceMuted,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isDark
                          ? AppColor.darkBorder
                          : AppColor.lightBorder.withValues(alpha: 0.8),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.person_rounded,
                        size: 13,
                        color: AppColor.primaryBlue,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${peer.lifeImpactedCount}',
                        style: TextStyle(
                          color: isDark
                              ? AppColor.darkTextPrimary
                              : AppColor.primaryBlue,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
