import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

import 'package:unity/shared_widgets/shared_app_bar.dart';

/// Image Type Enum - Define different use cases for image editing
enum ImageEditType {
  profilePicture, // Square/circular profile picture
  coverPhoto, // Wide banner (16:5)
  post, // Social media post (1:1 or 4:5)
  chatMedia, // Chat media sharing (flexible)
  general, // General purpose (flexible)
}

/// ImageEditorScreen
///
/// A reusable, shared image editing and cropping screen that can be used
/// across the entire app for different image upload scenarios:
/// - Profile picture editing
/// - Cover photo cropping
/// - Post image preparation
/// - Chat media sharing
/// - General media uploads
///
/// Features:
/// - Fixed or flexible aspect ratios based on use case
/// - Auto-crop with specific dimensions
/// - Clean, minimal UI
/// - Platform-specific crop interfaces (Android, iOS)
class ImageEditorScreen extends StatefulWidget {
  final File imageFile;
  final ImageEditType editType;
  final String? title;
  final String? description;

  const ImageEditorScreen({
    super.key,
    required this.imageFile,
    required this.editType,
    this.title,
    this.description,
  });

  @override
  State<ImageEditorScreen> createState() => _ImageEditorScreenState();
}

class _ImageEditorScreenState extends State<ImageEditorScreen> {
  bool _isProcessing = false;

  /// Get aspect ratio based on image type
  CropAspectRatio? _getAspectRatio() {
    switch (widget.editType) {
      case ImageEditType.profilePicture:
        return const CropAspectRatio(ratioX: 1, ratioY: 1); // Square
      case ImageEditType.coverPhoto:
        return const CropAspectRatio(ratioX: 16, ratioY: 4); // Wide banner
      case ImageEditType.post:
        return const CropAspectRatio(ratioX: 4, ratioY: 5); // 4:5 Instagram portrait ratio
      case ImageEditType.chatMedia:
        return null; // Flexible, no fixed ratio
      case ImageEditType.general:
        return null; // Flexible, no fixed ratio
    }
  }

  /// Get title for the crop screen
  String _getTitle() {
    return widget.title ??
        switch (widget.editType) {
          ImageEditType.profilePicture => 'Edit Profile Picture',
          ImageEditType.coverPhoto => 'Crop Cover Photo',
          ImageEditType.post => 'Prepare Post Image',
          ImageEditType.chatMedia => 'Edit Media',
          ImageEditType.general => 'Edit Image',
        };
  }

  /// Determine if aspect ratio should be locked
  bool _shouldLockAspectRatio() {
    return widget.editType == ImageEditType.profilePicture ||
        widget.editType == ImageEditType.coverPhoto ||
        widget.editType == ImageEditType.post;
  }

  Future<void> _cropImage() async {
    setState(() {
      _isProcessing = true;
    });

    try {
      final aspectRatio = _getAspectRatio();
      final shouldLock = _shouldLockAspectRatio();

      final croppedFile = await ImageCropper().cropImage(
        sourcePath: widget.imageFile.path,
        compressFormat: ImageCompressFormat.jpg,
        compressQuality: 85,
        maxWidth: 1920,
        maxHeight: 1920,
        aspectRatio: aspectRatio,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: _getTitle(),
            toolbarColor: AppColor.buttonbackgroundcolor,
            toolbarWidgetColor: Colors.white,
            initAspectRatio: CropAspectRatioPreset.original,
            lockAspectRatio: shouldLock,
            hideBottomControls: shouldLock, // Hide if aspect ratio is fixed
            showCropGrid: true,
            cropGridColumnCount: 3,
            cropGridRowCount: 3,
            cropStyle: CropStyle.rectangle,
            aspectRatioPresets: [
              CropAspectRatioPreset.original,
              CropAspectRatioPreset.square,
              CropAspectRatioPreset.ratio3x2,
              CropAspectRatioPreset.ratio4x3,
              CropAspectRatioPreset.ratio16x9,
              // Portrait ratios
              CropAspectRatioPreset.ratio5x4,
              CropAspectRatioPreset.ratio7x5,
            ],
          ),
          IOSUiSettings(
            title: _getTitle(),
            doneButtonTitle: 'Done',
            cancelButtonTitle: 'Cancel',
            aspectRatioLockEnabled: shouldLock,
            aspectRatioPresets: const [
              CropAspectRatioPreset.original,
              CropAspectRatioPreset.square,
              CropAspectRatioPreset.ratio3x2,
              CropAspectRatioPreset.ratio4x3,
              CropAspectRatioPreset.ratio16x9,
              // Portrait ratios
              CropAspectRatioPreset.ratio5x4,
              CropAspectRatioPreset.ratio7x5,
            ],
            resetAspectRatioEnabled: !shouldLock,
            rotateClockwiseButtonHidden: false,
            rotateButtonsHidden: false,
            aspectRatioPickerButtonHidden: shouldLock,
          ),
        ],
      );

      if (mounted) {
        if (croppedFile != null) {
          /// Return the cropped file with edit type
          Navigator.pop(context, {
            'file': File(croppedFile.path),
            'type': widget.editType,
            'success': true,
          });
        } else {
          /// User cancelled the crop operation
          Navigator.pop(context, {'success': false, 'type': widget.editType});
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error cropping image: $e'),
            backgroundColor: Colors.red,
          ),
        );
        Navigator.pop(context, {
          'success': false,
          'type': widget.editType,
          'error': e.toString(),
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();

    /// Automatically start cropping process immediately for locked ratios
    /// Use WidgetsBinding for smoother integration with Flutter's lifecycle
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _cropImage();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: SharedAppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: _isProcessing
            ? null
            : IconButton(
                icon: Icon(Icons.arrow_back, color: Colors.black, size: 30.0),
                onPressed: () => Navigator.pop(context, {
                  'success': false,
                  'type': widget.editType,
                }),
              ),
        title: Text(
          _getTitle(),
          style: AppTypography.headingMedium.withColor(Colors.black),
        ),
        centerTitle: false,
      ),
      body: _isProcessing
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 50,
                    height: 50,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppColor.buttonbackgroundcolor,
                      ),
                    ),
                  ),
                  SizedBox(height: 16.0),
                  Text(
                    'Processing image...',
                    style: AppTypography.body.withColor(Colors.grey),
                  ),
                ],
              ),
            )
          : Container(
              color: Colors.grey.shade100,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.image, size: 80.0, color: Colors.grey.shade400),
                    SizedBox(height: 16.0),
                    Text(
                      'Opening Crop Tool...',
                      style: AppTypography.body.withColor(Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

