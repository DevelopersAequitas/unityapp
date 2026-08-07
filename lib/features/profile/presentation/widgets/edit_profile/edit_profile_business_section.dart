import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/custom_textfield.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/auth/data/models/category_model.dart';

class EditProfileBusinessSection extends StatelessWidget {
  final TextEditingController businessTypeController;
  final TextEditingController businessSubCategoryController;
  final TextEditingController? otherSubCategoryNameController;
  final TextEditingController companyTypeController;
  final TextEditingController yearOfEstablishmentController;
  final TextEditingController annualRevenueRangeController;
  final TextEditingController numberOfEmployeesController;
  final TextEditingController gstNumberController;
  final TextEditingController businessWebsiteController;
  final TextEditingController businessAddressController;
  final TextEditingController businessPincodeController;
  final TextEditingController secondaryMobileController;

  // Selection configurations
  final CategoryModel? selectedMainCategory;
  final CategoryModel? selectedSubCategory;
  final bool isLoadingSubCategories;
  final VoidCallback onTapMainCategory;
  final VoidCallback onTapSubCategory;

  const EditProfileBusinessSection({
    super.key,
    required this.businessTypeController,
    required this.businessSubCategoryController,
    this.otherSubCategoryNameController,
    required this.companyTypeController,
    required this.yearOfEstablishmentController,
    required this.annualRevenueRangeController,
    required this.numberOfEmployeesController,
    required this.gstNumberController,
    required this.businessWebsiteController,
    required this.businessAddressController,
    required this.businessPincodeController,
    required this.secondaryMobileController,
    required this.selectedMainCategory,
    required this.selectedSubCategory,
    required this.isLoadingSubCategories,
    required this.onTapMainCategory,
    required this.onTapSubCategory,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Business Details', Iconsax.briefcase),
        SizedBox(height: 16.0),
        CustomTextField(
          controller: businessTypeController,
          label: 'Main Business Category',
          hint: 'Select Main Category',
          readOnly: true,
          onTap: onTapMainCategory,
          prefixIcon: const Icon(Iconsax.category, size: 20),
          suffixIcon: const Icon(Icons.arrow_drop_down, color: Colors.grey),
        ),
        SizedBox(height: 16.0),
        if ((selectedMainCategory != null &&
                (selectedMainCategory!.name.trim().toLowerCase() == 'other' ||
                    selectedMainCategory!.name.trim().toLowerCase() == 'others')) ||
            (businessTypeController.text.trim().toLowerCase() == 'other' ||
                businessTypeController.text.trim().toLowerCase() == 'others'))
          CustomTextField(
            controller: businessSubCategoryController,
            label: 'Sub Business Category',
            hint: 'Enter your sub business category',
            prefixIcon: const Icon(Iconsax.status_up, size: 20),
          )
        else ...[
          CustomTextField(
            controller: businessSubCategoryController,
            label: 'Sub Business Category',
            hint: selectedMainCategory == null
                ? 'Select Main Category first'
                : (isLoadingSubCategories
                      ? 'Loading...'
                      : 'Select Sub Business Category'),
            readOnly: true,
            enabled: selectedMainCategory != null && !isLoadingSubCategories,
            onTap: onTapSubCategory,
            prefixIcon: const Icon(Iconsax.status_up, size: 20),
            suffixIcon: const Icon(Icons.arrow_drop_down, color: Colors.grey),
          ),
          if (selectedSubCategory != null &&
              (selectedSubCategory!.name.trim().toLowerCase() == 'other' ||
                  selectedSubCategory!.name.trim().toLowerCase() == 'others' ||
                  selectedSubCategory!.id == -1)) ...[
            SizedBox(height: 16.0),
            CustomTextField(
              controller: otherSubCategoryNameController ?? businessSubCategoryController,
              label: 'Specify Other Sub Category Name',
              hint: 'e.g. Robotics & Automation',
              prefixIcon: const Icon(Iconsax.edit, size: 20),
            ),
          ],
        ],
        SizedBox(height: 16.0),
        CustomTextField(
          controller: companyTypeController,
          label: 'Company Name',
          hint: 'Enter company name with type',
          prefixIcon: const Icon(Iconsax.buildings, size: 20),
        ),
        SizedBox(height: 16.0),
        Row(
          children: [
            Expanded(
              child: CustomTextField(
                controller: yearOfEstablishmentController,
                label: 'Est. Year',
                hint: '2026',
                keyboardType: TextInputType.number,
                prefixIcon: const Icon(Iconsax.calendar_1, size: 20),
              ),
            ),
            SizedBox(width: 12.0),
            Expanded(
              child: CustomTextField(
                controller: numberOfEmployeesController,
                label: 'Employees',
                hint: '21-50',
                prefixIcon: const Icon(Iconsax.people, size: 20),
              ),
            ),
          ],
        ),
        SizedBox(height: 16.0),
        CustomTextField(
          controller: annualRevenueRangeController,
          label: 'Annual Revenue Range',
          hint: 'e.g. 25L - 1Cr',
          prefixIcon: const Icon(Iconsax.money_send, size: 20),
        ),
        SizedBox(height: 16.0),
        CustomTextField(
          controller: gstNumberController,
          label: 'GST Number',
          hint: 'Enter GST number',
          prefixIcon: const Icon(Iconsax.receipt_item, size: 20),
        ),
        SizedBox(height: 16.0),
        CustomTextField(
          controller: businessWebsiteController,
          label: 'Business Website',
          hint: 'https://example.com',
          prefixIcon: const Icon(Iconsax.global, size: 20),
        ),
        SizedBox(height: 16.0),
        CustomTextField(
          controller: businessAddressController,
          label: 'Business Address',
          hint: 'Enter full business address',
          maxLines: 2,
          prefixIcon: const Icon(Iconsax.location_add, size: 20),
        ),
        SizedBox(height: 16.0),
        CustomTextField(
          controller: businessPincodeController,
          label: 'Business Pincode',
          hint: 'Enter pincode',
          keyboardType: TextInputType.number,
          prefixIcon: const Icon(Iconsax.map_1, size: 20),
        ),
        SizedBox(height: 16.0),
        CustomTextField(
          controller: secondaryMobileController,
          label: 'Secondary Mobile',
          hint: 'Enter secondary contact number',
          keyboardType: TextInputType.phone,
          prefixIcon: const Icon(Iconsax.call, size: 20),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(8.0),
          decoration: BoxDecoration(
            color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8.0),
          ),
          child: Icon(icon, color: AppColor.buttonbackgroundcolor, size: 24.0),
        ),
        SizedBox(width: 12.0),
        Expanded(
          child: Text(
            title,
            style: AppTypography.titleSmall.bold.withColor(
              AppColor.headingtext,
            ),
          ),
        ),
      ],
    );
  }
}
