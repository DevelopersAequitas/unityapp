import 'package:flutter/material.dart';
import 'package:unity/features/home/presentation/widgets/post_card/optimized_video_player.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/utils/media_url_utils.dart';
import 'package:unity/widgets/user_status_avatar.dart';
import 'package:intl/intl.dart';
import 'package:unity/services/app_config_service.dart';

class MemberProfileHeader extends StatelessWidget {
  final ProfileEntity member;
  final int postsCount;
  final bool isConnecting;
  final bool isActionLoading;
  final VoidCallback? onAvatarTap;
  final VoidCallback? onConnect;
  final VoidCallback? onFollow;
  final VoidCallback? onMessage;
  /// Real connections from PeersBloc — used for the face-stack in the
  /// "people in your network" row. Each entry is a (name, avatarUrl) record.
  final List<({String name, String avatarUrl})> networkConnections;
  final bool isMutual;
  final VoidCallback? onNetworkRowTap;
  final bool isBookmarked;
  final VoidCallback? onBookmarkTap;

  const MemberProfileHeader({
    super.key,
    required this.member,
    this.postsCount = 0,
    this.isConnecting = false,
    this.isActionLoading = false,
    this.onAvatarTap,
    this.onConnect,
    this.onFollow,
    this.onMessage,
    this.networkConnections = const [],
    this.isMutual = false,
    this.onNetworkRowTap,
    this.isBookmarked = false,
    this.onBookmarkTap,
  });

