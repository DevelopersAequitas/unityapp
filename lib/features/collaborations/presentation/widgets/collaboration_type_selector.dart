import 'package:flutter/material.dart';
import 'package:unity/features/collaborations/domain/entities/collaboration_type.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class CollaborationTypeSelector extends StatelessWidget {
  final List<CollaborationType> options;
  final CollaborationType? selectedType;
  final ValueChanged<CollaborationType?> onChanged;

  const CollaborationTypeSelector({
    super.key,
    required this.options,
    this.selectedType,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Collaboration Type *',
          style: AppTypography.inputLabel.withColor(Colors.grey.shade700),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<CollaborationType>(
          isExpanded: true,
          initialValue: selectedType,
          hint: Text(
            'Select collaboration type',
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
          items: options
              .map(
                (opt) => DropdownMenuItem(
                  value: opt,
                  child: Text(
                    opt.label,
                    style: AppTypography.bodyMedium.withColor(Colors.black87),
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
          validator: (val) =>
              val == null ? 'Please select a collaboration type' : null,
        ),
      ],
    );
  }
}

