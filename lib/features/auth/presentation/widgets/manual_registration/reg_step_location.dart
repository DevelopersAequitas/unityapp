import 'package:flutter/material.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/primary_pill_button.dart';

class RegStepLocation extends StatelessWidget {
  final TextEditingController locationController;
  final VoidCallback onNext;
  final VoidCallback? onSkip;
  final VoidCallback? onTapField;
  final bool isLoading;

  const RegStepLocation({
    super.key,
    required this.locationController,
    required this.onNext,
    this.onSkip,
    this.onTapField,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary;
    final textSecondary =
        isDark ? AppColor.darkTextSecondary : AppColor.lightTextSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Text(
          'Where are you based?',
          style: AppTypography.titleLarge.copyWith(
            color: textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Add your city or hometown to connect with nearby Peers and local Circles.',
          style: AppTypography.bodySmall.copyWith(
            color: textSecondary,
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: 24),
        if (onTapField != null)
          GestureDetector(
            onTap: isLoading ? null : onTapField,
            behavior: HitTestBehavior.opaque,
            child: AbsorbPointer(
              child: AppTextField(
                controller: locationController,
                hintText: 'Select your city',
                prefixIcon: const Icon(Icons.location_on_outlined, size: 20),
                suffixIcon:
                    const Icon(Icons.keyboard_arrow_down_rounded, size: 22),
              ),
            ),
          )
        else
          AppTextField(
            controller: locationController,
            hintText: 'City / Location',
            prefixIcon: const Icon(Icons.location_on_outlined, size: 20),
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => onNext(),
          ),
        const Spacer(),
        PrimaryPillButton(
          label: 'Next',
          isLoading: isLoading,
          onPressed: isLoading ? null : onNext,
          showArrow: true,
        ),
        if (onSkip != null) ...[
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: isLoading ? null : onSkip,
              child: Text(
                'Skip for now',
                style: AppTypography.bodySmall.copyWith(
                  color: textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
      ],
    );
  }
}
