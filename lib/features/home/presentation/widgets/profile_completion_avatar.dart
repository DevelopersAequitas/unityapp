import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/animated_rank_avatar.dart';
import 'package:unity/widgets/user_status_avatar.dart';

class ProfileCompletionAvatar extends StatelessWidget {
  final String userId;
  final String avatarUrl;
  final String userName;
  final int completionPercentage;
  final double size;
  final double avatarRadius;

  const ProfileCompletionAvatar({
    super.key,
    required this.userId,
    required this.avatarUrl,
    required this.userName,
    required this.completionPercentage,
    this.size = 38,
    this.avatarRadius = 18,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = completionPercentage.clamp(0, 100);
    final progress = clamped / 100.0;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: progress,
            strokeWidth: 3,
            backgroundColor: Colors.grey.shade300,
            valueColor: const AlwaysStoppedAnimation<Color>(AppColor.primary),
            strokeCap: StrokeCap.round,
          ),
          UserStatusAvatar(
            userId: userId,
            avatarUrl: avatarUrl,
            userName: userName,
            size: avatarRadius * 2,
            showRank: false,
          ),
        ],
      ),
    );
  }
}
