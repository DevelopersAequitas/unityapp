import 'dart:io';
import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:iconsax/iconsax.dart';
import 'package:sizer/sizer.dart';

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
        SizedBox(height: 1.5.h),
        _buildCoverWidget(),
        SizedBox(height: 2.5.h),
        _buildSectionLabel('Profile Picture', Iconsax.user_square),
        SizedBox(height: 1.5.h),
        _buildProfileWidget(),
      ],
    );
  }

  Widget _buildSectionLabel(String label, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: AppColor.buttonbackgroundcolor, size: 18.sp),
        SizedBox(width: 2.w),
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
            borderRadius: BorderRadius.circular(1.5.h),
            border: Border.all(color: Colors.grey.shade300, width: 0.15.w),
          ),
          child: AspectRatio(
            aspectRatio: 16 / 4,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(1.4.h),
              child: _buildCoverImage(),
            ),
          ),
        ),
        Positioned(
          top: 1.5.h,
          right: 3.w,
          child: GestureDetector(
            onTap: isUploadingCover ? null : onPickCoverImage,
            child: Container(
              padding: EdgeInsets.all(1.2.h),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.6),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 0.25.w),
              ),
              child: isUploadingCover
                  ? _buildLoader()
                  : Icon(Iconsax.edit, size: 2.5.h, color: Colors.white),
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
      return Image.network(selectedDefaultCoverUrl!, fit: BoxFit.fitWidth);
    }
    if (coverPhotoUrl != null && coverPhotoUrl!.isNotEmpty) {
      return Image.network(coverPhotoUrl!, fit: BoxFit.fitWidth);
    }
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColor.primaryUltraLight, Colors.white.withValues(alpha: 0.5)],
        ),
      ),
      child: Icon(Iconsax.image, size: 6.h, color: Colors.grey.shade400),
    );
  }

  Widget _buildProfileWidget() {
    return Row(
      children: [
        Container(
          width: 12.h,
          height: 12.h,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColor.buttonbackgroundcolor, width: 0.25.w),
          ),
          child: ClipOval(child: _buildAvatarImage()),
        ),
        SizedBox(width: 4.w),
        ElevatedButton.icon(
          onPressed: isUploadingProfile ? null : onPickProfileImage,
          icon: Icon(Iconsax.camera, size: 18.sp, color: Colors.white),
          label: Text('Select Image', style: AppTypography.body.withColor(Colors.white)),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColor.buttonbackgroundcolor,
            padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.2.h),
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
      return Image.network(profilePhotoUrl!, fit: BoxFit.cover);
    }
    return Image.asset('assets/peersuser.png', fit: BoxFit.cover);
  }

  Widget _buildLoader() {
    return SizedBox(
      width: 2.5.h,
      height: 2.5.h,
      child: const CircularProgressIndicator(
        strokeWidth: 2,
        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
      ),
    );
  }
}
