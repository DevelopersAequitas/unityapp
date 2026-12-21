import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';

/// A labelled field on the card form.
class CardTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboard;
  final TextCapitalization capitalization;
  final String? errorText;

  /// A quiet note under the field, such as "Please check".
  final String? helperText;
  final int maxLines;
  final ValueChanged<String>? onChanged;

  const CardTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboard,
    this.capitalization = TextCapitalization.none,
    this.errorText,
    this.helperText,
    this.maxLines = 1,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        textCapitalization: capitalization,
        maxLines: maxLines,
        onChanged: onChanged,
        style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
        decoration: InputDecoration(
          labelText: label,
          errorText: errorText,
          helperText: helperText,
          helperStyle: AppTypography.bodySmall.copyWith(color: p.accent),
          labelStyle: AppTypography.bodyMedium.copyWith(color: p.textSecondary),
          prefixIcon: Icon(icon, size: 20, color: p.accent),
          filled: true,
          fillColor: p.subtle,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}
