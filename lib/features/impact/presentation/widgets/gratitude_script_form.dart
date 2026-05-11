import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class GratitudeScriptForm extends StatelessWidget {
  final TextEditingController progressController;
  final TextEditingController goalController;
  final VoidCallback? onChanged;

  const GratitudeScriptForm({
    super.key,
    required this.progressController,
    required this.goalController,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildUnderlineTextField(
          controller: progressController,
          label: 'ONE WORD FOR MY MONTH',
          hint: 'Enter one word that describes your month...',
          onChanged: (_) => onChanged?.call(),
        ),
        const SizedBox(height: 32),
        _buildUnderlineTextField(
          controller: goalController,
          label: 'MY GOAL FOR NEXT MONTH',
          hint: 'What do you want to achieve next month?',
          onChanged: (_) => onChanged?.call(),
        ),
      ],
    );
  }

  Widget _buildUnderlineTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    ValueChanged<String>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.bodySmall.bold.copyWith(
            color: AppColor.primary.withValues(alpha: 0.8),
            letterSpacing: 1.2,
          ),
        ),
        TextField(
          controller: controller,
          maxLines: null,
          onChanged: onChanged,
          keyboardType: TextInputType.multiline,
          style: AppTypography.bodyLarge.copyWith(
            color: AppColor.textPrimary,
            height: 1.6,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTypography.bodyLarge.withColor(AppColor.textTertiary),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            border: const UnderlineInputBorder(
              borderSide: BorderSide(color: AppColor.borderLight, width: 0.8),
            ),
            enabledBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: AppColor.borderLight, width: 0.8),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: AppColor.primary, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}
