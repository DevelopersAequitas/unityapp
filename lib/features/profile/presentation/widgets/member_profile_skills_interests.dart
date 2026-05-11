import 'package:flutter/material.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/utils/scale_utils.dart';


class MemberProfileSkillsInterests extends StatelessWidget {
  final ProfileEntity member;

  const MemberProfileSkillsInterests({
    super.key,
    required this.member,
  });

  @override
  Widget build(BuildContext context) {
    double scaleFor(double val) => ScaleUtils.scaleByHeight(context, val);
    
    final hasSkills = member.skills.isNotEmpty;
    final hasInterests = member.interests.isNotEmpty;
    final hasKeywords = member.businessKeywords.isNotEmpty;
    final hasHelp = member.iCanHelpWith.isNotEmpty;
    final hasLookingFor = member.iAmLookingFor.isNotEmpty;
    final hasIndustries = member.industriesOfInterest.isNotEmpty;
    final hasGoals = member.collaborationGoals.isNotEmpty;

    if (!hasSkills && !hasInterests && !hasKeywords && !hasHelp && !hasLookingFor && !hasIndustries && !hasGoals) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Expertise & Collaboration',
          style: AppTypography.body.semiBold.withColor(Colors.grey.shade700),
        ),
        const SizedBox(height: 16),
        
        if (hasHelp) ...[
          _buildSubHeader('I Can Help With', scaleFor),
          const SizedBox(height: 12),
          _buildChipList(member.iCanHelpWith, AppColor.primary, scaleFor),
          const SizedBox(height: 20),
        ],

        if (hasLookingFor) ...[
          _buildSubHeader('I Am Looking For', scaleFor),
          const SizedBox(height: 12),
          _buildChipList(member.iAmLookingFor, Colors.deepOrange, scaleFor),
          const SizedBox(height: 20),
        ],

        if (hasIndustries) ...[
          _buildSubHeader('Industries of Interest', scaleFor),
          const SizedBox(height: 12),
          _buildChipList(member.industriesOfInterest, Colors.indigo, scaleFor),
          const SizedBox(height: 20),
        ],

        if (hasGoals) ...[
          _buildSubHeader('Collaboration Goals', scaleFor),
          const SizedBox(height: 12),
          _buildChipList(member.collaborationGoals, Colors.teal, scaleFor),
          const SizedBox(height: 20),
        ],

        if (hasKeywords) ...[
          _buildSubHeader('Business Keywords', scaleFor),
          const SizedBox(height: 12),
          _buildChipList(member.businessKeywords, AppColor.primary, scaleFor),
          const SizedBox(height: 20),
        ],

        if (hasSkills) ...[
          _buildSubHeader('Skills', scaleFor),
          const SizedBox(height: 12),
          _buildChipList(member.skills, AppColor.secondary, scaleFor),
          const SizedBox(height: 20),
        ],

        if (hasInterests) ...[
          _buildSubHeader('Interests', scaleFor),
          const SizedBox(height: 12),
          _buildChipList(member.interests, Colors.blue, scaleFor),
          const SizedBox(height: 20),
        ],
        
        Divider(height: 1, thickness: 1, color: Colors.grey.shade300),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildSubHeader(String title, double Function(double) scaleFor) {
    return Text(
      title.toUpperCase(),
      style: AppTypography.caption.bold.copyWith(
        color: Colors.grey.shade500,
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _buildChipList(List<String> rawItems, Color color, double Function(double) scaleFor) {
    final List<String> items = [];
    for (final item in rawItems) {
      final parts = item.split(',');
      items.addAll(parts.map((e) => e.trim()).where((s) => s.isNotEmpty));
    }
    final uniqueItems = items.toSet().toList();

    if (uniqueItems.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: scaleFor(8),
      runSpacing: scaleFor(10),
      children: uniqueItems.map((item) => Container(
        padding: EdgeInsets.symmetric(
          horizontal: scaleFor(10),
          vertical: scaleFor(6),
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(scaleFor(6)),
          border: Border.all(color: Colors.grey.shade300, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Text(
          item,
          style: AppTypography.caption.semiBold.copyWith(
            color: Colors.black87,
            fontSize: scaleFor(12),
          ),
        ),
      )).toList(),
    );
  }
}
