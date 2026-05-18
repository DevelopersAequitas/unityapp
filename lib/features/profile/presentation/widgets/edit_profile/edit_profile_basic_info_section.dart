import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/custom_textfield.dart';
import 'package:iconsax/iconsax.dart';
import 'package:sizer/sizer.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:country_state_city/country_state_city.dart' as csc;

class EditProfileBasicInfoSection extends StatelessWidget {
  final TextEditingController firstNameController;
  final TextEditingController lastNameController;
  final TextEditingController companyNameController;
  final TextEditingController designationController;
  final TextEditingController aboutController;
  final TextEditingController cityController;
  final TextEditingController stateController;
  final TextEditingController countryController;
  final String? selectedGender;
  final Function(String) onGenderChanged;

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
    this.selectedGender,
    required this.onGenderChanged,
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
        SizedBox(height: 2.h),
        CustomTextField(
          controller: lastNameController,
          label: 'Last Name',
          hint: 'Enter your last name',
        ),
        SizedBox(height: 2.h),
        CustomTextField(
          controller: companyNameController,
          label: 'Company Name',
          hint: 'Enter your company name',
        ),
        SizedBox(height: 2.h),
        CustomTextField(
          controller: designationController,
          label: 'Designation',
          hint: 'Enter your designation',
        ),
        SizedBox(height: 2.h),
        CustomTextField(
          controller: aboutController,
          label: 'About',
          hint: 'Tell us about yourself...',
          maxLines: null,
          keyboardType: TextInputType.multiline,
        ),
        SizedBox(height: 3.h),
        _buildSectionLabel('Gender', Iconsax.profile_2user),
        SizedBox(height: 1.5.h),
        _buildGenderOption('Male', 'male'),
        _buildGenderOption('Female', 'female'),
        _buildGenderOption('Other', 'other'),
        _buildSectionLabel('Location', Iconsax.location),
        SizedBox(height: 1.5.h),
        TypeAheadField<csc.City>(
          controller: cityController,
          suggestionsCallback: (search) async {
            if (search.length < 3) return [];

            final allCities = await csc.getAllCities();
            return allCities
                .where(
                  (city) =>
                      city.name.toLowerCase().startsWith(search.toLowerCase()),
                )
                .take(10)
                .toList();
          },
          autoFlipDirection: true,
          constraints: const BoxConstraints(maxHeight: 200),
          builder: (context, controller, focusNode) {
            return CustomTextField(
              controller: controller,
              focusNode: focusNode,
              label: 'City',
              hint: 'Search city...',
              prefixIcon: const Icon(Iconsax.location, size: 20),
              scrollPadding: const EdgeInsets.only(bottom: 220),
            );
          },
          itemBuilder: (context, city) {
            return ListTile(
              leading: const Icon(Iconsax.location, size: 16),
              title: Text(city.name, style: AppTypography.body.withSize(10.sp)),
              subtitle: Text(
                '${city.stateCode}, ${city.countryCode}',
                style: AppTypography.body.withSize(8.sp).withColor(Colors.grey),
              ),
              dense: true,
            );
          },
          onSelected: (city) {
            cityController.text = city.name;
            stateController.text = city.stateCode;
            countryController.text = city.countryCode;
          },
          debounceDuration: const Duration(milliseconds: 500),
          emptyBuilder: (context) => Padding(
            padding: EdgeInsets.all(1.5.h),
            child: Text(
              'No city found',
              style: AppTypography.body.withSize(9.sp).withColor(Colors.grey),
            ),
          ),
          decorationBuilder: (context, child) => Material(
            type: MaterialType.card,
            color: Colors.white,
            elevation: 4,
            borderRadius: BorderRadius.circular(1.2.h),
            child: child,
          ),
        ),
        SizedBox(height: 2.h),
        Row(
          children: [
            Expanded(
              child: CustomTextField(
                controller: stateController,
                label: 'State',
                hint: 'State',
              ),
            ),
            SizedBox(width: 3.w),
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
        Icon(icon, color: AppColor.buttonbackgroundcolor, size: 18.sp),
        SizedBox(width: 2.w),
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
    final isSelected = selectedGender == value;
    return GestureDetector(
      onTap: () => onGenderChanged(value),
      child: Container(
        margin: EdgeInsets.only(bottom: 1.h),
        padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.5.h),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected
                ? AppColor.buttonbackgroundcolor
                : Colors.grey.shade300,
            width: isSelected ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(1.2.h),
          color: isSelected
              ? AppColor.buttonbackgroundcolor.withValues(alpha: 0.05)
              : Colors.transparent,
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected ? AppColor.buttonbackgroundcolor : Colors.grey,
              size: 18.sp,
            ),
            SizedBox(width: 3.w),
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
