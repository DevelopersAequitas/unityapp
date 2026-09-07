import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'collaborations_constants.dart';

class BusinessStatusSection extends StatelessWidget {
  final String? selectedBusinessStage;
  final String? selectedYearsInOperation;
  final String? selectedUrgency;
  final ValueChanged<String?> onStageChanged;
  final ValueChanged<String?> onYearsChanged;
  final ValueChanged<String?> onUrgencyChanged;

  const BusinessStatusSection({
    super.key,
    this.selectedBusinessStage,
    this.selectedYearsInOperation,
    this.selectedUrgency,
    required this.onStageChanged,
    required this.onYearsChanged,
    required this.onUrgencyChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Business Stage *',
          style: AppTypography.inputLabel.withColor(Colors.grey.shade700),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: selectedBusinessStage,
          hint: Text(
            'Select business stage',
            style: AppTypography.inputHint.withColor(Colors.grey.shade400),
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFE2E8F0),
                width: 1.5,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColor.primary, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 1.5),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 2),
            ),
            suffixIcon: Icon(
              Icons.keyboard_arrow_down,
              color: Colors.grey.shade600,
            ),
          ),
          items: businessStageOptions
              .map(
                (opt) => DropdownMenuItem(
                  value: opt.value,
                  child: Text(
                    opt.label,
                    style: AppTypography.bodyMedium.withColor(Colors.black87),
                  ),
                ),
              )
              .toList(),
          onChanged: onStageChanged,
          validator: (val) => (val == null || val.isEmpty)
              ? 'Please select business stage'
              : null,
        ),
        const SizedBox(height: 16),
        Text(
          'Years in Operation *',
          style: AppTypography.inputLabel.withColor(Colors.grey.shade700),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: selectedYearsInOperation,
          hint: Text(
            'Select years in operation',
            style: AppTypography.inputHint.withColor(Colors.grey.shade400),
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFE2E8F0),
                width: 1.5,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColor.primary, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 1.5),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 2),
            ),
            suffixIcon: Icon(
              Icons.keyboard_arrow_down,
              color: Colors.grey.shade600,
            ),
          ),
          items: yearsInOperationOptions
              .map(
                (opt) => DropdownMenuItem(
                  value: opt.value,
                  child: Text(
                    opt.label,
                    style: AppTypography.bodyMedium.withColor(Colors.black87),
                  ),
                ),
              )
              .toList(),
          onChanged: onYearsChanged,
          validator: (val) => (val == null || val.isEmpty)
              ? 'Please select years in operation'
              : null,
        ),
        const SizedBox(height: 16),
        Text(
          'Urgency *',
          style: AppTypography.inputLabel.withColor(Colors.grey.shade700),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: selectedUrgency,
          hint: Text(
            'Select urgency level',
            style: AppTypography.inputHint.withColor(Colors.grey.shade400),
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFE2E8F0),
                width: 1.5,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColor.primary, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 1.5),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 2),
            ),
            suffixIcon: Icon(
              Icons.keyboard_arrow_down,
              color: Colors.grey.shade600,
            ),
          ),
          items: urgencyOptions
              .map(
                (opt) => DropdownMenuItem(
                  value: opt.value,
                  child: Text(
                    opt.label,
                    style: AppTypography.bodyMedium.withColor(Colors.black87),
                  ),
                ),
              )
              .toList(),
          onChanged: onUrgencyChanged,
          validator: (val) =>
              (val == null || val.isEmpty) ? 'Please select urgency' : null,
        ),
      ],
    );
  }
}

