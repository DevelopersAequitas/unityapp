import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/phone_input_text_field.dart';

class EntrepreneurPersonalInfoCard extends StatelessWidget {
  final TextEditingController fullNameController;
  final TextEditingController businessNameController;
  final TextEditingController emailController;
  final TextEditingController contactController;

  const EntrepreneurPersonalInfoCard({
    super.key,
    required this.fullNameController,
    required this.businessNameController,
    required this.emailController,
    required this.contactController,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColor.cardBackground,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.person_outline_rounded,
                  color: AppColor.primary, size: 22),
              const SizedBox(width: 8),
              Text(
                'Personal & Business Information',
                style: AppTypography.body.bold.withColor(AppColor.textHeading),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _input(
            controller: fullNameController,
            label: 'Full Name *',
            hint: 'Enter your full name',
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Full Name is required' : null,
          ),
          const SizedBox(height: 14),
          _input(
            controller: businessNameController,
            label: 'Business Name *',
            hint: 'Enter your company / business name',
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Business Name is required'
                : null,
          ),
          const SizedBox(height: 14),
          _input(
            controller: emailController,
            label: 'Email ID *',
            hint: 'Enter your email address',
            keyboardType: TextInputType.emailAddress,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Email is required';
              if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v.trim())) {
                return 'Enter a valid email address';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          Text(
            'Contact Number *',
            style: AppTypography.caption.semiBold
                .withColor(AppColor.textSecondary),
          ),
          const SizedBox(height: 6),
          PhoneInputTextField(
            controller: contactController,
            hint: 'Enter contact number',
          ),
        ],
      ),
    );
  }

  Widget _input({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.caption.semiBold
              .withColor(AppColor.textSecondary),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          validator: validator,
          style: AppTypography.body.withColor(AppColor.textHeading),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTypography.body.withColor(AppColor.textSecondary),
            filled: true,
            fillColor: AppColor.background,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: AppColor.borderLight),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: AppColor.borderLight),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: AppColor.primary, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}
