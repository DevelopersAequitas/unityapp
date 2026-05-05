import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';

class ProfileExtensiveInfo extends StatelessWidget {
  final ProfileEntity profile;
  final double Function(double) scaleFor;

  const ProfileExtensiveInfo({
    super.key,
    required this.profile,
    required this.scaleFor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (profile.goals.isNotEmpty)
          _buildListSection(
            'Future Goals',
            profile.goals,
            Icons.auto_awesome_outlined,
          ),

        if (profile.achievements.isNotEmpty)
          _buildListSection(
            'Achievements',
            profile.achievements,
            Icons.emoji_events_outlined,
          ),

        if (profile.awards.isNotEmpty)
          _buildListSection(
            'Awards Won',
            profile.awards,
            Icons.military_tech_outlined,
          ),

        if (profile.rewards.isNotEmpty)
          _buildListSection(
            'Rewards Earned',
            profile.rewards,
            Icons.redeem_outlined,
          ),
      ],
    );
  }

  Widget _buildListSection(String title, List<String> items, IconData icon) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(bottom: scaleFor(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(title),
          SizedBox(height: scaleFor(12)),
          ...items.map(
            (item) => Padding(
              padding: EdgeInsets.only(bottom: scaleFor(8)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    icon,
                    size: scaleFor(18),
                    color: AppColor.primary.withValues(alpha: 0.7),
                  ),
                  SizedBox(width: scaleFor(12)),
                  Expanded(
                    child: Text(
                      item,
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColor.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title.toUpperCase(),
      style: AppTypography.caption.copyWith(
        color: AppColor.textTertiary,
        letterSpacing: 1.2,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
