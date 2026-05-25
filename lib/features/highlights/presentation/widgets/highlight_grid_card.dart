import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class HighlightGridCard extends StatelessWidget {
  final double Function(double) scaleFor;
  final double cellWidth;
  final int maxTitleLines;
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
    required this.cellWidth,
    this.maxTitleLines = 3,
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

    final iconBoxSize = (cellWidth * 0.52).clamp(scaleFor(40), scaleFor(56));
    final iconSize = iconBoxSize * (locked ? 0.42 : 0.52);
    final titleFontSize = (cellWidth * 0.115).clamp(10.0, scaleFor(12));
    final horizontalInset = scaleFor(2);
    final verticalInset = scaleFor(4);
    final gap = scaleFor(6);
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
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalInset,
              vertical: verticalInset,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: iconBoxSize,
                  height: iconBoxSize,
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
                    color: locked ? AppColor.textTertiary : Colors.white,
                    size: iconSize,
                  ),
                ),
                SizedBox(height: gap),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: AppTypography.labelMedium.copyWith(
                    fontWeight:
                        locked ? FontWeight.w400 : FontWeight.w600,
                    color: titleColor,
                    letterSpacing: -0.2,
                    fontSize: titleFontSize,
                    height: 1.25,
                  ),
                  maxLines: maxTitleLines,
                  overflow: TextOverflow.clip,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
