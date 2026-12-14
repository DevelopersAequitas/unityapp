import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import '../widgets/image_source_picker_sheet.dart';

/// Centralized common image picking and editing helper across the entire app.
/// Provides dedicated presets for every feature (fixed aspect ratios or flexible
/// not-fixed cropping, all with built-in rotate capabilities).
class AppImagePickerHelper {
  const AppImagePickerHelper._();

  /// Profile Photo: Fixed 1:1 Square with Rotate
  static Future<XFile?> pickProfilePhoto(
    BuildContext context, {
    void Function(Object error)? onError,
  }) {
    return ImageSourcePickerSheet.showProfilePhotoCropper(
      context,
      onError: onError,
    );
  }

  /// Cover Banner: Fixed 3:1 Banner with Rotate
  static Future<XFile?> pickCoverPhoto(
    BuildContext context, {
    ImageSource? source,
  }) {
    return ImageSourcePickerSheet.showCoverPhotoCropper(
      context,
      source: source,
    );
  }

  /// Testimonial Photo: Fixed 1:1 Square (or flexible) with Rotate
  static Future<XFile?> pickTestimonialPhoto(
    BuildContext context, {
    bool lockAspectRatio = true,
  }) {
    return ImageSourcePickerSheet.showTestimonialPhotoCropper(
      context,
      lockAspectRatio: lockAspectRatio,
    );
  }

  /// P2P Meeting Photo: 4:3 or Flexible (not fixed) with Rotate
  static Future<XFile?> pickMeetingPhoto(
    BuildContext context, {
    bool lockAspectRatio = false,
  }) {
    return ImageSourcePickerSheet.showMeetingPhotoCropper(
      context,
      lockAspectRatio: lockAspectRatio,
    );
  }

  /// Business Deals, Claims & Proof: Flexible (not fixed) with Rotate
  static Future<XFile?> pickBusinessDealPhoto(
    BuildContext context, {
    String sheetTitle = 'Select Deal / Proof Photo',
    String sheetSubtitle = 'Choose a photo from camera or gallery',
    bool lockAspectRatio = false,
  }) {
    return ImageSourcePickerSheet.showBusinessDealPhotoCropper(
      context,
      sheetTitle: sheetTitle,
      sheetSubtitle: sheetSubtitle,
      lockAspectRatio: lockAspectRatio,
    );
  }

  /// General Flexible Image (Free / Not fixed) with Rotate
  static Future<XFile?> pickFlexiblePhoto(
    BuildContext context, {
    String sheetTitle = 'Select Photo',
    String sheetSubtitle = 'Choose a source to upload your photo',
    String cropperTitle = 'Edit Photo',
    void Function(Object error)? onError,
  }) {
    return ImageSourcePickerSheet.showFlexiblePhotoCropper(
      context,
      sheetTitle: sheetTitle,
      sheetSubtitle: sheetSubtitle,
      cropperTitle: cropperTitle,
      onError: onError,
    );
  }

  /// Custom Pick & Crop with any ratio (fixed or flexible) and Rotate
  static Future<XFile?> pickCustomPhoto(
    BuildContext context, {
    String sheetTitle = 'Select Photo',
    String sheetSubtitle = 'Choose a source to upload your photo',
    String cropperTitle = 'Crop Photo',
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
  }) {
    return ImageSourcePickerSheet.show(
      context,
      sheetTitle: sheetTitle,
      sheetSubtitle: sheetSubtitle,
      cropperTitle: cropperTitle,
      aspectRatio: aspectRatio,
      cropStyle: cropStyle,
      initAspectRatio: initAspectRatio,
      aspectRatioPresets: aspectRatioPresets,
      lockAspectRatio: lockAspectRatio,
    );
  }

  /// Crop an already-picked image file directly with Rotate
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
  }) {
    return ImageSourcePickerSheet.cropExistingImage(
      context,
      imagePath: imagePath,
      cropperTitle: cropperTitle,
      aspectRatio: aspectRatio,
      cropStyle: cropStyle,
      initAspectRatio: initAspectRatio,
      aspectRatioPresets: aspectRatioPresets,
      lockAspectRatio: lockAspectRatio,
    );
  }
}
