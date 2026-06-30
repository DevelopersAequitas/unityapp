import 'package:flutter/material.dart';
import 'package:unity/models/notification_payload_models.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class CircleCategoriesScreen extends StatelessWidget {
  final List<CircleCategoryModel> categories;

  const CircleCategoriesScreen({
    super.key,
    required this.categories,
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
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: const SharedAppBar(
        titleText: 'Explore Categories',
      ),
      body: categories.isEmpty
          ? Center(
              child: Text(
                'No categories available at the moment.',
                style: AppTypography.body,
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(16.0),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 16.0,
                mainAxisSpacing: 16.0,
                childAspectRatio: 1.1,
              ),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final category = categories[index];
                final categoryIcon = _getIconData(category.iconSlug);

                return Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16.0),
                    side: BorderSide(
                      color: AppColor.cardBorder,
                      width: 1,
                    ),
                  ),
                  color: AppColor.cardBackground,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16.0),
                    onTap: () {
                      // Navigate or filter circles by category (optional fallback)
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Selected category: ${category.name}'),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Icon
                          Container(
                            padding: const EdgeInsets.all(8.0),
                            decoration: BoxDecoration(
                              color: AppColor.primary.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              categoryIcon,
                              color: AppColor.primary,
                              size: 24,
                            ),
                          ),
                          const Spacer(),
                          // Name
                          Text(
                            category.name,
                            style: AppTypography.titleSmall.copyWith(
                              color: AppColor.textHeading,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          // Count
                          Text(
                            '${category.circlesCount} circles',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColor.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
