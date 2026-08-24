import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class ReferralCustomTabs extends StatelessWidget {
  final TabController tabController;
  final int givenCount;
  final int receivedCount;

  const ReferralCustomTabs({
    super.key,
    required this.tabController,
    required this.givenCount,
    required this.receivedCount,
  });

  Widget _buildTab(String label, int count, int index) {
    return GestureDetector(
      onTap: () => tabController.animateTo(index),
      child: AnimatedBuilder(
        animation: tabController,
        builder: (context, child) {
          final double value = tabController.animation?.value ?? tabController.index.toDouble();
          final double selectionValue = 1.0 - (value - index).abs().clamp(0.0, 1.0);
          final isSelected = selectionValue > 0.5;

          return Container(
            padding: const EdgeInsets.symmetric(vertical: 10.0),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: Color.lerp(
                    Colors.transparent,
                    AppColor.buttonbackgroundcolor,
                    selectionValue,
                  )!,
                  width: 1.0,
                ),
              ),
            ),
            child: Center(
              child: Text(
                '$label ($count)',
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: (isSelected ? AppTypography.tabLabelSelected : AppTypography.tabLabel).copyWith(
                  color: Color.lerp(
                    AppColor.textSecondary,
                    AppColor.buttonbackgroundcolor,
                    selectionValue,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 16.0),
      child: Row(
        children: [
          Expanded(child: _buildTab('Given', givenCount, 0)),
          const SizedBox(width: 8.0),
          Expanded(child: _buildTab('Received', receivedCount, 1)),
        ],
      ),
    );
  }
}
