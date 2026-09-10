import 'package:flutter/material.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class ProfileViewsFilterChips extends StatelessWidget {
  final String selectedFilter;
  final int allCount;
  final int todayCount;
  final int thisWeekCount;
  final ValueChanged<String> onFilterSelected;

  const ProfileViewsFilterChips({
    super.key,
    required this.selectedFilter,
    required this.allCount,
    required this.todayCount,
    required this.thisWeekCount,
    required this.onFilterSelected,
  });

  @override
  Widget build(BuildContext context) {
    final filterOptions = [
      {
        'key': 'All',
        'label': AppConfigService.instance.translate('filter_all', 'All'),
        'count': allCount,
      },
      {
        'key': 'Today',
        'label': AppConfigService.instance.translate('filter_today', 'Today'),
        'count': todayCount,
      },
      {
        'key': 'This Week',
        'label': AppConfigService.instance.translate('filter_this_week', 'This Week'),
        'count': thisWeekCount,
      },
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filterOptions.map((opt) {
          final key = opt['key'] as String;
          final label = opt['label'] as String;
          final count = opt['count'] as int;
          final isSelected = selectedFilter.toLowerCase() == key.toLowerCase();

          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ChoiceChip(
              checkmarkColor: Colors.white,
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: AppTypography.caption.copyWith(
                      color: isSelected ? Colors.white : AppColor.textSecondary,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 6.0),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.25)
                          : AppColor.borderLight,
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                    child: Text(
                      '$count',
                      style: AppTypography.caption.copyWith(
                        color: isSelected ? Colors.white : AppColor.textSecondary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              selected: isSelected,
              selectedColor: AppColor.primary,
              backgroundColor: AppColor.cardBackground,
              elevation: 0,
              side: BorderSide(
                color: isSelected ? AppColor.primary : AppColor.borderLight,
                width: 1.0,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.0),
              ),
              onSelected: (selected) {
                if (selected) {
                  onFilterSelected(key);
                }
              },
            ),
          );
        }).toList(),
      ),
    );
  }
}
