import 'dart:io';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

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

  @override
  Widget build(BuildContext context) {
    final hasVideo = introVideoId != null || selectedIntroVideo != null;

    return Container(
      width: double.infinity,
      // padding: EdgeInsets.all(2.h),
      // decoration: BoxDecoration(
      //   color: Colors.white,
      //   borderRadius: BorderRadius.circular(2.h),
      //   boxShadow: [
      //     BoxShadow(
      //       color: Colors.black.withValues(alpha: 0.05),
      //       blurRadius: 15,
      //       offset: const Offset(0, 5),
      //     ),
      //   ],
      // ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(1.h),
                // decoration: BoxDecoration(
                //   color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.1),
                //   shape: BoxShape.circle,
                // ),
                child: const Icon(
                  Icons.videocam_outlined,
                  color: AppColor.buttonbackgroundcolor,
                  size: 20,
                ),
              ),
              SizedBox(width: 3.w),
              Text(
                'Intro Video',
                style: AppTypography.titleSmall.bold.withColor(Colors.black87),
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
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          SizedBox(height: 1.5.h),
          Text(
            'Bring your profile to life with a short intro video (max 30s).',
            style: AppTypography.labelMedium.withColor(Colors.grey[600]!),
          ),
          SizedBox(height: 2.h),
          GestureDetector(
            onTap: isUploading ? null : onPickVideo,
            child: Container(
              height: 18.h,
              width: double.infinity,
              decoration: BoxDecoration(
                color: hasVideo
                    ? AppColor.buttonbackgroundcolor.withValues(alpha: 0.02)
                    : Colors.grey[50],
                borderRadius: BorderRadius.circular(1.5.h),
                border: Border.all(
                  color: hasVideo
                      ? AppColor.buttonbackgroundcolor.withValues(alpha: 0.3)
                      : Colors.grey[300]!,
                  width: 1,
                ),
              ),
              child: isUploading
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(
                            height: 30,
                            width: 30,
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              valueColor: AlwaysStoppedAnimation(
                                AppColor.buttonbackgroundcolor,
                              ),
                            ),
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            'Uploading video...',
                            style: AppTypography.labelSmall.withColor(
                              AppColor.buttonbackgroundcolor,
                            ),
                          ),
                        ],
                      ),
                    )
                  : hasVideo
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: EdgeInsets.all(1.5.h),
                            decoration: BoxDecoration(
                              color: AppColor.buttonbackgroundcolor.withValues(
                                alpha: 0.1,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.play_circle_fill,
                              size: 40,
                              color: AppColor.buttonbackgroundcolor,
                            ),
                          ),
                          SizedBox(height: 1.h),
                          Text(
                            'Video Ready',
                            style: AppTypography.labelMedium.bold.withColor(
                              AppColor.buttonbackgroundcolor,
                            ),
                          ),
                          Text(
                            'Click to change',
                            style: AppTypography.labelSmall.withColor(
                              Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    )
                  : Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.cloud_upload_outlined,
                            size: 40,
                            color: Colors.grey[400],
                          ),
                          SizedBox(height: 1.h),
                          Text(
                            'Tap to upload intro video',
                            style: AppTypography.labelMedium.medium.withColor(
                              Colors.grey[500]!,
                            ),
                          ),
                          SizedBox(height: 0.5.h),
                          Text(
                            'MP4, MOV up to 10MB',
                            style: AppTypography.labelSmall.withColor(
                              Colors.grey[400]!,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
