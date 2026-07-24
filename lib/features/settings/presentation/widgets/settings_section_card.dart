import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

/// Card container widget for grouped settings sections.
class SettingsSectionCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> children;

  const SettingsSectionCard({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColor.background,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(
          color: AppColor.dividerLight.withValues(alpha: 0.6),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8.0,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(0.0, 14.0, 16.0, 10.0),
            decoration: BoxDecoration(
              color: AppColor.primary.withValues(alpha: 0.03),
              border: Border(
                bottom: BorderSide(
                  color: AppColor.dividerLight.withValues(alpha: 0.5),
                  width: 0.8,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.toUpperCase(),
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColor.primary,
                    letterSpacing: 0.6,
                    fontSize: 14.0,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3.0),
                  Text(
                    subtitle!,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColor.textSecondary,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
          ..._buildDividedChildren(),
        ],
      ),
    );
  }

  List<Widget> _buildDividedChildren() {
    final List<Widget> items = [];
    for (int i = 0; i < children.length; i++) {
      items.add(children[i]);
      if (i < children.length - 1) {
        items.add(
          Divider(
            height: 1.0,
            thickness: 0.6,
            indent: 72.0,
            endIndent: 16.0,
            color: AppColor.dividerLight.withValues(alpha: 0.5),
          ),
        );
      }
    }
    return items;
  }
}
