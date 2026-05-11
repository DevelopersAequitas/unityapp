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

    final coverHeight = scaleFor(160);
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
                      alignment: Alignment.topCenter,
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
                      border: Border.all(color: Colors.white, width: 4),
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

        // Actions Section (Below Cover, to the right of avatar space)
        Padding(
          padding: EdgeInsets.only(
            left: (avatarRadius * 2) + scaleFor(30),
            right: scaleFor(20),
            top: scaleFor(12),
            bottom: scaleFor(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Expanded(child: _buildPrimaryAction(context, scaleFor)),
              SizedBox(width: scaleFor(8)),
              _buildFollowAction(scaleFor),
            ],
          ),
        ),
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

  Widget _buildPrimaryAction(
    BuildContext context,
    double Function(double) scaleFor,
  ) {
    final status = member.connectionStatus?.toLowerCase() ?? 'none';

    if (status == 'connected') {
      return _actionButton(
        label: 'Message',
        onTap: onMessage,
        scaleFor: scaleFor,
        isPrimary: true,
      );
    } else if (status == 'pending' || status == 'requested') {
      return _actionButton(
        label: 'Requested',
        onTap: null,
        scaleFor: scaleFor,
        isPrimary: false,
        isLoading: isConnecting,
        backgroundColor: Colors.grey.shade100,
        textColor: Colors.grey.shade500,
        borderColor: Colors.grey.shade300,
      );
    } else {
      return _actionButton(
        label: 'Connect',
        onTap: onConnect,
        scaleFor: scaleFor,
        isPrimary: true,
        isLoading: isConnecting,
      );
    }
  }

  Widget _buildFollowAction(double Function(double) scaleFor) {
    return _actionButton(
      label: member.isFollowing ? 'Following' : 'Follow',
      onTap: onFollow,
      scaleFor: scaleFor,
      isPrimary: !member.isFollowing,
      isLoading: isActionLoading,
      backgroundColor: Colors.white,
      textColor: AppColor.buttonbackgroundcolor,
      borderColor: AppColor.buttonbackgroundcolor.withValues(alpha: 0.5),
      width: member.isFollowing ? scaleFor(100) : scaleFor(80),
    );
  }

  Widget _actionButton({
    required String label,
    required VoidCallback? onTap,
    required double Function(double) scaleFor,
    bool isPrimary = true,
    bool isLoading = false,
    Color? backgroundColor,
    Color? textColor,
    Color? borderColor,
    double? width,
  }) {
    return SizedBox(
      height: scaleFor(38),
      width: width,
      child: ElevatedButton(
        onPressed: isLoading ? null : onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor:
              backgroundColor ??
              (isPrimary ? AppColor.buttonbackgroundcolor : Colors.white),
          foregroundColor:
              textColor ??
              (isPrimary ? Colors.white : AppColor.buttonbackgroundcolor),
          elevation: isPrimary ? 2 : 0,
          padding: EdgeInsets.symmetric(horizontal: scaleFor(12)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(scaleFor(12)),
            side: borderColor != null
                ? BorderSide(color: borderColor)
                : BorderSide.none,
          ),
        ),
        child: isLoading
            ? SizedBox(
                height: scaleFor(16),
                width: scaleFor(16),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    textColor ??
                        (isPrimary
                            ? Colors.white
                            : AppColor.buttonbackgroundcolor),
                  ),
                ),
              )
            : Text(
                label,
                style: TextStyle(
                  fontSize: scaleFor(13),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.1,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
      ),
    );
  }
}
