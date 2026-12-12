import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import '../theme/app_color.dart';
import '../theme/app_typography.dart';

class ImageSourcePickerSheet extends StatelessWidget {
  final String sheetTitle;
  final String sheetSubtitle;

  const ImageSourcePickerSheet({
    super.key,
    this.sheetTitle = 'Select Photo',
    this.sheetSubtitle = 'Choose a source to upload your photo',
  });

  static Future<XFile?> show(
    BuildContext context, {
    String sheetTitle = 'Select Photo',
    String sheetSubtitle = 'Choose a source to upload your photo',
    String cropperTitle = 'Crop Photo',
    CropAspectRatio? aspectRatio = const CropAspectRatio(ratioX: 1, ratioY: 1),
    CropStyle cropStyle = CropStyle.rectangle,
    CropAspectRatioPreset initAspectRatio = CropAspectRatioPreset.square,
    List<CropAspectRatioPreset> aspectRatioPresets = const [
      CropAspectRatioPreset.square,
    ],
    bool lockAspectRatio = true,
    int maxWidth = 1600,
    int maxHeight = 1600,
    ImageSource? source,
    void Function(Object error)? onError,
  }) async {
    final selectedSource =
        source ??
        await showModalBottomSheet<ImageSource>(
          context: context,
          backgroundColor: Colors.transparent,
          isScrollControlled: true,
          builder: (ctx) => ImageSourcePickerSheet(
            sheetTitle: sheetTitle,
            sheetSubtitle: sheetSubtitle,
          ),
        );

    if (selectedSource != null) {
      try {
        final picker = ImagePicker();
        final picked = await picker.pickImage(
          source: selectedSource,
          imageQuality: 90,
          maxWidth: maxWidth.toDouble(),
          maxHeight: maxHeight.toDouble(),
        );
        if (picked == null) return null;
        if (!context.mounted) return null;

        return await cropExistingImage(
          context,
          imagePath: picked.path,
          cropperTitle: cropperTitle,
          aspectRatio: aspectRatio,
          cropStyle: cropStyle,
          initAspectRatio: initAspectRatio,
          aspectRatioPresets: aspectRatioPresets,
          lockAspectRatio: lockAspectRatio,
          onError: onError,
        );
      } catch (error) {
        onError?.call(error);
        return null;
      }
    }
    return null;
  }

