import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../utils/planner_palette.dart';
import 'planner_text_inputs.dart';

/// A one-line "type and press done" field. It clears itself after each add,
/// because [resetKey] changes whenever the list it feeds changes.
class PlannerAddField extends StatelessWidget {
  final String hint;
  final Object resetKey;
  final ValueChanged<String> onSubmit;
  final TextInputType? keyboardType;

  const PlannerAddField({
    super.key,
    required this.hint,
    required this.resetKey,
    required this.onSubmit,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return TextField(
      key: ValueKey(resetKey),
      keyboardType: keyboardType,
      textInputAction: TextInputAction.done,
      textCapitalization: TextCapitalization.sentences,
      style: AppTypography.bodyMedium.copyWith(color: p.textPrimary),
      decoration: plannerInputDecoration(
        p,
        hint: hint,
      ).copyWith(prefixIcon: Icon(Icons.add, size: 20, color: p.accent)),
      onSubmitted: (v) {
        if (v.trim().isNotEmpty) onSubmit(v.trim());
      },
    );
  }
}
