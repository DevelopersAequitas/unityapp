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
  final TextEditingController websiteController;

  const EditProfileSocialLinksSection({
    super.key,
    required this.linkedinController,
    required this.facebookController,
    required this.instagramController,
    required this.websiteController,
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
              'Social Links',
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
          controller: websiteController,
          label: 'Website URL',
          hint: 'https://example.com',
          prefixIcon: const Icon(Iconsax.global),
        ),
      ],
    );
  }
}
