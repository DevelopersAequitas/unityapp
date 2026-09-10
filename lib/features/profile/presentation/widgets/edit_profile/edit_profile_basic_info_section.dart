import 'package:flutter/material.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/custom_textfield.dart';
import 'package:iconsax/iconsax.dart';

import 'package:unity/widgets/city_search_bottom_sheet.dart';
import 'package:unity/widgets/phone_input_text_field.dart';

class EditProfileBasicInfoSection extends StatelessWidget {
  final TextEditingController firstNameController;
  final TextEditingController lastNameController;
  final TextEditingController? emailController;
  final TextEditingController companyNameController;
  final TextEditingController designationController;
  final TextEditingController aboutController;
  final TextEditingController cityController;
  final TextEditingController stateController;
  final TextEditingController countryController;
  final TextEditingController phoneController;
  final TextEditingController? languageController;
  final String initialPhoneCountryCode;
  final ValueChanged<String>? onPhoneCountryCodeChanged;
  final String? selectedGender;
  final Function(String)? onGenderChanged;

  const EditProfileBasicInfoSection({
    super.key,
    required this.firstNameController,
    required this.lastNameController,
    this.emailController,
    required this.companyNameController,
    required this.designationController,
    required this.aboutController,
    required this.cityController,
    required this.stateController,
    required this.countryController,
    required this.phoneController,
    this.languageController,
    this.initialPhoneCountryCode = '+91',
    this.onPhoneCountryCodeChanged,
    this.selectedGender,
    this.onGenderChanged,
  });

  @override
  Widget build(BuildContext context) {
    final showGender = AppEnvironment.product == Product.peers ||
        AppEnvironment.product == Product.greenpreneur;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CustomTextField(
          controller: firstNameController,
          label: 'First Name',
          hint: 'Enter your first name',
        ),
        const SizedBox(height: 16.0),
        CustomTextField(
          controller: lastNameController,
          label: 'Last Name',
          hint: 'Enter your last name',
        ),
        if (emailController != null) ...[
          const SizedBox(height: 16.0),
          CustomTextField(
            controller: emailController!,
            label: 'Email',
            hint: 'Enter your email',
            prefixIcon: const Icon(Iconsax.sms, size: 20),
            readOnly: true,
          ),
        ],
        const SizedBox(height: 16.0),
        PhoneInputTextField(
          controller: phoneController,
          label: 'Contact Number',
          hint: 'Enter your contact number',
          initialCountryCode: initialPhoneCountryCode,
          onCountryCodeChanged: onPhoneCountryCodeChanged,
        ),
        const SizedBox(height: 16.0),
        CustomTextField(
          controller: companyNameController,
          label: 'Company Name',
          hint: 'Enter your company name',
        ),
        const SizedBox(height: 16.0),
        CustomTextField(
          controller: designationController,
          label: 'Designation',
          hint: 'Enter your designation',
        ),
        const SizedBox(height: 16.0),
        CustomTextField(
          controller: aboutController,
          label: 'About',
          hint: 'Tell us about yourself...',
          maxLines: null,
          keyboardType: TextInputType.multiline,
        ),
        if (showGender) ...[
          const SizedBox(height: 24.0),
          _buildSectionLabel('Gender', Iconsax.profile_2user),
          const SizedBox(height: 12.0),
          _buildGenderOption('Male', 'male'),
          _buildGenderOption('Female', 'female'),
          _buildGenderOption('Other', 'other'),
        ],
        if (languageController != null) ...[
          const SizedBox(height: 16.0),
          CustomTextField(
            controller: languageController!,
            label: 'Preferred Language',
            hint: 'e.g. English, Hindi, Gujarati',
            prefixIcon: const Icon(Iconsax.language_square, size: 20),
          ),
        ],
        const SizedBox(height: 24.0),
        _buildSectionLabel('Location', Iconsax.location),
        const SizedBox(height: 12.0),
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
        const SizedBox(height: 16.0),
        Row(
          children: [
            Expanded(
              child: CustomTextField(
                controller: stateController,
                label: 'State',
                hint: 'State',
              ),
            ),
            const SizedBox(width: 12.0),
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
        const SizedBox(width: 8.0),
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

  Widget _buildGenderOption(String label, String value) {
    final isSelected = selectedGender?.toLowerCase() == value.toLowerCase();
    return GestureDetector(
      onTap: () {
        if (isSelected) {
          onGenderChanged?.call('');
        } else {
          onGenderChanged?.call(value);
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8.0),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected
                ? AppColor.buttonbackgroundcolor
                : Colors.grey.shade300,
            width: isSelected ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(10.0),
          color: isSelected
              ? AppColor.buttonbackgroundcolor.withValues(alpha: 0.05)
              : Colors.transparent,
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected ? AppColor.buttonbackgroundcolor : Colors.grey,
              size: 22.0,
            ),
            const SizedBox(width: 12.0),
            Expanded(
              child: Text(
                label,
                style: isSelected
                    ? AppTypography.body.bold
                    : AppTypography.body,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


