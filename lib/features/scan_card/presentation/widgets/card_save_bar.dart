import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';

/// The Save Contact button at the bottom of the review: large, and busy while
/// saving so it cannot be pressed twice.
class CardSaveBar extends StatelessWidget {
  final bool isSaving;
  final VoidCallback onPressed;

  const CardSaveBar({
    super.key,
    required this.isSaving,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: SizedBox(
          height: 56,
          child: FilledButton(
            onPressed: isSaving ? null : onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: p.accent,
              shape: const StadiumBorder(),
            ),
            child: isSaving
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColor.white,
                    ),
                  )
                : Text(
                    'Save Contact',
                    style: AppTypography.bodyLarge.copyWith(
                      color: AppColor.white,
                      fontSize: 18,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
