import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../../domain/entities/circle_details_entity.dart';

class CircleAboutSection extends StatelessWidget {
  final CircleDetailsEntity circle;

  const CircleAboutSection({super.key, required this.circle});

  @override
  Widget build(BuildContext context) {
    final circleType = circle.type.isNotEmpty
        ? (circle.type[0].toUpperCase() +
              circle.type.substring(1).toLowerCase())
        : 'Community';
    final stageStr = circle.stage.isNotEmpty ? circle.stage : 'Established';
    final industryStr = circle.industryTag.isNotEmpty
        ? circle.industryTag
        : 'Global';
    final launchDateStr = circle.launchDate.isNotEmpty
        ? circle.launchDate
        : 'N/A';
    final rankingStr = circle.ranking.isNotEmpty
        ? (circle.rankingTitle.isNotEmpty
              ? '${circle.ranking} (${circle.rankingTitle})'
              : circle.ranking)
        : 'N/A';
    final locationStr = circle.cityState.isNotEmpty ? circle.cityState : 'N/A';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColor.cardBorder.withValues(alpha: 0.8),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Circle Overview',
            style: AppTypography.titleSmall.bold.copyWith(
              color: AppColor.textHeading,
            ),
          ),
          const SizedBox(height: 14),
          // Single row with Circle Type, Stage, and Launch Date
          Row(
            children: [
              Expanded(
                child: _OverviewBoxItem(
                  label: 'Circle Type',
                  value: circleType,
                ),
              ),

              const SizedBox(width: 8),
              Expanded(
                child: _OverviewBoxItem(
                  label: 'Launch Date',
                  value: launchDateStr,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Full-width rows for longer dynamic fields
          _OverviewRowItem(label: 'Industry', value: industryStr),
          _OverviewRowItem(label: 'Ranking', value: rankingStr),
          _OverviewRowItem(
            label: 'Location',
            value: locationStr,
            isLast: circle.categories.isEmpty,
          ),
          if (circle.categories.isNotEmpty)
            _OverviewRowItem(
              label: 'Categories',
              value: circle.categories.map((c) => c.name).join(', '),
              isLast: true,
            ),
        ],
      ),
    );
  }
}

class _OverviewBoxItem extends StatelessWidget {
  final String label;
  final String value;

  const _OverviewBoxItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColor.backgroundLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColor.cardBorder.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: AppColor.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: AppTypography.bodySmall.bold.copyWith(
              color: AppColor.textHeading,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewRowItem extends StatelessWidget {
  final String label;
  final String value;
  final bool isLast;

  const _OverviewRowItem({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: isLast ? 0 : 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColor.backgroundLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColor.cardBorder.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label: ',
            style: AppTypography.labelSmall.copyWith(
              color: AppColor.textSecondary,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.bodySmall.bold.copyWith(
                color: AppColor.textHeading,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
