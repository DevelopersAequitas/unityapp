import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/custom_textfield.dart';
import 'package:iconsax/iconsax.dart';
import 'package:sizer/sizer.dart';

class EditProfileSocialLinksSection extends StatelessWidget {
  final TextEditingController linkedinController;
  final TextEditingController facebookController;
  final TextEditingController instagramController;
  final TextEditingController twitterController;
  final TextEditingController youtubeController;
  final TextEditingController websiteController;
  final String? contactVisibility;
  final Function(String) onVisibilityChanged;

  const EditProfileSocialLinksSection({
    super.key,
    required this.linkedinController,
    required this.facebookController,
    required this.instagramController,
    required this.twitterController,
    required this.youtubeController,
    required this.websiteController,
    required this.contactVisibility,
    required this.onVisibilityChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Iconsax.link,
              color: AppColor.buttonbackgroundcolor,
              size: 18.sp,
            ),
            SizedBox(width: 2.w),
            Text(
              'Social Links & Privacy',
              style: AppTypography.titleSmall.medium.withColor(
                AppColor.headingtext,
              ),
            ),
          ],
        ),
        SizedBox(height: 2.h),
        CustomTextField(
          controller: linkedinController,
          label: 'LinkedIn URL',
          hint: 'https://linkedin.com/in/username',
          prefixIcon: const Icon(Icons.link),
        ),
        SizedBox(height: 2.h),
        CustomTextField(
          controller: facebookController,
          label: 'Facebook URL',
          hint: 'https://facebook.com/username',
          prefixIcon: const Icon(Icons.facebook),
        ),
        SizedBox(height: 2.h),
        CustomTextField(
          controller: instagramController,
          label: 'Instagram URL',
          hint: 'https://instagram.com/username',
          prefixIcon: const Icon(Iconsax.instagram),
        ),
        SizedBox(height: 2.h),
        CustomTextField(
          controller: twitterController,
          label: 'Twitter URL',
          hint: 'https://x.com/username',
          prefixIcon: const Icon(Iconsax.link),
        ),
        SizedBox(height: 2.h),
        CustomTextField(
          controller: youtubeController,
          label: 'YouTube Channel',
          hint: 'https://youtube.com/@username',
          prefixIcon: const Icon(Iconsax.video_circle),
        ),
        SizedBox(height: 2.h),
        CustomTextField(
          controller: websiteController,
          label: 'Website URL',
          hint: 'https://example.com',
          prefixIcon: const Icon(Iconsax.global),
        ),
        SizedBox(height: 3.h),
        _buildVisibilityDropdown(),
      ],
    );
  }

  Widget _buildVisibilityDropdown() {
    final options = [
      {'value': 'connections', 'label': 'Connections Only'},
      {'value': 'everyone', 'label': 'Everyone'},
      {'value': 'members', 'label': 'Members Only'},
      {'value': 'only_me', 'label': 'Only Me'},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Contact Visibility',
          style: AppTypography.body.medium.withColor(AppColor.headingtext),
        ),
        SizedBox(height: 1.h),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 3.w),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(1.h),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: options.any((o) => o['value'] == contactVisibility)
                  ? contactVisibility
                  : 'connections',
              isExpanded: true,
              items: options.map((option) {
                return DropdownMenuItem<String>(
                  value: option['value'],
                  child: Text(option['label']!, style: AppTypography.body),
                );
              }).toList(),
              onChanged: (v) {
                if (v != null) onVisibilityChanged(v);
              },
            ),
          ),
        ),
        SizedBox(height: 1.h),
        Text(
          'Controls who can see your contact information.',
          style: AppTypography.body.withSize(8.sp).withColor(Colors.grey),
        ),
      ],
    );
  }
}
