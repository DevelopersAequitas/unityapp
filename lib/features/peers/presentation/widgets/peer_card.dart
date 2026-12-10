import 'package:flutter/material.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/theme/app_color.dart';
import 'package:unity_app/core/utils/paywall_gate_helper.dart';
import 'package:unity_app/core/widgets/app_avatar.dart';
import 'package:unity_app/core/widgets/app_highlight_wrapper.dart';
import 'package:unity_app/core/widgets/app_snack_bar.dart';
import 'package:unity_app/core/widgets/offline_prompt_dialog.dart';
import 'package:unity_app/core/widgets/saved_discovery_tip.dart';
import 'package:unity_app/features/p2p_meetings/presentation/widgets/scheduled/schedule_p2p_meeting_sheet.dart';
import 'package:unity_app/features/peers/domain/entities/peer_entity.dart';

class PeerCard extends StatelessWidget {
  final PeerEntity peer;
  final bool isCurrentUser;
  final bool isHighlighted;
  final VoidCallback? onConnect;
  final VoidCallback? onFollow;
  final VoidCallback? onMessage;
  final VoidCallback onBookmark;
  final VoidCallback? onScheduleP2P;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;
  final bool showBorder;
  final bool showActions;
  final String? timeAgo;

  const PeerCard({
    super.key,
    required this.peer,
    this.isCurrentUser = false,
    this.isHighlighted = false,
    this.onConnect,
    this.onFollow,
    this.onMessage,
    required this.onBookmark,
    this.onScheduleP2P,
    this.onTap,
    this.margin,
    this.padding,
    this.showBorder = true,
    this.showActions = true,
    this.timeAgo,
  });

