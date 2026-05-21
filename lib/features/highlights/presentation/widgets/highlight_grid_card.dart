import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class HighlightGridCard extends StatelessWidget {
  final double Function(double) scaleFor;
  final IconData icon;
  final String title;
  final List<Color> gradientColors;
  final VoidCallback onTap;
  final bool locked;
  final bool showRightDivider;
  final bool showBottomDivider;

  const HighlightGridCard({
    super.key,
    required this.scaleFor,
    required this.icon,
    required this.title,
    required this.gradientColors,
    required this.onTap,
    this.locked = false,
    this.showRightDivider = false,
    this.showBottomDivider = false,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColors = locked
        ? [
            AppColor.textTertiary.withValues(alpha: 0.15),
            AppColor.textTertiary.withValues(alpha: 0.25),
          ]
        : gradientColors;
    final effectiveIcon = locked ? Icons.lock : icon;
    final titleColor = locked ? AppColor.textSecondary : AppColor.textHeading;

    final radius = BorderRadius.circular(scaleFor(14));

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        splashColor: (locked ? AppColor.textTertiary : effectiveColors[0])
            .withValues(alpha: 0.1),
        highlightColor: (locked ? AppColor.textTertiary : effectiveColors[0])
            .withValues(alpha: 0.05),
        child: Opacity(
          opacity: locked ? 0.9 : 1.0,
          child: Container(
            decoration: const BoxDecoration(color: Colors.transparent),
            child: Stack(
              children: [
                // Bottom horizontal divider (centered, not touching edges)
                // if (showBottomDivider)
                //   Positioned(
                //     bottom: 0,
                //     left: scaleFor(30),
                //     right: scaleFor(30),
                //     child: Container(
                //       height: 2.0,
                //       decoration: BoxDecoration(
                //         color: AppColor.borderLight.withValues(alpha: 0.6),
                //         borderRadius: BorderRadius.circular(1),
                //       ),
                //     ),
                //   ),
                // // Right vertical divider (centered, not touching edges)
                // if (showRightDivider)
                //   Positioned(
                //     top: scaleFor(30),
                //     bottom: scaleFor(30),
                //     right: 0,
                //     child: Container(
                //       width: 2.0,
                //       decoration: BoxDecoration(
                //         color: AppColor.borderLight.withValues(alpha: 0.6),
                //         borderRadius: BorderRadius.circular(1),
                //       ),
                //     ),
                //   ),
                Center(
                  child: Padding(
                    padding: EdgeInsets.only(top: scaleFor(12)),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: scaleFor(56),
                          height: scaleFor(56),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: effectiveColors,
                            ),
                            borderRadius: BorderRadius.circular(scaleFor(8)),
                            border: locked
                                ? Border.all(
                                    color: AppColor.textTertiary.withValues(
                                      alpha: 0.2,
                                    ),
                                    width: 1,
                                  )
                                : null,
                          ),
                          child: Icon(
                            effectiveIcon,
                            color: locked
                                ? AppColor.textTertiary
                                : Colors.white,
                            size: scaleFor(locked ? 24 : 30),
                          ),
                        ),
                        SizedBox(height: scaleFor(8)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4.0),
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            softWrap: true,
                            style: AppTypography.labelMedium.copyWith(
                              fontWeight: locked
                                  ? FontWeight.w400
                                  : FontWeight.w600,
                              color: titleColor,
                              letterSpacing: -0.2,
                              fontSize: scaleFor(12),
                              height: 1.2,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
