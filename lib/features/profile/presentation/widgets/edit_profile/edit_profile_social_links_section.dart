import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/custom_textfield.dart';
import 'package:iconsax/iconsax.dart';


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
              size: 22.0,
            ),
            SizedBox(width: 8.0),
            Text(
              'Social Links & Privacy',
              style: AppTypography.titleSmall.medium.withColor(
                AppColor.headingtext,
              ),
            ),
          ],
        ),
        SizedBox(height: 16.0),
        CustomTextField(
          controller: linkedinController,
          label: 'LinkedIn URL',
          hint: 'https://linkedin.com/in/username',
          prefixIcon: const Icon(Icons.link),
        ),
        SizedBox(height: 16.0),
        CustomTextField(
          controller: facebookController,
          label: 'Facebook URL',
          hint: 'https://facebook.com/username',
          prefixIcon: const Icon(Icons.facebook),
        ),
        SizedBox(height: 16.0),
        CustomTextField(
          controller: instagramController,
          label: 'Instagram URL',
          hint: 'https://instagram.com/username',
          prefixIcon: const Icon(Iconsax.instagram),
        ),
        SizedBox(height: 16.0),
        CustomTextField(
          controller: twitterController,
          label: 'Twitter URL',
          hint: 'https://x.com/username',
          prefixIcon: const Icon(Iconsax.link),
        ),
        SizedBox(height: 16.0),
        CustomTextField(
          controller: youtubeController,
          label: 'YouTube Channel',
          hint: 'https://youtube.com/@username',
          prefixIcon: const Icon(Iconsax.video_circle),
        ),
        SizedBox(height: 16.0),
        CustomTextField(
          controller: websiteController,
          label: 'Website URL',
          hint: 'https://example.com',
          prefixIcon: const Icon(Iconsax.global),
        ),
        SizedBox(height: 24.0),
        _buildVisibilityDropdown(),
      ],
    );
  }

  Widget _buildVisibilityDropdown() {
    final options = [
      {'value': 'everyone', 'label': 'Everyone'},
      {'value': 'connected_only', 'label': 'Connected Only'},
      {'value': 'circle_only', 'label': 'Circle Only'},
      {'value': 'hidden', 'label': 'Hidden'},
    ];

    final String currentVisibility = (contactVisibility == 'connections')
        ? 'connected_only'
        : (contactVisibility ?? 'everyone');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Contact Visibility',
          style: AppTypography.body.medium.withColor(AppColor.headingtext),
        ),
        SizedBox(height: 8.0),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12.0),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(8.0),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: options.any((o) => o['value'] == currentVisibility)
                  ? currentVisibility
                  : 'everyone',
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
        SizedBox(height: 8.0),
        Text(
          'Controls who can see your contact information.',
          style: AppTypography.body.withSize(10.0).withColor(Colors.grey),
        ),
      ],
    );
  }
}

