import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';

/// Resolves the planner's neutral colours for the current theme.
class PlannerPalette {
  final Color background;
  final Color surface;
  final Color subtle;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textDisabled;
  final Color accent;
  final Color danger;

  const PlannerPalette._({
    required this.background,
    required this.surface,
    required this.subtle,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textDisabled,
    required this.accent,
    required this.danger,
  });

  factory PlannerPalette.of(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return PlannerPalette._(
      background: dark ? AppColor.darkBackground : AppColor.lightScaffoldBg,
      surface: dark ? AppColor.darkSurface : AppColor.lightSurface,
      subtle: dark ? AppColor.darkSurfaceSubtle : AppColor.lightSurfaceSubtle,
      border: dark ? AppColor.darkBorder : AppColor.lightBorder,
      textPrimary: dark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary,
      textSecondary: dark
          ? AppColor.darkTextSecondary
          : AppColor.lightTextSecondary,
      textDisabled: dark
          ? AppColor.darkTextDisabled
          : AppColor.lightTextDisabled,
      accent: AppColor.primaryBlue,
      danger: AppColor.error,
    );
  }
}
