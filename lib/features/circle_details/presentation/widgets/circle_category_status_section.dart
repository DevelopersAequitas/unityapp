import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../../domain/entities/circle_category_status_entity.dart';
import '../screens/circle_category_status_screen.dart';

class CircleCategoryStatusSection extends StatelessWidget {
  final String circleName;
  final String? circleId;
  final List<ClosedCategoryEntity> closedCategories;
  final List<OpenCategoryNodeEntity> openCategories;

  const CircleCategoryStatusSection({
    super.key,
    required this.circleName,
    this.circleId,
    required this.closedCategories,
    required this.openCategories,
  });

  int _getOpenLeafCount(List<OpenCategoryNodeEntity> nodes) {
    int count = 0;
    for (final node in nodes) {
      if (node.children.isEmpty) {
        if (!node.isClosed) {
          count++;
        }
      } else {
        count += _getOpenLeafCount(node.children);
      }
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    if (closedCategories.isEmpty &&
        openCategories.isEmpty &&
        (circleId == null || circleId!.isEmpty)) {
      return const SizedBox.shrink();
    }

    final openCount = _getOpenLeafCount(openCategories);
    final closedCount = closedCategories.length;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColor.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColor.cardBorder.withValues(alpha: 0.5),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => CircleCategoryStatusScreen(
                  circleName: circleName,
                  circleId: circleId,
                  closedCategories: closedCategories,
                  openCategories: openCategories,
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColor.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.category_outlined,
                    size: 22,
                    color: AppColor.primary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Category Status',
                        style: AppTypography.title.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColor.textHeading,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (openCount > 0 || closedCount > 0)
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '$openCount Open',
                                style: AppTypography.labelSmall.copyWith(
                                  color: Colors.green.shade700,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.red.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '$closedCount Closed',
                                style: AppTypography.labelSmall.copyWith(
                                  color: Colors.red.shade700,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        )
                      else
                        Text(
                          'View open & closed categories',
                          style: AppTypography.caption.copyWith(
                            color: AppColor.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 16,
                  color: AppColor.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