  /// Crop an existing image path directly with rotation and preset aspect ratios.
  static Future<XFile?> cropExistingImage(
    BuildContext context, {
    required String imagePath,
    String cropperTitle = 'Edit Photo',
    CropAspectRatio? aspectRatio,
    CropStyle cropStyle = CropStyle.rectangle,
    CropAspectRatioPreset initAspectRatio = CropAspectRatioPreset.original,
    List<CropAspectRatioPreset> aspectRatioPresets = const [
      CropAspectRatioPreset.original,
      CropAspectRatioPreset.square,
      CropAspectRatioPreset.ratio4x3,
      CropAspectRatioPreset.ratio16x9,
    ],
    bool lockAspectRatio = false,
    void Function(Object error)? onError,
  }) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    try {
      final cropped = await ImageCropper().cropImage(
        sourcePath: imagePath,
        compressQuality: 88,
        aspectRatio: aspectRatio,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: cropperTitle,
            toolbarColor: isDark ? AppColor.darkSurface : AppColor.primaryBlue,
            toolbarWidgetColor: Colors.white,
            activeControlsWidgetColor: AppColor.primaryBlue,
            initAspectRatio: initAspectRatio,
            lockAspectRatio: lockAspectRatio,
            cropStyle: cropStyle,
            hideBottomControls: false,
            aspectRatioPresets: aspectRatioPresets,
          ),
          IOSUiSettings(
            title: cropperTitle,
            doneButtonTitle: 'Done',
            cancelButtonTitle: 'Cancel',
            cropStyle: cropStyle,
            aspectRatioLockEnabled: lockAspectRatio,
            resetAspectRatioEnabled: !lockAspectRatio,
            aspectRatioPickerButtonHidden: lockAspectRatio,
            resetButtonHidden: false,
            rotateButtonsHidden: false,
            rotateClockwiseButtonHidden: false,
            aspectRatioPresets: aspectRatioPresets,
          ),
        ],
      );

      if (cropped != null) {
        return XFile(cropped.path);
      }
      return null;
    } catch (error) {
      onError?.call(error);
      return null;
    }
  }

  /// Profile Photo: Fixed 1:1 Square with Rotate
  static Future<XFile?> showProfilePhotoCropper(
    BuildContext context, {
    void Function(Object error)? onError,
  }) {
    return show(
      context,
      sheetTitle: 'Select Profile Photo',
      sheetSubtitle: 'Choose a source to upload your profile photo',
      cropperTitle: 'Crop Profile Photo (1:1 Square)',
      aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
      cropStyle: CropStyle.rectangle,
      initAspectRatio: CropAspectRatioPreset.square,
      aspectRatioPresets: const [CropAspectRatioPreset.square],
      lockAspectRatio: true,
      maxWidth: 1200,
      maxHeight: 1200,
      onError: onError,
    );
  }

  /// Cover Photo: Fixed 3:1 Banner with Rotate
  static Future<XFile?> showCoverPhotoCropper(
    BuildContext context, {
    ImageSource? source,
  }) {
    return show(
      context,
      source: source,
      sheetTitle: 'Select Cover Banner Photo',
      sheetSubtitle: 'Choose a source to upload your cover banner',
      cropperTitle: 'Crop Cover Photo (3:1 Banner)',
      aspectRatio: const CropAspectRatio(ratioX: 3, ratioY: 1),
      cropStyle: CropStyle.rectangle,
      initAspectRatio: CropAspectRatioPreset.ratio16x9,
      aspectRatioPresets: const [
        CropAspectRatioPreset.ratio5x4,
        CropAspectRatioPreset.original,
      ],
      lockAspectRatio: true,
      maxWidth: 1920,
      maxHeight: 1080,
    );
  }

  /// Testimonial Photo: Fixed 1:1 Square with Rotate
  static Future<XFile?> showTestimonialPhotoCropper(
    BuildContext context, {
    bool lockAspectRatio = true,
  }) {
    return show(
      context,
      sheetTitle: 'Select Testimonial Photo',
      sheetSubtitle: 'Choose a source to upload your testimonial photo',
      cropperTitle: 'Crop Testimonial Photo (1:1 Square)',
      aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
      cropStyle: CropStyle.rectangle,
      initAspectRatio: CropAspectRatioPreset.square,
      aspectRatioPresets: const [
        CropAspectRatioPreset.square,
        CropAspectRatioPreset.ratio4x3,
        CropAspectRatioPreset.original,
      ],
      lockAspectRatio: lockAspectRatio,
      maxWidth: 1400,
      maxHeight: 1400,
    );
  }

  /// P2P Meeting Photo: 4:3 or Flexible with Rotate
  static Future<XFile?> showMeetingPhotoCropper(
    BuildContext context, {
    bool lockAspectRatio = false,
  }) {
    return show(
      context,
      sheetTitle: 'Select Meeting Photo',
      sheetSubtitle: 'Choose a photo from camera or gallery for your meeting',
      cropperTitle: 'Crop Meeting Photo',
      aspectRatio: lockAspectRatio
          ? const CropAspectRatio(ratioX: 4, ratioY: 3)
          : null,
      cropStyle: CropStyle.rectangle,
      initAspectRatio: CropAspectRatioPreset.ratio4x3,
      aspectRatioPresets: const [
        CropAspectRatioPreset.ratio4x3,
        CropAspectRatioPreset.ratio16x9,
        CropAspectRatioPreset.square,
        CropAspectRatioPreset.original,
      ],
      lockAspectRatio: lockAspectRatio,
      maxWidth: 1600,
      maxHeight: 1600,
    );
  }

  /// Business Deals & Claims Photo: Flexible (not fixed) with Rotate
  static Future<XFile?> showBusinessDealPhotoCropper(
    BuildContext context, {
    String sheetTitle = 'Select Deal / Proof Photo',
    String sheetSubtitle = 'Choose a photo from camera or gallery',
    bool lockAspectRatio = false,
  }) {
    return show(
      context,
      sheetTitle: sheetTitle,
      sheetSubtitle: sheetSubtitle,
      cropperTitle: 'Edit Image',
      aspectRatio: lockAspectRatio
          ? const CropAspectRatio(ratioX: 16, ratioY: 9)
          : null,
      cropStyle: CropStyle.rectangle,
      initAspectRatio: CropAspectRatioPreset.original,
      aspectRatioPresets: const [
        CropAspectRatioPreset.original,
        CropAspectRatioPreset.square,
        CropAspectRatioPreset.ratio4x3,
        CropAspectRatioPreset.ratio16x9,
      ],
      lockAspectRatio: lockAspectRatio,
      maxWidth: 1920,
      maxHeight: 1920,
    );
  }

  /// General Flexible Photo (Not fixed): Free crop with Rotate
  static Future<XFile?> showFlexiblePhotoCropper(
    BuildContext context, {
    String sheetTitle = 'Select Photo',
    String sheetSubtitle = 'Choose a source to upload your photo',
    String cropperTitle = 'Edit Photo',
    void Function(Object error)? onError,
  }) {
    return show(
      context,
      sheetTitle: sheetTitle,
      sheetSubtitle: sheetSubtitle,
      cropperTitle: cropperTitle,
      aspectRatio: null,
      cropStyle: CropStyle.rectangle,
      initAspectRatio: CropAspectRatioPreset.original,
      aspectRatioPresets: const [
        CropAspectRatioPreset.original,
        CropAspectRatioPreset.square,
        CropAspectRatioPreset.ratio4x3,
        CropAspectRatioPreset.ratio16x9,
      ],
      lockAspectRatio: false,
      maxWidth: 1920,
      maxHeight: 1920,
      onError: onError,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColor.darkSurface : AppColor.lightSurface;
    final primaryTextColor = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final secondaryTextColor = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;

    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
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
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: secondaryTextColor.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                sheetTitle,
                style: AppTypography.titleMedium.copyWith(
                  color: primaryTextColor,
                  fontWeight: FontWeight.w500,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                sheetSubtitle,
                style: AppTypography.bodySmall.copyWith(
                  color: secondaryTextColor,
                ),
              ),
              const SizedBox(height: 20),
              _buildOptionTile(
                context: context,
                icon: Icons.camera_alt_outlined,
                title: 'Take Photo',
                subtitle: 'Use camera to take a new picture',
                source: ImageSource.camera,
                isDark: isDark,
              ),
              const SizedBox(height: 12),
              _buildOptionTile(
                context: context,
                icon: Icons.photo_library_outlined,
                title: 'Choose from Gallery',
                subtitle: 'Select an existing image from gallery',
                source: ImageSource.gallery,
                isDark: isDark,
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required ImageSource source,
    required bool isDark,
  }) {
    final primaryTextColor = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final secondaryTextColor = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).pop(source),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColor.primaryBlue.withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColor.primaryBlue.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColor.primaryBlue, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.titleMedium.copyWith(
                        color: primaryTextColor,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppTypography.bodySmall.copyWith(
                        color: secondaryTextColor,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: secondaryTextColor.withValues(alpha: 0.6),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
