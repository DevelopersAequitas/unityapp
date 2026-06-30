import 'package:flutter/material.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/theme/color/app_color.dart';

class MemberProfileExpertiseSection extends StatelessWidget {
  final ProfileEntity member;

  const MemberProfileExpertiseSection({
    super.key,
    required this.member,
  });

  @override
  Widget build(BuildContext context) {
    final double w = MediaQuery.sizeOf(context).width;
    double scaleFor(double val) => w >= 600 ? val * 1.15 : val;

    // Resolve skills/collaboration/interests list
    final List<String> skills = _resolveList(member.skills)..addAll(_resolveList(member.iCanHelpWith));
    final List<String> collaboration = _resolveList(member.collaborationGoals)..addAll(_resolveList(member.iAmLookingFor));
    final List<String> interests = _resolveList(member.interests)..addAll(_resolveList(member.industriesOfInterest));

    if (skills.isEmpty && collaboration.isEmpty && interests.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: scaleFor(13), vertical: scaleFor(6)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          Padding(
            padding: EdgeInsets.only(bottom: scaleFor(6), left: scaleFor(3)),
            child: Text(
              'EXPERTISE & COLLABORATION',
              style: TextStyle(
                fontSize: scaleFor(10.5),
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: Colors.grey.shade500,
              ),
            ),
          ),

          // Expertise Card
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(scaleFor(14)),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(scaleFor(12)),
              border: Border.all(color: AppColor.borderLight),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Skills
                if (skills.isNotEmpty) ...[
                  _buildSubGroupHeader('Skills', scaleFor),
                  SizedBox(height: scaleFor(8)),
                  _buildChipsRow(skills, isSkill: true, scaleFor: scaleFor, maxWidth: w - scaleFor(56)),
                ],

                // Open to Collaborate
                if (collaboration.isNotEmpty) ...[
                  if (skills.isNotEmpty) SizedBox(height: scaleFor(16)),
                  _buildSubGroupHeader('Open to Collaborate on', scaleFor),
                  SizedBox(height: scaleFor(8)),
                  _buildChipsRow(collaboration, isSkill: false, scaleFor: scaleFor, maxWidth: w - scaleFor(56)),
                ],

                // Interests
                if (interests.isNotEmpty) ...[
                  if (skills.isNotEmpty || collaboration.isNotEmpty) SizedBox(height: scaleFor(16)),
                  _buildSubGroupHeader('Interests', scaleFor),
                  SizedBox(height: scaleFor(8)),
                  _buildChipsRow(interests, isSkill: false, scaleFor: scaleFor, maxWidth: w - scaleFor(56)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubGroupHeader(String title, double Function(double) scaleFor) {
    return Text(
      title.toUpperCase(),
      style: TextStyle(
        fontSize: scaleFor(10.5),
        fontWeight: FontWeight.w800,
        letterSpacing: 1.0,
        color: Colors.grey.shade400,
      ),
    );
  }

  Widget _buildChipsRow(
    List<String> items, {
    required bool isSkill,
    required double Function(double) scaleFor,
    required double maxWidth,
  }) {
    return Wrap(
      spacing: scaleFor(7),
      runSpacing: scaleFor(7),
      children: items.map((item) {
        return Container(
          height: scaleFor(30),
          padding: EdgeInsets.symmetric(horizontal: scaleFor(12)),
          constraints: BoxConstraints(
            maxWidth: maxWidth,
          ),
          decoration: BoxDecoration(
            color: isSkill ? AppColor.primaryUltraLight : Colors.grey.shade50,
            borderRadius: BorderRadius.circular(scaleFor(100)),
            border: Border.all(
              color: isSkill ? AppColor.primary.withValues(alpha: 0.15) : Colors.grey.shade200,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isSkill) ...[
                Icon(
                  _getSkillIcon(item),
                  size: scaleFor(15),
                  color: AppColor.primary,
                ),
                SizedBox(width: scaleFor(6)),
              ],
              Flexible(
                child: Text(
                  item,
                  style: TextStyle(
                    fontSize: scaleFor(12),
                    fontWeight: FontWeight.w600,
                    color: isSkill ? AppColor.primary : Colors.grey.shade800,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  IconData _getSkillIcon(String skillName) {
    final lower = skillName.toLowerCase();
    if (lower.contains('design') || lower.contains('art') || lower.contains('decor')) {
      return Icons.chair_outlined;
    }
    if (lower.contains('arch') || lower.contains('plan') || lower.contains('space')) {
      return Icons.architecture_outlined;
    }
    if (lower.contains('manage') || lower.contains('lead') || lower.contains('director')) {
      return Icons.groups_outlined;
    }
    if (lower.contains('vendor') || lower.contains('source') || lower.contains('partner')) {
      return Icons.handshake_outlined;
    }
    return Icons.bolt_outlined;
  }

  List<String> _resolveList(List<String> rawItems) {
    final List<String> items = [];
    for (final item in rawItems) {
      final parts = item.split(',');
      items.addAll(parts.map((e) => e.trim()).where((s) => s.isNotEmpty));
    }
    return items.toSet().toList();
  }
}
