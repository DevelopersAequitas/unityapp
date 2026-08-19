import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/custom_textfield.dart';
import 'package:iconsax/iconsax.dart';

import 'package:unity/widgets/city_search_bottom_sheet.dart';
import 'package:unity/widgets/phone_input_text_field.dart';

class EditProfileBasicInfoSection extends StatelessWidget {
  final TextEditingController firstNameController;
  final TextEditingController lastNameController;
  final TextEditingController companyNameController;
  final TextEditingController designationController;
  final TextEditingController aboutController;
  final TextEditingController cityController;
  final TextEditingController stateController;
  final TextEditingController countryController;
  final TextEditingController phoneController;
  final String initialPhoneCountryCode;
  final ValueChanged<String>? onPhoneCountryCodeChanged;
  final String? selectedGender;
  final Function(String)? onGenderChanged;

  const EditProfileBasicInfoSection({
    super.key,
    required this.firstNameController,
    required this.lastNameController,
    required this.companyNameController,
    required this.designationController,
    required this.aboutController,
    required this.cityController,
    required this.stateController,
    required this.countryController,
    required this.phoneController,
    this.initialPhoneCountryCode = '+91',
    this.onPhoneCountryCodeChanged,
    this.selectedGender,
    this.onGenderChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CustomTextField(
          controller: firstNameController,
          label: 'First Name',
          hint: 'Enter your first name',
        ),
        SizedBox(height: 16.0),
        CustomTextField(
          controller: lastNameController,
          label: 'Last Name',
          hint: 'Enter your last name',
        ),
        SizedBox(height: 16.0),
        PhoneInputTextField(
          controller: phoneController,
          label: 'Contact Number',
          hint: 'Enter your contact number',
          initialCountryCode: initialPhoneCountryCode,
          onCountryCodeChanged: onPhoneCountryCodeChanged,
        ),
        SizedBox(height: 16.0),
        CustomTextField(
          controller: companyNameController,
          label: 'Company Name',
          hint: 'Enter your company name',
        ),
        SizedBox(height: 16.0),
        CustomTextField(
          controller: designationController,
          label: 'Designation',
          hint: 'Enter your designation',
        ),
        SizedBox(height: 16.0),
        CustomTextField(
          controller: aboutController,
          label: 'About',
          hint: 'Tell us about yourself...',
          maxLines: null,
          keyboardType: TextInputType.multiline,
        ),
        // Gender selection commented out as requested
        // SizedBox(height: 24.0),
        // _buildSectionLabel('Gender', Iconsax.profile_2user),
        // SizedBox(height: 12.0),
        // _buildGenderOption('Male', 'male'),
        // _buildGenderOption('Female', 'female'),
        // _buildGenderOption('Other', 'other'),
        SizedBox(height: 24.0),
        _buildSectionLabel('Location', Iconsax.location),
        SizedBox(height: 12.0),
        CustomTextField(
          controller: cityController,
          label: 'City',
          hint: 'Select city...',
          prefixIcon: const Icon(Iconsax.location, size: 20),
          readOnly: true,
          onTap: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (context) => CitySearchBottomSheet(
                onCitySelected: (city, countryName) {
                  cityController.text = city.name;
                  stateController.text = city.stateCode;
                  countryController.text = countryName;
                },
              ),
            );
          },
        ),
        SizedBox(height: 16.0),
        Row(
          children: [
            Expanded(
              child: CustomTextField(
                controller: stateController,
                label: 'State',
                hint: 'State',
              ),
            ),
            SizedBox(width: 12.0),
            Expanded(
              child: CustomTextField(
                controller: countryController,
                label: 'Country',
                hint: 'Country',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSectionLabel(String label, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: AppColor.buttonbackgroundcolor, size: 22.0),
        SizedBox(width: 8.0),
        Expanded(
          child: Text(
            label,
            style: AppTypography.titleSmall.medium.withColor(
              AppColor.headingtext,
            ),
          ),
        ),
      ],
    );
  }

  // Widget _buildGenderOption(String label, String value) {
  //   final isSelected = selectedGender == value;
  //   return GestureDetector(
  //     onTap: () {
  //       if (isSelected) {
  //         onGenderChanged?.call('');
  //       } else {
  //         onGenderChanged?.call(value);
  //       }
  //     },
  //     child: Container(
  //       margin: EdgeInsets.only(bottom: 8.0),
  //       padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
  //       decoration: BoxDecoration(
  //         border: Border.all(
  //           color: isSelected
  //               ? AppColor.buttonbackgroundcolor
  //               : Colors.grey.shade300,
  //           width: isSelected ? 1.5 : 1,
  //         ),
  //         borderRadius: BorderRadius.circular(10.0),
  //         color: isSelected
  //             ? AppColor.buttonbackgroundcolor.withValues(alpha: 0.05)
  //             : Colors.transparent,
  //       ),
  //       child: Row(
  //         children: [
  //           Icon(
  //             isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
  //             color: isSelected ? AppColor.buttonbackgroundcolor : Colors.grey,
  //             size: 22.0,
  //           ),
  //           SizedBox(width: 12.0),
  //           Expanded(
  //             child: Text(
  //               label,
  //               style: isSelected
  //                   ? AppTypography.body.bold
  //                   : AppTypography.body,
  //             ),
  //           ),
  //         ],
  //       ),
  //     ),
  //   );
  // }
}

