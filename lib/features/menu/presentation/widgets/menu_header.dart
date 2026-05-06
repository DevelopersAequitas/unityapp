import 'package:flutter/material.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/animated_rank_avatar.dart';
import 'package:unity/widgets/user_status_avatar.dart';

class MenuHeader extends StatelessWidget {
  final ProfileEntity profile;

  const MenuHeader({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColor.buttonbackgroundcolor,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      padding: const EdgeInsets.only(top: 16, left: 20, right: 20, bottom: 24),
      child: Row(
        children: [
          UserStatusAvatar(
            userId: profile.id,
            avatarUrl: profile.avatar,
            userName: profile.fullName,
            showRank: false,
            size: AppAvatarSizes.getDiameter(AppAvatarSizes.large),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.fullName.isNotEmpty ? profile.fullName : 'User',
                  style: AppTypography.h3.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  _buildDesignationText(),
                  style: AppTypography.bodySmall.copyWith(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _buildDesignationText() {
    final des = profile.designation;
    final com = profile.companyName;
    if (des != null && des.isNotEmpty && com != null && com.isNotEmpty) {
      return '$des at $com';
    }
    return des ?? com ?? profile.fullName; // fallback to name if both null
  }
}
