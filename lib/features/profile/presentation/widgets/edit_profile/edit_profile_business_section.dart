import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/custom_textfield.dart';
import 'package:iconsax/iconsax.dart';
import 'package:sizer/sizer.dart';

class EditProfileBusinessSection extends StatelessWidget {
  final TextEditingController businessTypeController;
  final TextEditingController businessSubCategoryController;
  final TextEditingController companyTypeController;
  final TextEditingController yearOfEstablishmentController;
  final TextEditingController annualRevenueRangeController;
  final TextEditingController numberOfEmployeesController;
  final TextEditingController gstNumberController;
  final TextEditingController businessWebsiteController;
  final TextEditingController businessAddressController;
  final TextEditingController businessPincodeController;
  final TextEditingController secondaryMobileController;

  const EditProfileBusinessSection({
    super.key,
    required this.businessTypeController,
    required this.businessSubCategoryController,
    required this.companyTypeController,
    required this.yearOfEstablishmentController,
    required this.annualRevenueRangeController,
    required this.numberOfEmployeesController,
    required this.gstNumberController,
    required this.businessWebsiteController,
    required this.businessAddressController,
    required this.businessPincodeController,
    required this.secondaryMobileController,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Business Details', Iconsax.briefcase),
        SizedBox(height: 2.h),
        CustomTextField(
          controller: businessTypeController,
          label: 'Business Type',
          hint: 'e.g. IT Services, Manufacturing',
          prefixIcon: const Icon(Iconsax.category, size: 20),
        ),
        SizedBox(height: 2.h),
        CustomTextField(
          controller: businessSubCategoryController,
          label: 'Business Sub-Category',
          hint: 'e.g. Software Development',
          prefixIcon: const Icon(Iconsax.status_up, size: 20),
        ),
        SizedBox(height: 2.h),
        CustomTextField(
          controller: companyTypeController,
          label: 'Company Type',
          hint: 'e.g. Pvt Ltd, LLP, Partnership',
          prefixIcon: const Icon(Iconsax.buildings, size: 20),
        ),
        SizedBox(height: 2.h),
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
            SizedBox(width: 3.w),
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
        SizedBox(height: 2.h),
        CustomTextField(
          controller: annualRevenueRangeController,
          label: 'Annual Revenue Range',
          hint: 'e.g. 25L - 1Cr',
          prefixIcon: const Icon(Iconsax.money_send, size: 20),
        ),
        SizedBox(height: 2.h),
        CustomTextField(
          controller: gstNumberController,
          label: 'GST Number',
          hint: 'Enter GST number',
          prefixIcon: const Icon(Iconsax.receipt_item, size: 20),
        ),
        SizedBox(height: 2.h),
        CustomTextField(
          controller: businessWebsiteController,
          label: 'Business Website',
          hint: 'https://example.com',
          prefixIcon: const Icon(Iconsax.global, size: 20),
        ),
        SizedBox(height: 2.h),
        CustomTextField(
          controller: businessAddressController,
          label: 'Business Address',
          hint: 'Enter full business address',
          maxLines: 2,
          prefixIcon: const Icon(Iconsax.location_add, size: 20),
        ),
        SizedBox(height: 2.h),
        CustomTextField(
          controller: businessPincodeController,
          label: 'Business Pincode',
          hint: 'Enter pincode',
          keyboardType: TextInputType.number,
          prefixIcon: const Icon(Iconsax.map_1, size: 20),
        ),
        SizedBox(height: 2.h),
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
          padding: EdgeInsets.all(1.h),
          decoration: BoxDecoration(
            color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(1.h),
          ),
          child: Icon(icon, color: AppColor.buttonbackgroundcolor, size: 20.sp),
        ),
        SizedBox(width: 3.w),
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
