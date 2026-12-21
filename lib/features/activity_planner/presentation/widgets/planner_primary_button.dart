import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../utils/planner_palette.dart';

/// Flat pill CTA. One per screen, as the design standards require.
class PlannerPrimaryButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final VoidCallback? onPressed;

  const PlannerPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: FilledButton(
        onPressed: isLoading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: p.accent,
          disabledBackgroundColor: p.accent.withValues(alpha: 0.5),
          shape: const StadiumBorder(),
        ),
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColor.white,
                ),
              )
            : Text(
                label,
                style: AppTypography.bodyLarge.copyWith(
                  color: AppColor.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
      ),
    );
  }
}
