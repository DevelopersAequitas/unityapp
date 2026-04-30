import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:unity/theme/color/app_color.dart';

class AchievementAvatar extends StatelessWidget {
  final String? profilePhotoUrl;
  final String displayName;
  final int rank;
  final Color rankColor;

  const AchievementAvatar({
    super.key,
    required this.profilePhotoUrl,
    required this.displayName,
    required this.rank,
    required this.rankColor,
  });

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 80,
      backgroundImage: profilePhotoUrl != null 
          ? NetworkImage(profilePhotoUrl!) 
          : null,
      backgroundColor: AppColor.backgroundSecondary,
      child: profilePhotoUrl == null 
        ? Text(
            displayName.isNotEmpty ? displayName[0] : '?',
            style: const TextStyle(fontSize: 40, color: Colors.white, fontWeight: FontWeight.bold)
          ) 
        : null,
    ).animate().scale(duration: 800.ms, curve: Curves.easeOutBack);
  }
}
