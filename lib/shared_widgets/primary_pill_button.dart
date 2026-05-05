import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:sizer/sizer.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

/// PrimaryPillButton - A shared pill-shaped button with optional animation and elevation.
///
/// This button uses the project's primary color and can optionally
/// show a pulse and shimmer animation.
class PrimaryPillButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final bool isAnimated;
  final bool hasElevation;
  final double? elevation;
  final double? minWidth;
  final double? height;
  final double borderRadius;
  final EdgeInsets? padding;
  final Color? backgroundColor;
  final TextStyle? textStyle;

  const PrimaryPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isAnimated = false,
    this.hasElevation = true,
    this.elevation,
    this.minWidth,
    this.height,
    this.borderRadius = 12.0,
    this.padding,
    this.backgroundColor,
    this.textStyle,
  });

  @override
  Widget build(BuildContext context) {
    // Responsive padding if not provided
    final defaultPadding = EdgeInsets.symmetric(
      horizontal: 4.w,
      vertical: 1.2.h,
    );

    Widget button = GestureDetector(
      onTap: onPressed,
      child: Container(
        constraints: BoxConstraints(
          minWidth: minWidth ?? 0,
          minHeight: height ?? 0,
        ),
        decoration: BoxDecoration(
          color: backgroundColor ?? AppColor.primary,
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow: hasElevation
              ? [
                  BoxShadow(
                    color: (backgroundColor ?? AppColor.primary).withValues(
                      alpha: 0.3,
                    ),
                    blurRadius: elevation ?? 8,
                    offset: Offset(0, (elevation ?? 8) / 2),
                  ),
                ]
              : null,
        ),
        padding: padding ?? defaultPadding,
        alignment: Alignment.center,
        child: Text(
          label,
          style:
              textStyle ??
              AppTypography.button.copyWith(
                color: AppColor.textOnPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 12.sp, // Ensuring responsive text size
              ),
        ),
      ),
    );

    if (isAnimated) {
      button = button
          .animate(onPlay: (controller) => controller.repeat(reverse: true))
          .shimmer(
            duration: 1500.ms,
            color: Colors.white.withValues(alpha: 0.4),
          )
          .scale(
            begin: const Offset(1.0, 1.0),
            end: const Offset(1.05, 1.05),
            duration: 800.ms,
            curve: Curves.easeInOut,
          );
    }

    return button;
  }
}
