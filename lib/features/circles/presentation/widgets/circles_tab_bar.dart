import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

import 'package:unity/services/app_config_service.dart';
import 'package:unity/core/constants/app_environment.dart';

class CirclesTabBar extends StatelessWidget {
  final TabController tabController;
  final double Function(double) scaleFor;
  final double horizontalPadding;

  const CirclesTabBar({
    super.key,
    required this.tabController,
    required this.scaleFor,
    required this.horizontalPadding,
  });

  @override
  Widget build(BuildContext context) {
    final bool isFem = AppEnvironment.product == Product.fampreneur;
    final String myCirclesLabel = AppConfigService.instance.translate(
      'my_circles',
      isFem ? 'My Chapters' : 'My Circles',
    );
    final String joinCircleLabel = AppConfigService.instance.translate(
      'join_circle',
      isFem ? 'Join a Chapter' : 'Join a Circle',
    );

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: scaleFor(12),
      ),
      child: Container(
        height: scaleFor(48),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            _buildSegmentedTab(0, myCirclesLabel),
            _buildSegmentedTab(1, joinCircleLabel),
          ],
        ),
      ),
    );
  }

  Widget _buildSegmentedTab(int index, String label) {
    final isSelected = tabController.index == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          tabController.animateTo(index);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            color: isSelected ? AppColor.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppColor.primary.withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : [],
          ),
          child: Center(
            child: Text(
              label,
              style: AppTypography.label.copyWith(
                color: isSelected ? Colors.white : const Color(0xFF64748B),
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                fontSize: 15,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
