import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class CategoryTile extends StatelessWidget {
  final String categoryName;
  final IconData icon;
  final Color fillColor;
  final bool isPending;
  final double Function(double) scaleFor;
  final VoidCallback onTap;

  const CategoryTile({
    super.key,
    required this.categoryName,
    required this.icon,
    required this.fillColor,
    required this.isPending,
    required this.scaleFor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final s = scaleFor;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(
          color: isPending
              ? AppColor.warning.withValues(alpha: 0.4)
              : const Color(0xFFF1F5F9),
          width: isPending ? 1.5 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: s(6), vertical: s(8)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisSize: MainAxisSize.max,
              children: [
                // Icon with optional pending badge overlay
                Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: s(46),
                      height: s(46),
                      decoration: BoxDecoration(
                        color: fillColor,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: fillColor.withValues(alpha: 0.25),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(icon, color: Colors.white, size: s(22)),
                    ),
                    if (isPending)
                      Positioned(
                        top: -3,
                        right: -3,
                        child: Container(
                          width: s(15),
                          height: s(15),
                          decoration: const BoxDecoration(
                            color: AppColor.warning,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.hourglass_top_rounded,
                            color: Colors.white,
                            size: s(9),
                          ),
                        ),
                      ),
                  ],
                ),
                SizedBox(height: s(6)),
                // Category name — wraps naturally, auto-scales to fit without truncation or overflow
                Builder(
                  builder: (context) {
                    final double computedFontSize;
                    if (categoryName.length > 35) {
                      computedFontSize = s(10);
                    } else if (categoryName.length > 22) {
                      computedFontSize = s(10);
                    } else {
                      computedFontSize = s(10.0);
                    }
                    return Text(
                      categoryName,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColor.textHeading,
                        fontWeight: FontWeight.w500,
                        fontSize: computedFontSize,
                        height: 1.15,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
