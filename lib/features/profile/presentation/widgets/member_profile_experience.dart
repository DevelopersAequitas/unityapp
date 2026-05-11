import 'package:flutter/material.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/utils/scale_utils.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/expandable_text.dart';

class MemberProfileExperience extends StatelessWidget {
  final ProfileEntity member;

  const MemberProfileExperience({
    super.key,
    required this.member,
  });

  @override
  Widget build(BuildContext context) {
    double scaleFor(double val) => ScaleUtils.scaleByHeight(context, val);
    
    final hasYears = member.experienceYears != null;
    final hasSummary = member.experienceSummary != null && member.experienceSummary!.isNotEmpty;

    if (!hasYears && !hasSummary) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Professional Experience',
          style: AppTypography.body.semiBold.withColor(Colors.grey.shade700),
        ),
        const SizedBox(height: 12),
        if (hasYears)
          _buildBulletRow(
            '${member.experienceYears} Years of Experience',
            Icons.history_edu_outlined,
            scaleFor,
          ),
        if (hasSummary)
          _buildBulletRow(
            member.experienceSummary!,
            Icons.info_outline,
            scaleFor,
            isExpandable: true,
          ),
        
        const SizedBox(height: 16),
        Divider(height: 1, thickness: 1, color: Colors.grey.shade300),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildBulletRow(
    String text,
    IconData icon,
    double Function(double) scaleFor, {
    bool isExpandable = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: scaleFor(8)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: scaleFor(16),
            color: AppColor.primary.withValues(alpha: 0.7),
          ),
          SizedBox(width: scaleFor(12)),
          Expanded(
            child: isExpandable
                ? ExpandableText(
                    text,
                    expandedLines: 2,
                    style: AppTypography.body.withColor(Colors.black87),
                    scaleFactorForButton: 1.0,
                  )
                : Text(
                    text,
                    style: AppTypography.body.withColor(Colors.black87),
                  ),
          ),
        ],
      ),
    );
  }
}
