import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/utils/scale_utils.dart';

class ProfileInfoRow extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final bool showDivider;
  final VoidCallback? onTap;

  const ProfileInfoRow({
    super.key,
    required this.icon,
    required this.value,
    this.label = '',
    this.showDivider = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    double scaleFor(double val) => ScaleUtils.scaleByHeight(context, val);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(vertical: scaleFor(4)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: EdgeInsets.all(scaleFor(8)),
                  // decoration: BoxDecoration(
                  //   color: AppColor.primaryUltraLight,
                  //   borderRadius: BorderRadius.circular(scaleFor(8)),
                  // ),
                  child: Icon(
                    icon,
                    size: scaleFor(20),
                    color: AppColor.primary,
                  ),
                ),
                SizedBox(width: scaleFor(16)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (label.isNotEmpty)
                        Text(
                          label,
                          style: AppTypography.caption.withColor(Colors.grey),
                        ),
                      Text(
                        value,
                        style: AppTypography.body.medium.withColor(
                          Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (showDivider)
            Padding(
              padding: EdgeInsets.only(left: scaleFor(42), top: 4, bottom: 4),
              child: Divider(
                height: 1,
                thickness: 1,
                color: Colors.grey.shade100,
              ),
            ),
        ],
      ),
    );
  }
}
