import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/utils/app_image_picker_helper.dart';
import '../../../../../core/widgets/pg_genie_status_banner.dart';
import '../../../../../core/widgets/pressable_scale.dart';
import '../../../../../core/widgets/primary_pill_button.dart';

class RegStepProfilePhoto extends StatelessWidget {
  final File? photoFile;
  final String? initialPhotoUrl;
  final ValueChanged<File?> onPhotoChanged;
  final VoidCallback? onRemovePhoto;
  final VoidCallback onNext;
  final VoidCallback? onSkip;
  final bool isLoading;
  final bool isVerifying;
  final String? errorText;
  final bool isMandatory;

  const RegStepProfilePhoto({
    super.key,
    required this.photoFile,
    this.initialPhotoUrl,
    required this.onPhotoChanged,
    this.onRemovePhoto,
    required this.onNext,
    this.onSkip,
    this.isLoading = false,
    this.isVerifying = false,
    this.errorText,
    this.isMandatory = true,
  });

  Future<void> _pickPhoto(BuildContext context) async {
    final picked = await AppImagePickerHelper.pickProfilePhoto(context);
    if (picked != null) {
      onPhotoChanged(File(picked.path));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary;
    final textSecondary =
        isDark ? AppColor.darkTextSecondary : AppColor.lightTextSecondary;
    final cleanRemoteUrl = initialPhotoUrl?.trim() ?? '';
    final hasRemotePhoto = photoFile == null && cleanRemoteUrl.isNotEmpty;
    final hasAnyPhoto = photoFile != null || hasRemotePhoto;

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 24),
                Text(
                  'Add a profile photo',
                  style: AppTypography.titleLarge.copyWith(
                    color: textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Help peers and community members recognize and connect with you easily.',
                  style: AppTypography.bodySmall.copyWith(
                    color: textSecondary,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 32),

        // Photo Picker Avatar
        Center(
          child: PressableScale(
            onPressed: isLoading ? null : () => _pickPhoto(context),
            child: Stack(
              children: [
                Container(
                  width: 124,
                  height: 124,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDark
                        ? AppColor.darkSurface
                        : const Color(0xFFF1F5F9),
                    border: Border.all(
                      color: AppColor.primaryBlue.withValues(alpha: 0.3),
                      width: 2.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColor.primaryBlue.withValues(alpha: 0.1),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: photoFile != null
                        ? Image.file(
                            photoFile!,
                            width: 124,
                            height: 124,
                            fit: BoxFit.cover,
                          )
                        : hasRemotePhoto
                            ? CachedNetworkImage(
                                imageUrl: cleanRemoteUrl,
                                width: 124,
                                height: 124,
                                fit: BoxFit.cover,
                                errorWidget: (_, _, _) => Icon(
                                  Icons.person_rounded,
                                  size: 64,
                                  color: isDark
                                      ? AppColor.darkTextSecondary
                                      : const Color(0xFF94A3B8),
                                ),
                              )
                            : Icon(
                                Icons.person_rounded,
                                size: 64,
                                color: isDark
                                    ? AppColor.darkTextSecondary
                                    : const Color(0xFF94A3B8),
                              ),
                  ),
                ),
                Positioned(
                  bottom: 2,
                  right: 2,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: AppColor.brandGradient,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isDark ? AppColor.darkSurface : Colors.white,
                        width: 2.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      hasAnyPhoto
                          ? Icons.edit_rounded
                          : Icons.camera_alt_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        Center(
          child: TextButton(
            onPressed: (isLoading || isVerifying) ? null : () => _pickPhoto(context),
            child: Text(
              isVerifying
                  ? 'PG Genie is verifying your photo...'
                  : hasAnyPhoto
                      ? 'Change photo'
                      : 'Choose from gallery or camera',
              style: AppTypography.bodySmall.copyWith(
                color: AppColor.primaryBlue,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
        if (isVerifying) ...[
          const SizedBox(height: 10),
          const PgGenieStatusBanner(
            message: 'PG Genie is verifying your photo...',
            isAnimating: true,
          ),
        ],
        if (errorText != null && errorText!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Center(
            child: Text(
              errorText!,
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(
                color: AppColor.primaryPink,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
        if (hasAnyPhoto && !isVerifying)
          Center(
            child: TextButton(
              onPressed: isLoading
                  ? null
                  : () {
                      onPhotoChanged(null);
                      onRemovePhoto?.call();
                    },
              child: Text(
                'Remove photo',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColor.primaryPink,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),

        const Spacer(),

        // Continue Button
        PrimaryPillButton(
          label: isVerifying
              ? 'PG Genie is verifying...'
              : isLoading
                  ? 'Saving...'
                  : 'Continue',
          onPressed: (isLoading || isVerifying || (isMandatory && !hasAnyPhoto))
              ? null
              : onNext,
          showArrow: !isLoading && !isVerifying,
        ),
        const SizedBox(height: 8),

        if (!isMandatory && onSkip != null) ...[
          Center(
            child: TextButton(
              onPressed: isLoading ? null : onSkip,
              child: Text(
                'Skip for now',
                style: AppTypography.bodySmall.copyWith(
                  color: textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 8),
      ],
            ),
          ),
        ),
      ),
    );
  }
}
