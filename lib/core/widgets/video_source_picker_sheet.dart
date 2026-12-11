import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import '../theme/app_color.dart';
import '../theme/app_typography.dart';
import 'video_trimmer_sheet.dart';

class VideoSourcePickerSheet extends StatelessWidget {
  final int maxDurationSeconds;
  final String title;

  const VideoSourcePickerSheet({
    super.key,
    this.maxDurationSeconds = 60,
    this.title = 'Profile Introduction Video',
  });

  static Future<XFile?> show(
    BuildContext context, {
    int maxDurationSeconds = 60,
    String title = 'Profile Introduction Video',
  }) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => VideoSourcePickerSheet(
        maxDurationSeconds: maxDurationSeconds,
        title: title,
      ),
    );

    if (source != null) {
      try {
        final picker = ImagePicker();
        final picked = await picker.pickVideo(
          source: source,
          maxDuration: Duration(seconds: maxDurationSeconds),
        );

        if (picked == null) return null;

        Duration? duration;
        try {
          final videoFile = File(picked.path);
          final controller = VideoPlayerController.file(videoFile);
          await controller.initialize();
          duration = controller.value.duration;
          await controller.dispose();
        } catch (_) {
          // If decoder runs out of memory or fails on device, proceed with picked file
        }

        // If video exceeds maximum duration (e.g. > 60 seconds), show the trimmer screen
        if (duration != null && duration.inSeconds > (maxDurationSeconds + 1)) {
          if (context.mounted) {
            final trimmedFile = await VideoTrimmerSheet.show(
              context,
              videoFile: File(picked.path),
              maxDurationSeconds: maxDurationSeconds,
            );
            if (trimmedFile != null) {
              return XFile(trimmedFile.path);
            }
          }
          return null;
        }

        return picked;
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to process video: $e'),
              backgroundColor: AppColor.error,
            ),
          );
        }
        return null;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: const BoxDecoration(
        color: AppColor.lightSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        top: false,
        minimum: EdgeInsets.only(
          bottom: MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColor.lightBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: AppTypography.titleMedium.copyWith(
                fontWeight: FontWeight.w500,
                color: AppColor.lightTextPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Maximum duration: $maxDurationSeconds seconds',
              style: AppTypography.bodySmall.copyWith(
                color: AppColor.lightTextTertiary,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 16),
            _buildTile(
              context,
              Icons.videocam_outlined,
              'Record Video',
              'Record up to 60s using camera',
              ImageSource.camera,
            ),
            const SizedBox(height: 8),
            _buildTile(
              context,
              Icons.video_library_outlined,
              'Choose from Gallery',
              'Select & trim 60s from any video',
              ImageSource.gallery,
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildTile(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    ImageSource source,
  ) {
    return ListTile(
      onTap: () => Navigator.of(context).pop(source),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColor.lightBorder),
      ),
      tileColor: AppColor.lightSurfaceSubtle,
      leading: Icon(icon, color: AppColor.primaryBlue, size: 22),
      title: Text(
        title,
        style: AppTypography.bodySmall.copyWith(
          fontWeight: FontWeight.w500,
          color: AppColor.lightTextPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: AppTypography.bodySmall.copyWith(
          fontSize: 10.5,
          color: AppColor.lightTextTertiary,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        size: 18,
        color: AppColor.lightTextTertiary,
      ),
    );
  }
}
