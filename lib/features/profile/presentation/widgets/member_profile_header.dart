import 'package:flutter/material.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/utils/scale_utils.dart';
import 'package:unity/utils/media_url_utils.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/user_status_avatar.dart';

class MemberProfileHeader extends StatelessWidget {
  final ProfileEntity member;
  final bool isConnecting;
  final bool isActionLoading;
  final VoidCallback? onAvatarTap;
  final VoidCallback? onConnect;
  final VoidCallback? onFollow;
  final VoidCallback? onMessage;

  const MemberProfileHeader({
    super.key,
    required this.member,
    this.isConnecting = false,
    this.isActionLoading = false,
    this.onAvatarTap,
    this.onConnect,
    this.onFollow,
    this.onMessage,
  });

  @override
  Widget build(BuildContext context) {
    double scaleFor(double val) => ScaleUtils.scaleByHeight(context, val);

    final coverImageUrl = MediaUrlUtils.resolveMediaUrl(member.coverPhotoId);
    final hasCoverImage = coverImageUrl.isNotEmpty;

    final coverHeight = scaleFor(120);
    final avatarRadius = scaleFor(45);

    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            // Cover Image
            Container(
              width: double.infinity,
              height: coverHeight,
              color: Colors.grey.shade100,
              child: hasCoverImage
                  ? Image.network(
                      coverImageUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: coverHeight,
                      alignment: Alignment.center,
                      errorBuilder: (context, error, stackTrace) =>
                          _buildCoverFallback(scaleFor, coverHeight),
                    )
                  : _buildCoverFallback(scaleFor, coverHeight),
            ),

            // Subtle Gradient Overlay for Cover
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.1),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.2),
                    ],
                  ),
                ),
              ),
            ),

            // Profile Picture - Half overlapping cover
            Positioned(
              bottom: -avatarRadius,
              left: scaleFor(20),
              child: GestureDetector(
                onTap: onAvatarTap,
                child: Hero(
                  tag: 'profile_${member.id}',
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: UserStatusAvatar(
                      userId: member.id,
                      avatarUrl: member.avatar,
                      userName: member.fullName,
                      size: avatarRadius * 2,
                      showRank: false,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),

        // Extra spacing for avatar overlap
        SizedBox(height: avatarRadius + scaleFor(10)),
      ],
    );
  }

  Widget _buildCoverFallback(double Function(double) scaleFor, double height) {
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColor.primaryUltraLight,
            AppColor.primaryUltraLight.withValues(alpha: 0.8),
            Colors.white.withValues(alpha: 0.5),
          ],
        ),
      ),
    );
  }


}
