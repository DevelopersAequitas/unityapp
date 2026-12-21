import 'package:flutter/material.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';

import 'package:flutter/services.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_text_inputs.dart';
import '../../../../../core/theme/app_typography.dart';

/// A numeric text field that reports a parsed value, or null when empty.
class PlannerGoalNumberField extends StatelessWidget {
  final double? initial;
  final String hint;
  final String? error;
  final ValueChanged<double?> onChanged;

  const PlannerGoalNumberField({
    super.key,
    required this.initial,
    required this.hint,
    required this.onChanged,
    this.error,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return TextFormField(
      initialValue: initial == null
          ? ''
          : (initial == initial!.roundToDouble()
                ? initial!.round().toString()
                : initial.toString()),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
      style: AppTypography.bodyMedium.copyWith(color: p.textPrimary),
      decoration: plannerInputDecoration(p, hint: hint, error: error),
      onChanged: (v) => onChanged(double.tryParse(v)),
    );
  }
}