  void _showVideoDialog(BuildContext context, String videoUrl, double Function(double) scaleFor) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.all(scaleFor(16)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(scaleFor(16)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
              title: const Text(
                'Intro Video',
                style: TextStyle(color: Colors.white),
              ),
            ),
            Flexible(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(scaleFor(12)),
                child: OptimizedVideoPlayer(
                  videoUrl: videoUrl,
                  autoPlay: true,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double w = MediaQuery.sizeOf(context).width;
    double scaleFor(double val) => w >= 600 ? val * 1.15 : val;

    final coverImageUrl = MediaUrlUtils.resolveMediaUrl(member.coverPhotoId);
    final hasCoverImage = coverImageUrl.isNotEmpty;

    final videoMedia = member.media.firstWhere(
      (m) => m.type.toLowerCase().contains('video'),
      orElse: () => const ProfileMediaEntity(id: '', url: '', type: 'video'),
    );
    final rawVideoUrl = videoMedia.url.isNotEmpty
        ? videoMedia.url
        : (videoMedia.id.isNotEmpty
            ? videoMedia.id
            : ((member.introVideoUrl != null && member.introVideoUrl!.isNotEmpty)
                ? member.introVideoUrl!
                : (member.introVideoId ?? '')));
    final videoUrl = MediaUrlUtils.resolveMediaUrl(rawVideoUrl);
    final hasVideo = videoUrl.isNotEmpty;
    debugPrint('[MemberProfileHeader] member.id: ${member.id}, rawVideoUrl: "$rawVideoUrl", resolved videoUrl: "$videoUrl", hasVideo: $hasVideo, mediaCount: ${member.media.length}');

    final coverHeight = scaleFor(165);
    final avatarRadius = scaleFor(46);

    final status = member.connectionStatus?.toLowerCase() ?? 'none';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Cover Photo & Avatar overlap Stack
        Stack(
          clipBehavior: Clip.none,
          children: [
            // Cover Image
            Container(
              width: double.infinity,
              height: coverHeight,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColor.primaryDark,
                    AppColor.primary,
                    AppColor.primaryLight,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: hasCoverImage
                  ? Image.network(
                      coverImageUrl,
                      width: double.infinity,
                      height: coverHeight,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Center(
                          child: Icon(
                            Icons.image_outlined,
                            color: Colors.white.withValues(alpha: 0.3),
                            size: scaleFor(32),
                          ),
                        );
                      },
                    )
                  : Center(
                      child: Icon(
                        Icons.image_outlined,
                        color: Colors.white.withValues(alpha: 0.3),
                        size: scaleFor(32),
                      ),
                    ),
            ),

            // Subtle cover overlay
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.20),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),

        // Headcard Card Overlapping
        Transform.translate(
          offset: Offset(0, -scaleFor(32)),
          child: Container(
            margin: EdgeInsets.symmetric(horizontal: scaleFor(12)),
            padding: EdgeInsets.fromLTRB(
              scaleFor(14),
              0,
              scaleFor(14),
              scaleFor(0),
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(scaleFor(22)),
              border: Border.all(color: AppColor.borderLight),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row (Avatar overlapping & Connection Status Chip & Video & Bookmark)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Avatar wrapping
                    Transform.translate(
                      offset: Offset(0, -scaleFor(42)),
                      child: GestureDetector(
                        onTap: onAvatarTap,
                        child: UserStatusAvatar(
                          userId: member.id,
                          avatarUrl: member.avatar,
                          userName: member.fullName,
                          size: avatarRadius * 2,
                          showRank: false,
                          showOnlineStatus: false,
                        ),
                      ),
                    ),

                    // Top-right Header Actions (Intro Video, Connection Chip, Bookmark button)
                    Padding(
                      padding: EdgeInsets.only(top: scaleFor(10)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (hasVideo && AppConfigService.instance.isFeatureEnabled('intro_videos')) ...[
                                Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: () => _showVideoDialog(context, videoUrl, scaleFor),
                                    borderRadius: BorderRadius.circular(scaleFor(16)),
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: scaleFor(10),
                                        vertical: scaleFor(5),
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            AppColor.primary,
                                            AppColor.primaryDark,
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(scaleFor(16)),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColor.primary.withValues(alpha: 0.3),
                                            blurRadius: 4,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.play_circle_fill,
                                            color: Colors.white,
                                            size: scaleFor(15),
                                          ),
                                          SizedBox(width: scaleFor(4)),
                                          Text(
                                            'Intro Video',
                                            style: AppTypography.label.copyWith(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              fontSize: scaleFor(11),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(width: scaleFor(6)),
                              ],
                              _buildConnectionChip(status, scaleFor),
                            ],
                          ),
                          if (onBookmarkTap != null && AppConfigService.instance.isFeatureEnabled('bookmarks')) ...[
                            SizedBox(height: scaleFor(6)),
                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: onBookmarkTap,
                                borderRadius: BorderRadius.circular(100),
                                child: Container(
                                  width: scaleFor(28),
                                  height: scaleFor(28),
                                  decoration: BoxDecoration(
                                    color: isBookmarked ? AppColor.primary.withValues(alpha: 0.1) : Colors.grey.shade100,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isBookmarked ? AppColor.primary.withValues(alpha: 0.3) : Colors.grey.shade200,
                                      width: 1,
                                    ),
                                  ),
                                  child: Icon(
                                    isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                                    size: scaleFor(15),
                                    color: isBookmarked ? AppColor.primary : Colors.grey.shade600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),

                // Name & Role Details
                Transform.translate(
                  offset: Offset(0, -scaleFor(4)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              member.fullName.toUpperCase(),
                              style: AppTypography.headingLarge.copyWith(
                                fontSize: scaleFor(21),
                                fontWeight: FontWeight.w500,
                                height: 1.12,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (member.isVerifiedPeer) ...[
                            SizedBox(width: scaleFor(6)),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: scaleFor(8),
                                vertical: scaleFor(4),
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(100),
                                border: Border.all(
                                  color: const Color(0xFFBFDBFE),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.verified,
                                    size: scaleFor(13),
                                    color: const Color(0xFF2563EB),
                                  ),
                                  SizedBox(width: scaleFor(4)),
                                  Text(
                                    'VERIFIED',
                                    style: TextStyle(
                                      fontSize: scaleFor(9.5),
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF2563EB),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (member.designation != null &&
                          member.designation!.isNotEmpty) ...[
                        SizedBox(height: scaleFor(6)),
                        RichText(
                          text: TextSpan(
                            style: AppTypography.bodySmall.copyWith(
                              fontSize: scaleFor(13.5),
                              color: Colors.grey.shade700,
                              fontWeight: FontWeight.w600,
                            ),
                            children: [
                              TextSpan(text: '${member.designation} at '),
                              TextSpan(
                                text: member.companyName ?? '',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Colors.black,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      // Location & Industry Pills
                      SizedBox(height: scaleFor(9)),
                      Wrap(
                        spacing: scaleFor(7),
                        runSpacing: scaleFor(7),
                        children: [
                          if (_buildLocationLabel() != null)
                            _buildPill(
                              icon: Icons.location_on_outlined,
                              label: _buildLocationLabel()!,
                              backgroundColor: Colors.grey.shade100,
                              textColor: Colors.grey.shade800,
                              scaleFor: scaleFor,
                            ),
                          if (member.businessType != null &&
                              member.businessType!.isNotEmpty)
                            _buildPill(
                              icon: Icons.chair_alt_outlined,
                              label: member.businessType!,
                              backgroundColor: const Color(0xFFEFEAFE),
                              textColor: const Color(0xFF6D44D6),
                              scaleFor: scaleFor,
                            ),
                          // if (member.lifeImpactedCount > 0 ||
                          //     member.badges > 0 ||
                          //     (member.category?.toLowerCase().contains('influencer') ?? false))
                          //   _buildPill(
                          //     icon: Icons.star_rounded,
                          //     label: 'Influencers',
                          //     backgroundColor: const Color(0xFFFFF7ED),
                          //     textColor: const Color(0xFFEA580C),
                          //     scaleFor: scaleFor,
                          //   ),
                        ],
                      ),

                      // Stats Row (Dynamically guarded & translated)
                      Builder(
                        builder: (context) {
                          final List<Widget> stats = [];
                          if (AppConfigService.instance.isFeatureEnabled('impact_score')) {
                            stats.add(
                              Expanded(
                                child: _buildStatItem(
                                  AppConfigService.instance.translate(
                                    'lives_impacted',
                                    member.lifeImpactedCount == 1
                                        ? 'Life Impacted'
                                        : 'Lives Impacted',
                                  ),
                                  NumberFormat.compact().format(member.lifeImpactedCount),
                                  scaleFor,
                                ),
                              ),
                            );
                          }
                          if (AppConfigService.instance.isFeatureEnabled('connections') ||
                              AppConfigService.instance.isFeatureEnabled('peers')) {
                            stats.add(
                              Expanded(
                                child: _buildStatItem(
                                  AppConfigService.instance.translate('connections', 'Connections'),
                                  NumberFormat.compact().format(member.connectionsCount),
                                  scaleFor,
                                ),
                              ),
                            );
                          }
                          if (AppConfigService.instance.isFeatureEnabled('followers')) {
                            stats.add(
                              Expanded(
                                child: _buildStatItem(
                                  AppConfigService.instance.translate('followers', 'Followers'),
                                  NumberFormat.compact().format(member.followersCount),
                                  scaleFor,
                                ),
                              ),
                            );
                          }
                          if (AppConfigService.instance.isFeatureEnabled('coins_wallet') ||
                              AppConfigService.instance.isFeatureEnabled('claim_coins')) {
                            stats.add(
                              Expanded(
                                child: _buildStatItem(
                                  AppConfigService.instance.translate('coins', 'Coins'),
                                  NumberFormat.compact().format(member.coinsBalance),
                                  scaleFor,
                                ),
                              ),
                            );
                          }

                          if (stats.isEmpty) return const SizedBox.shrink();

                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(height: scaleFor(12)),
                              Container(
                                padding: EdgeInsets.symmetric(vertical: scaleFor(9)),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade50,
                                  borderRadius: BorderRadius.circular(scaleFor(12)),
                                ),
                                child: Row(
                                  children: stats,
                                ),
                              ),
                            ],
                          );
                        },
                      ),

                      // Network Connections Row — shows real data from PeersBloc
                      if (!member.isOwnProfile && networkConnections.isNotEmpty) ...[
                        SizedBox(height: scaleFor(11)),
                        const Divider(height: 1, thickness: 1),
                        SizedBox(height: scaleFor(11)),
                        _buildNetworkRow(scaleFor),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNetworkRow(double Function(double) scaleFor) {
    final shown = networkConnections.take(3).toList();
    final overflow = networkConnections.length - shown.length;
    final faceSize = scaleFor(28);
    final faceStep = scaleFor(18);
    final totalWidth = faceStep * (shown.length - 1) + faceSize +
        (overflow > 0 ? faceStep + faceSize : 0);

    // Build description text
    final names = shown.map((c) => c.name.split(' ').first).toList();
    String nameStr;
    if (names.length == 1) {
      nameStr = names[0];
    } else if (names.length == 2) {
      nameStr = '${names[0]} & ${names[1]}';
    } else {
      nameStr = '${names[0]}, ${names[1]} & ${names[2]}';
    }
    final extraText = overflow > 0 ? ' & $overflow others' : '';
    final totalCount = networkConnections.length;

    return InkWell(
      onTap: onNetworkRowTap,
      borderRadius: BorderRadius.circular(scaleFor(8)),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: scaleFor(4)),
        child: Row(
          children: [
            // Face stack
            SizedBox(
              width: totalWidth,
              height: faceSize,
              child: Stack(
                children: [
                  for (int i = 0; i < shown.length; i++)
                    Positioned(
                      left: i * faceStep,
                      child: _buildNetworkFace(
                        shown[i].name,
                        shown[i].avatarUrl,
                        faceSize,
                      ),
                    ),
                  if (overflow > 0)
                    Positioned(
                      left: shown.length * faceStep,
                      child: Container(
                        width: faceSize,
                        height: faceSize,
                        decoration: BoxDecoration(
                          color: AppColor.primaryUltraLight,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '+$overflow',
                          style: TextStyle(
                            fontSize: scaleFor(9.5),
                            fontWeight: FontWeight.w700,
                            color: AppColor.primary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(width: scaleFor(10)),
            Expanded(
              child: RichText(
                text: TextSpan(
                  style: TextStyle(
                    fontSize: scaleFor(11.5),
                    color: Colors.grey.shade700,
                    height: 1.35,
                    fontFamily: 'Manrope',
                  ),
                  children: [
                    TextSpan(
                      text: isMutual
                          ? '$totalCount mutual connections\n'
                          : '$totalCount people in your network\n',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Colors.black,
                      ),
                    ),
                    TextSpan(
                      text: '$nameStr$extraText',
                    ),
                  ],
                ),
              ),
            ),
            if (onNetworkRowTap != null)
              Icon(
                Icons.arrow_forward_ios,
                size: scaleFor(12),
                color: Colors.grey.shade400,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNetworkFace(String name, String avatarUrl, double size) {
    final hasAvatar = avatarUrl.isNotEmpty;
    final initials = name.trim().split(' ')
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        color: AppColor.primaryUltraLight,
      ),
      alignment: Alignment.center,
      child: ClipOval(
        child: hasAvatar
            ? Image.network(
                avatarUrl,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Center(
                  child: Text(
                    initials,
                    style: TextStyle(
                      fontSize: size * 0.35,
                      fontWeight: FontWeight.w700,
                      color: AppColor.primary,
                    ),
                  ),
                ),
              )
            : Center(
                child: Text(
                  initials,
                  style: TextStyle(
                    fontSize: size * 0.35,
                    fontWeight: FontWeight.w700,
                    color: AppColor.primary,
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildStatItem(
    String label,
    String value,
    double Function(double) scaleFor,
  ) {
    return Column(
      children: [
        Text(
          value,
          style: AppTypography.headingMedium.copyWith(
            fontSize: scaleFor(18),
            fontWeight: FontWeight.w800,
            color: Colors.black,
            height: 1.0,
          ),
        ),
        SizedBox(height: scaleFor(5)),
        Text(
          label,
          style: AppTypography.captionSmall.copyWith(
            fontSize: scaleFor(10.5),
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade500,
          ),
        ),
      ],
    );
  }

  Widget _buildPill({
    required IconData icon,
    required String label,
    required Color backgroundColor,
    required Color textColor,
    required double Function(double) scaleFor,
  }) {
    return Container(
      height: scaleFor(27),
      padding: EdgeInsets.symmetric(horizontal: scaleFor(11)),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(scaleFor(100)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: scaleFor(15), color: textColor),
          SizedBox(width: scaleFor(5)),
          Text(
            label,
            style: TextStyle(
              fontSize: scaleFor(11.5),
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectionChip(String status, double Function(double) scaleFor) {
    if (status == 'connected') {
      return Container(
        height: scaleFor(30),
        padding: EdgeInsets.only(left: scaleFor(11), right: scaleFor(13)),
        decoration: BoxDecoration(
          color: AppColor.successLight,
          borderRadius: BorderRadius.circular(scaleFor(100)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle,
              size: scaleFor(16),
              color: AppColor.success,
            ),
            SizedBox(width: scaleFor(6)),
            Text(
              'Connected',
              style: TextStyle(
                fontSize: scaleFor(11.5),
                fontWeight: FontWeight.w700,
                color: AppColor.success,
              ),
            ),
          ],
        ),
      );
    } else if (status == 'pending' || status == 'requested') {
      return Container(
        height: scaleFor(30),
        padding: EdgeInsets.only(left: scaleFor(11), right: scaleFor(13)),
        decoration: BoxDecoration(
          color: AppColor.warningLight,
          borderRadius: BorderRadius.circular(scaleFor(100)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.schedule, size: scaleFor(16), color: AppColor.warning),
            SizedBox(width: scaleFor(6)),
            Text(
              'Request sent',
              style: TextStyle(
                fontSize: scaleFor(11.5),
                fontWeight: FontWeight.w700,
                color: AppColor.warning,
              ),
            ),
          ],
        ),
      );
    } else {
      return Container(
        height: scaleFor(30),
        padding: EdgeInsets.only(left: scaleFor(11), right: scaleFor(13)),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(scaleFor(100)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.person_add_outlined,
              size: scaleFor(16),
              color: Colors.grey.shade600,
            ),
            SizedBox(width: scaleFor(6)),
            Text(
              'Not in network',
              style: TextStyle(
                fontSize: scaleFor(11.5),
                fontWeight: FontWeight.w700,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      );
    }
  }

  String? _buildLocationLabel() {
    final parts = [member.city, member.state, member.country]
        .where((s) => s != null && s.trim().isNotEmpty)
        .map((s) => s!.trim())
        .toList();
    if (parts.isNotEmpty) {
      return parts.join(', ');
    }
    if (member.location != null && member.location!.isNotEmpty) {
      return member.location;
    }
    return null;
  }
}
