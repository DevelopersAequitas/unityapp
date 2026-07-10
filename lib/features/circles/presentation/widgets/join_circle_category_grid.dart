import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/models/notification_payload_models.dart';
import 'package:unity/widgets/shimmer_widget.dart';

class JoinCircleCategoryGrid extends StatelessWidget {
  final List<CircleCategoryModel> categories;
  final Map<String, String> categoryStatuses;
  final bool isLoading;
  final double Function(double) scaleFor;
  final double horizontalPadding;
  final double verticalPadding;
  final void Function(CircleCategoryModel) onCategoryTap;

  const JoinCircleCategoryGrid({
    super.key,
    required this.categories,
    required this.categoryStatuses,
    required this.isLoading,
    required this.scaleFor,
    required this.horizontalPadding,
    required this.verticalPadding,
    required this.onCategoryTap,
  });

  IconData _getIconData(String slug) {
    switch (slug.toLowerCase()) {
      case 'cpu':
        return Icons.memory_rounded;
      case 'tech':
      case 'technology':
        return Icons.computer_rounded;
      case 'money':
      case 'finance':
        return Icons.monetization_on_rounded;
      case 'retail':
        return Icons.shopping_bag_rounded;
      case 'health':
        return Icons.health_and_safety_rounded;
      case 'education':
        return Icons.school_rounded;
      default:
        return Icons.groups_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return _buildShimmerList();
    }

    if (categories.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding * 2),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.grid_view_rounded,
                size: scaleFor(56),
                color: AppColor.primary.withValues(alpha: 0.18),
              ),
              SizedBox(height: scaleFor(16)),
              Text(
                'No Categories Found',
                style: AppTypography.title.semiBold.withColor(AppColor.textHeading),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: scaleFor(8)),
              Text(
                'There are no categories available at the moment.',
                style: AppTypography.bodySmall.withColor(AppColor.textSecondary),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.only(
        left: scaleFor(16),
        right: scaleFor(16),
        top: scaleFor(8),
        bottom: verticalPadding + scaleFor(100),
      ),
      itemCount: categories.length,
      separatorBuilder: (context, index) => SizedBox(height: scaleFor(8)),
      itemBuilder: (context, index) {
        final category = categories[index];
        final categoryIcon = _getIconData(category.iconSlug);

        return Ink(
          decoration: BoxDecoration(
            color: AppColor.cardBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColor.cardBorder,
              width: 1,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => onCategoryTap(category),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: scaleFor(16.0),
                vertical: scaleFor(14.0),
              ),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(scaleFor(10.0)),
                    decoration: BoxDecoration(
                      color: AppColor.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      categoryIcon,
                      color: AppColor.primary,
                      size: scaleFor(22),
                    ),
                  ),
                  SizedBox(width: scaleFor(14.0)),
                  Expanded(
                    child: Text(
                      category.name,
                      style: AppTypography.titleSmall.copyWith(
                        color: AppColor.textHeading,
                        fontWeight: FontWeight.w600,
                        fontSize: scaleFor(14),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppColor.textSecondary.withValues(alpha: 0.5),
                    size: scaleFor(22),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildShimmerList() {
    return ListView.separated(
      padding: EdgeInsets.only(
        left: scaleFor(16),
        right: scaleFor(16),
        top: scaleFor(8),
      ),
      itemCount: 8,
      separatorBuilder: (context, index) => SizedBox(height: scaleFor(8)),
      itemBuilder: (context, index) {
        return Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: scaleFor(16.0),
            vertical: scaleFor(14.0),
          ),
          decoration: BoxDecoration(
            color: AppColor.cardBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColor.cardBorder, width: 1),
          ),
          child: Row(
            children: [
              ShimmerContainer(
                width: scaleFor(42),
                height: scaleFor(42),
                borderRadius: 21,
              ),
              SizedBox(width: scaleFor(14)),
              Expanded(
                child: ShimmerContainer(
                  width: scaleFor(150),
                  height: scaleFor(14),
                  borderRadius: 4,
                ),
              ),
              ShimmerContainer(
                width: scaleFor(20),
                height: scaleFor(20),
                borderRadius: 4,
              ),
            ],
          ),
        );
      },
    );
  }
}
