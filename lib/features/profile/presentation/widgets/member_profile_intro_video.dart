import 'package:flutter/material.dart';
import 'package:unity/features/home/presentation/widgets/post_card/optimized_video_player.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class MemberProfileIntroVideo extends StatelessWidget {
  final ProfileEntity member;
  final double Function(double) scaleFor;

  const MemberProfileIntroVideo({
    super.key,
    required this.member,
    required this.scaleFor,
  });

  @override
  Widget build(BuildContext context) {
    final videoMedia = member.media.firstWhere(
      (m) => m.type == 'video',
      orElse: () => const ProfileMediaEntity(id: '', url: '', type: 'video'),
    );

    if (videoMedia.url.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: EdgeInsets.only(bottom: scaleFor(16)),
      child: InkWell(
        onTap: () => _showVideoDialog(context, videoMedia.url),
        borderRadius: BorderRadius.circular(scaleFor(12)),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: scaleFor(16),
            vertical: scaleFor(12),
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColor.primary,
                AppColor.primary.withValues(alpha: 0.8),
              ],
            ),
            borderRadius: BorderRadius.circular(scaleFor(12)),
            boxShadow: [
              BoxShadow(
                color: AppColor.primary.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.play_circle_fill,
                color: Colors.white,
                size: scaleFor(24),
              ),
              SizedBox(width: scaleFor(12)),
              Text(
                'View Intro Video',
                style: AppTypography.label.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: scaleFor(14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showVideoDialog(BuildContext context, String videoUrl) {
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
              child: Padding(
                padding: EdgeInsets.only(bottom: scaleFor(16)),
                child: OptimizedVideoPlayer(
                  videoUrl: videoUrl,
                  autoPlay: true,
                  loop: false,
                  startMuted: false,
                  aspectRatio: 9 / 16, // Assuming portrait intro video
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