  @override
  Widget build(BuildContext context) {
    Widget card = Container(
      decoration: BoxDecoration(
        color: showBorder ? AppColor.lightSurface : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        border: showBorder ? Border.all(color: AppColor.lightBorder) : null,
        boxShadow: showBorder
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap != null
              ? () {
                  if (!OfflineGuard.check(
                    context,
                    actionName: 'view this peer profile',
                  )) {
                    return;
                  }
                  onTap!();
                }
              : null,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding:
                padding ??
                const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                if (!isCurrentUser && showActions) ...[
                  const SizedBox(height: 8),
                  _buildActions(context),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    if (isHighlighted) {
      card = AppHighlightWrapper(
        isHighlighted: true,
        borderRadius: BorderRadius.circular(10),
        child: card,
      );
    }

    return Padding(
      padding:
          margin ?? const EdgeInsets.symmetric(horizontal: 14, vertical: 4.5),
      child: card,
    );
  }

  Widget _buildHeader() {
    final hasDesignationOrCompany =
        (peer.designation != null && peer.designation!.trim().isNotEmpty) ||
        (peer.companyName != null && peer.companyName!.trim().isNotEmpty);
    final hasCity = peer.city != null && peer.city!.trim().isNotEmpty;
    final hasCategory =
        peer.category != null && peer.category!.trim().isNotEmpty;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppAvatar(
          imageUrl: peer.profilePhotoUrl,
          name: peer.displayName,
          size: 38,
          showOnlineBadge: true,
          isOnline: peer.isOnline,
          isPro: peer.isPro,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Row 1: Name + verified + PRO + YOU
              Row(
                children: [
                  Flexible(
                    child: Text(
                      peer.displayName.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColor.lightTextPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (peer.isVerified) ...[
                    const SizedBox(width: 3),
                    const Icon(
                      Icons.verified_rounded,
                      size: 13,
                      color: AppColor.primaryBlue,
                    ),
                  ],
                  if (peer.isPro) ...[
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        gradient: AppColor.brandGradient,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'PRO',
                        style: TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.w500,
                          color: AppColor.white,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                  if (isCurrentUser) ...[
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: AppColor.primaryBlue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'YOU',
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w500,
                          color: AppColor.primaryBlue,
                        ),
                      ),
                    ),
                  ],
                ],
              ),

              // Row 2: City (after peer name)
              if (hasCity) ...[
                const SizedBox(height: 1.5),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_rounded,
                      size: 10,
                      color: AppColor.lightTextSecondary,
                    ),
                    const SizedBox(width: 2.5),
                    Expanded(
                      child: Text(
                        peer.city!.trim(),
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColor.lightTextSecondary,
                          height: 1.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],

              // Row 3: Designation · Company
              if (hasDesignationOrCompany) ...[
                const SizedBox(height: 1.5),
                Row(
                  children: [
                    const Icon(
                      Icons.business_center_rounded,
                      size: 10,
                      color: AppColor.lightTextSecondary,
                    ),
                    const SizedBox(width: 2.5),
                    Expanded(
                      child: Text(
                        [
                          if (peer.designation != null &&
                              peer.designation!.trim().isNotEmpty)
                            peer.designation!.trim(),
                          if (peer.companyName != null &&
                              peer.companyName!.trim().isNotEmpty)
                            peer.companyName!.trim(),
                        ].join(' · '),
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColor.lightTextSecondary,
                          height: 1.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],

              // Row 4: Category (Gradient Colored Text, No Background)
              if (hasCategory) ...[
                const SizedBox(height: 2.5),
                ShaderMask(
                  blendMode: BlendMode.srcIn,
                  shaderCallback: (bounds) =>
                      AppColor.brandGradient.createShader(
                        Rect.fromLTWH(0, 0, bounds.width, bounds.height),
                      ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.sell_outlined,
                        size: 9.0,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 3.0),
                      Flexible(
                        child: Text(
                          peer.category!.trim(),
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                            letterSpacing: 0.1,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        // Right Corner: Impact Badge & optional timeAgo
        if (peer.lifeImpactedCount != null ||
            (timeAgo != null && timeAgo!.isNotEmpty)) ...[
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (peer.lifeImpactedCount != null)
                _buildImpactBadge(peer.lifeImpactedCount!),
              if (timeAgo != null && timeAgo!.isNotEmpty) ...[
                const SizedBox(height: 3),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.access_time_rounded,
                      size: 9.5,
                      color: AppColor.lightTextTertiary,
                    ),
                    const SizedBox(width: 2.5),
                    Text(
                      timeAgo!,
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w400,
                        color: AppColor.lightTextTertiary,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildImpactBadge(int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: BoxDecoration(
        color: AppColor.lightSurfaceMuted,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: AppColor.lightBorder.withValues(alpha: 0.8),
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
            '$count',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColor.primaryBlue,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    final statusLower = peer.connectionStatus.toLowerCase();
    final isPending =
        peer.isRequested ||
        statusLower == 'pending' ||
        statusLower == 'pending_sent' ||
        statusLower == 'requested';
    final isConnected =
        peer.isConnected ||
        statusLower == 'connected' ||
        statusLower == 'approved' ||
        statusLower == 'accepted';
    final hasScheduleP2P = isConnected;

    return Row(
      children: [
        // 1. Left Button: CONNECT / REQUESTED / SCHEDULE P2P (Gradient Border and Text)
        Expanded(
          child: Container(
            height: 38,
            decoration: BoxDecoration(
              gradient: (!isPending) ? AppColor.brandGradient : null,
              color: isPending ? AppColor.lightSurfaceSubtle : null,
              borderRadius: BorderRadius.circular(6),
              border: isPending
                  ? Border.all(color: AppColor.lightBorder)
                  : null,
            ),
            padding: (!isPending) ? const EdgeInsets.all(1.0) : EdgeInsets.zero,
            child: Container(
              decoration: BoxDecoration(
                color: isPending ? Colors.transparent : Colors.white,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Material(
                color: AppColor.transparent,
                child: InkWell(
                  onTap: hasScheduleP2P
                      ? (onScheduleP2P ??
                            () {
                              if (!OfflineGuard.check(
                                context,
                                actionName: 'schedule P2P meetings',
                              )) {
                                return;
                              }
                              ScheduleP2pMeetingSheet.show(
                                context,
                                initialPeer: peer,
                                onSuccess: () {
                                  AppSnackBar.showSuccess(
                                    context,
                                    'Meeting invitation sent successfully',
                                  );
                                },
                              );
                            })
                      : ((!isPending && !isConnected)
                            ? () {
                                if (!OfflineGuard.check(
                                  context,
                                  actionName: 'send connection requests',
                                )) {
                                  return;
                                }
                                if (!PaywallGateHelper.checkPro(
                                  context,
                                  message:
                                      'Upgrade to Pro to send connection requests.',
                                )) {
                                  return;
                                }
                                onConnect?.call();
                              }
                            : null),
                  borderRadius: BorderRadius.circular(5),
                  child: Center(
                    child: isPending
                        ? const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  'REQUESTED',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: 0.1,
                                    color: AppColor.lightTextSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          )
                        : ShaderMask(
                            blendMode: BlendMode.srcIn,
                            shaderCallback: (bounds) =>
                                AppColor.brandGradient.createShader(
                                  Rect.fromLTWH(
                                    0,
                                    0,
                                    bounds.width,
                                    bounds.height,
                                  ),
                                ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (hasScheduleP2P) ...[
                                  const Icon(
                                    Icons.calendar_month_rounded,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 2.5),
                                  const Flexible(
                                    child: Text(
                                      'SCHEDULE',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.1,
                                        color: Colors.white,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ] else ...[
                                  const Icon(
                                    Icons.person_add_outlined,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 2.5),
                                  const Flexible(
                                    child: Text(
                                      'CONNECT',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.1,
                                        color: Colors.white,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),

        // 2. Middle Button: FOLLOW / FOLLOWING (Primary Color Border & Text)
        Expanded(
          child: Container(
            height: 36,
            decoration: BoxDecoration(
              color: peer.isFollowing ? const Color(0xFFEFF4FF) : Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColor.primaryBlue, width: 1.0),
            ),
            child: Material(
              color: AppColor.transparent,
              child: InkWell(
                onTap: () {
                  if (onFollow != null) {
                    if (!OfflineGuard.check(
                      context,
                      actionName: 'follow peers',
                    )) {
                      return;
                    }
                    onFollow!();
                  }
                },
                borderRadius: BorderRadius.circular(6),
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        peer.isFollowing
                            ? Icons.check_rounded
                            : Icons.person_add_alt_1_outlined,
                        size: 14,
                        color: AppColor.primaryBlue,
                      ),
                      const SizedBox(width: 2.5),
                      Flexible(
                        child: Text(
                          peer.isFollowing ? 'FOLLOWING' : 'FOLLOW',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.1,
                            color: AppColor.primaryBlue,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),

        // 3. Right Button: MESSAGE (Gradient Border and Text)
        Expanded(
          child: Container(
            height: 36,
            decoration: BoxDecoration(
              gradient: AppColor.brandGradient,
              borderRadius: BorderRadius.circular(6),
            ),
            padding: const EdgeInsets.all(1.0),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Material(
                color: AppColor.transparent,
                child: InkWell(
                  onTap: () {
                    if (!OfflineGuard.check(
                      context,
                      actionName: 'message peers',
                    )) {
                      return;
                    }
                    if (!PaywallGateHelper.checkPro(
                      context,
                      message: 'Upgrade to Pro to message peers.',
                    )) {
                      return;
                    }
                    if (onMessage != null) {
                      onMessage!();
                    } else {
                      Navigator.pushNamed(
                        context,
                        AppRoutes.directChat,
                        arguments: {
                          'peer_id': peer.id,
                          'peer_name': peer.displayName,
                          'peer_avatar': peer.profilePhotoUrl,
                        },
                      );
                    }
                  },
                  borderRadius: BorderRadius.circular(5),
                  child: Center(
                    child: ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: (bounds) =>
                          AppColor.brandGradient.createShader(
                        Rect.fromLTWH(0, 0, bounds.width, bounds.height),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                          SizedBox(width: 2.5),
                          Flexible(
                            child: Text(
                              'MESSAGE',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.1,
                                color: Colors.white,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),

        // 4. Bookmark Button (Primary Color Border & Icon)
        Container(
          width: 32,
          height: 36,
          decoration: BoxDecoration(
            color: peer.isBookmarked
                ? const Color(0xFFEFF4FF)
                : Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: AppColor.primaryBlue,
              width: 1.0,
            ),
          ),
          child: Material(
            color: AppColor.transparent,
            child: InkWell(
              onTap: () {
                if (!OfflineGuard.check(
                  context,
                  actionName: 'bookmark peers',
                )) {
                  return;
                }
                if (!peer.isBookmarked) {
                  SavedDiscoveryTip.showIfFirstTime(
                    context,
                    type: SavedTipType.peer,
                    onViewTap: () => Navigator.of(
                      context,
                    ).pushNamed(AppRoutes.bookmarkedPeers),
                  );
                }
                onBookmark();
              },
              borderRadius: BorderRadius.circular(6),
              child: Icon(
                peer.isBookmarked
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                size: 15,
                color: AppColor.primaryBlue,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
