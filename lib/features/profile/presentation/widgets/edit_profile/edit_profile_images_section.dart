import 'dart:io';
import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/utils/media_url_utils.dart';


class EditProfileImagesSection extends StatelessWidget {
  final File? selectedProfileImage;
  final String? profilePhotoUrl;
  final File? selectedCoverImage;
  final String? coverPhotoUrl;
  final String? selectedDefaultCoverUrl;
  final bool isUploadingProfile;
  final bool isUploadingCover;
  final VoidCallback onPickProfileImage;
  final VoidCallback onPickCoverImage;

  const EditProfileImagesSection({
    super.key,
    this.selectedProfileImage,
    this.profilePhotoUrl,
    this.selectedCoverImage,
    this.coverPhotoUrl,
    this.selectedDefaultCoverUrl,
    required this.isUploadingProfile,
    required this.isUploadingCover,
    required this.onPickProfileImage,
    required this.onPickCoverImage,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionLabel('Cover Image', Iconsax.image),
        SizedBox(height: 12.0),
        _buildCoverWidget(),
        SizedBox(height: 20.0),
        _buildSectionLabel('Profile Picture', Iconsax.user_square),
        SizedBox(height: 12.0),
        _buildProfileWidget(),
      ],
    );
  }

  Widget _buildSectionLabel(String label, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: AppColor.buttonbackgroundcolor, size: 22.0),
        SizedBox(width: 8.0),
        Text(
          label,
          style: AppTypography.titleSmall.medium.withColor(AppColor.headingtext),
        ),
      ],
    );
  }

  Widget _buildCoverWidget() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: Colors.grey.shade300, width: 1.0),
          ),
          child: AspectRatio(
            aspectRatio: 16 / 4,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(11.0),
              child: _buildCoverImage(),
            ),
          ),
        ),
        Positioned(
          top: 12.0,
          right: 12.0,
          child: GestureDetector(
            onTap: isUploadingCover ? null : onPickCoverImage,
            child: Container(
              padding: EdgeInsets.all(10.0),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.6),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.0),
              ),
              child: isUploadingCover
                  ? _buildLoader()
                  : Icon(Iconsax.edit, size: 20.0, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCoverImage() {
    if (selectedCoverImage != null) {
      return Image.file(selectedCoverImage!, fit: BoxFit.fitWidth);
    }
    if (selectedDefaultCoverUrl != null) {
      return Image.network(MediaUrlUtils.resolveMediaUrl(selectedDefaultCoverUrl!), fit: BoxFit.fitWidth);
    }
    if (coverPhotoUrl != null && coverPhotoUrl!.isNotEmpty) {
      return Image.network(MediaUrlUtils.resolveMediaUrl(coverPhotoUrl!), fit: BoxFit.fitWidth);
    }
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColor.primaryUltraLight, Colors.white.withValues(alpha: 0.5)],
        ),
      ),
      child: Icon(Iconsax.image, size: 48.0, color: Colors.grey.shade400),
    );
  }

  Widget _buildProfileWidget() {
    return Row(
      children: [
        Container(
          width: 96.0,
          height: 96.0,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColor.buttonbackgroundcolor, width: 1.0),
          ),
          child: ClipOval(child: _buildAvatarImage()),
        ),
        SizedBox(width: 16.0),
        ElevatedButton.icon(
          onPressed: isUploadingProfile ? null : onPickProfileImage,
          icon: Icon(Iconsax.camera, size: 22.0, color: Colors.white),
          label: Text('Select Image', style: AppTypography.body.withColor(Colors.white)),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColor.buttonbackgroundcolor,
            padding: EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
          ),
        ),
      ],
    );
  }

  Widget _buildAvatarImage() {
    if (selectedProfileImage != null) {
      return Image.file(selectedProfileImage!, fit: BoxFit.cover);
    }
    if (profilePhotoUrl != null && profilePhotoUrl!.isNotEmpty) {
      return Image.network(MediaUrlUtils.resolveMediaUrl(profilePhotoUrl!), fit: BoxFit.cover);
    }
    return Container(
      color: Colors.grey[200],
      child: const Center(
        child: Icon(Iconsax.user, size: 60, color: Colors.grey),
      ),
    );
  }

  Widget _buildLoader() {
    return SizedBox(
      width: 20.0,
      height: 20.0,
      child: const CircularProgressIndicator(
        strokeWidth: 2,
        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
      ),
    );
  }
}

