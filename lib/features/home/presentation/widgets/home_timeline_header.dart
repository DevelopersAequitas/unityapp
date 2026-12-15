import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';

class HomeTimelineHeader extends StatelessWidget {
  final String activeFilter;
  final VoidCallback? onFilterTap;
  final VoidCallback? onPreviewTap;

  const HomeTimelineHeader({
    super.key,
    this.activeFilter = 'All',
    this.onFilterTap,
    this.onPreviewTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Timeline',
            style: AppTypography.titleMedium.copyWith(
              color: primaryTextColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (onPreviewTap != null)
            TextButton.icon(
              onPressed: onPreviewTap,
              icon: const Icon(Icons.widgets_outlined, size: 18),
              label: const Text('Preview widgets'),
              style: TextButton.styleFrom(foregroundColor: AppColor.primaryBlue),
            ),
        ],
      ),
    );
  }
}
