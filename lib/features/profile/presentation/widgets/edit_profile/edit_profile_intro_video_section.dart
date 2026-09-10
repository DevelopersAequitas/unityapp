import 'dart:io';
import 'package:flutter/material.dart';
import 'package:unity/features/home/presentation/widgets/post_card/optimized_video_player.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/utils/media_url_utils.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/widgets/upload_progress_overlay.dart';

class EditProfileIntroVideoSection extends StatelessWidget {
  final String? introVideoId;
  final File? selectedIntroVideo;
  final bool isUploading;
  final VoidCallback onPickVideo;
  final VoidCallback onRemoveVideo;

  const EditProfileIntroVideoSection({
    super.key,
    this.introVideoId,
    this.selectedIntroVideo,
    required this.isUploading,
    required this.onPickVideo,
    required this.onRemoveVideo,
  });

  String _getVideoUrl() {
    if (selectedIntroVideo != null) {
      return selectedIntroVideo!.path;
    }
    if (introVideoId != null && introVideoId!.isNotEmpty) {
      return MediaUrlUtils.resolveMediaUrl(introVideoId!);
    }
    return '';
  }

  void _showVideoDialog(BuildContext context, String videoUrl) {
    if (videoUrl.isEmpty) return;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.pop(ctx),
              ),
              title: const Text(
                'Intro Video (Max 30s)',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
            Flexible(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 480),
                  child: OptimizedVideoPlayer(
                    videoUrl: videoUrl,
                    autoPlay: true,
                    loop: true,
                    startMuted: false,
                    aspectRatio: 9 / 16,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final videoUrl = _getVideoUrl();
    final hasVideo = videoUrl.isNotEmpty;

    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8.0),
                decoration: BoxDecoration(
                  color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.videocam_rounded,
                  color: AppColor.buttonbackgroundcolor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12.0),
              Text(
                '30-Sec Intro Video',
                style: AppTypography.titleSmall.bold.withColor(Colors.black87),
              ),
              const SizedBox(width: 8.0),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Max 30s',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColor.buttonbackgroundcolor,
                  ),
                ),
              ),
              const Spacer(),
              if (hasVideo && !isUploading)
                IconButton(
                  onPressed: onRemoveVideo,
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.redAccent,
                    size: 22,
                  ),
                  tooltip: 'Remove video',
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          const SizedBox(height: 8.0),
          Text(
            'Bring your profile to life with a short intro video (max 30s).',
            style: AppTypography.labelMedium.withColor(Colors.grey[600]!),
          ),
          const SizedBox(height: 14.0),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: hasVideo
                  ? AppColor.buttonbackgroundcolor.withValues(alpha: 0.03)
                  : Colors.grey[50],
              borderRadius: BorderRadius.circular(12.0),
              border: Border.all(
                color: hasVideo
                    ? AppColor.buttonbackgroundcolor.withValues(alpha: 0.3)
                    : Colors.grey[300]!,
                width: 1,
              ),
            ),
            child: isUploading
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20.0, horizontal: 16.0),
                    child: ValueListenableBuilder<UploadProgress?>(
                      valueListenable: ProfileService.currentUploadProgress,
                      builder: (context, progress, _) {
                        if (progress != null) {
                          return UploadProgressPreviewCard(progress: progress);
                        }
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                height: 32,
                                width: 32,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  valueColor: AlwaysStoppedAnimation(
                                    AppColor.buttonbackgroundcolor,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14.0),
                              Text(
                                'Uploading intro video...',
                                style: AppTypography.labelMedium.withColor(
                                  AppColor.buttonbackgroundcolor,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  )
                : hasVideo
                    ? Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                GestureDetector(
                                  onTap: () => _showVideoDialog(context, videoUrl),
                                  child: Container(
                                    padding: const EdgeInsets.all(12.0),
                                    decoration: BoxDecoration(
                                      color: AppColor.buttonbackgroundcolor.withValues(
                                        alpha: 0.12,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.play_arrow_rounded,
                                      size: 32,
                                      color: AppColor.buttonbackgroundcolor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14.0),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Intro Video Ready',
                                        style: AppTypography.titleSmall.bold.withColor(
                                          AppColor.buttonbackgroundcolor,
                                        ),
                                      ),
                                      const SizedBox(height: 2.0),
                                      Text(
                                        'Tap play to view, or change below',
                                        style: AppTypography.labelSmall.withColor(
                                          Colors.grey[600]!,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12.0),
                            const Divider(height: 1),
                            const SizedBox(height: 12.0),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _showVideoDialog(context, videoUrl),
                                    icon: const Icon(Icons.play_circle_outline, size: 18),
                                    label: const Text('Play Video'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColor.buttonbackgroundcolor,
                                      side: BorderSide(color: AppColor.buttonbackgroundcolor),
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10.0),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: onPickVideo,
                                    icon: const Icon(Icons.refresh_rounded, size: 18, color: Colors.white),
                                    label: const Text(
                                      'Change (30s)',
                                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColor.buttonbackgroundcolor,
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      )
                    : InkWell(
                        onTap: onPickVideo,
                        borderRadius: BorderRadius.circular(12.0),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 28.0, horizontal: 16.0),
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade100,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.videocam_outlined,
                                    size: 32,
                                    color: Colors.grey[700],
                                  ),
                                ),
                                const SizedBox(height: 10.0),
                                Text(
                                  'Record or Upload 30-Sec Intro Video',
                                  style: AppTypography.titleSmall.semiBold.withColor(
                                    Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 4.0),
                                Text(
                                  'Camera recording or Gallery (Max 30s)',
                                  style: AppTypography.labelSmall.withColor(
                                    Colors.grey[500]!,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
