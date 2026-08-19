import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class LeadershipInfoBanner extends StatelessWidget {
  final int answeredCount;
  final int totalCount;
  final double progress;

  const LeadershipInfoBanner({
    super.key,
    required this.answeredCount,
    required this.totalCount,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColor.primary.withValues(alpha: 0.10),
            AppColor.primary.withValues(alpha: 0.04),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColor.primary.withValues(alpha: 0.30)),
      ),
      child: Row(
        children: [
          Icon(Icons.workspace_premium_rounded,
              color: AppColor.primary, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Leadership Certification',
                        style: AppTypography.body.semiBold
                            .withColor(AppColor.textHeading),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$answeredCount of $totalCount filled',
                      style: AppTypography.caption.semiBold
                          .withColor(AppColor.primary),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: AppColor.primary.withValues(alpha: 0.10),
                    valueColor: AlwaysStoppedAnimation<Color>(AppColor.primary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
