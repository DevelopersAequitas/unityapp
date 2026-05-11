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
        if (profile.superpower != null && profile.superpower!.isNotEmpty)
          _buildTextSection(
            'Superpower',
            profile.superpower!,
            Icons.flash_on_outlined,
          ),

        if (profile.iCanHelpWith.isNotEmpty)
          _buildListSection(
            'I Can Help With',
            profile.iCanHelpWith,
            Icons.handshake_outlined,
          ),

        if (profile.iAmLookingFor.isNotEmpty)
          _buildListSection(
            'I Am Looking For',
            profile.iAmLookingFor,
            Icons.search_outlined,
          ),

        if (profile.businessType != null && profile.businessType!.isNotEmpty)
          _buildTextSection(
            'Business Details',
            '${profile.businessType} | ${profile.businessSubCategory ?? ''}\n${profile.companyType ?? ''} | Est: ${profile.yearOfEstablishment ?? ''}',
            Icons.business_center_outlined,
          ),

        if (profile.annualRevenueRange != null && profile.annualRevenueRange!.isNotEmpty)
          _buildTextSection(
            'Revenue & Size',
            'Revenue: ${profile.annualRevenueRange}\nEmployees: ${profile.numberOfEmployees ?? ''}',
            Icons.analytics_outlined,
          ),

        if (profile.industriesOfInterest.isNotEmpty)
          _buildListSection(
            'Industries of Interest',
            profile.industriesOfInterest,
            Icons.domain_outlined,
          ),

        if (profile.collaborationGoals.isNotEmpty)
          _buildListSection(
            'Collaboration Goals',
            profile.collaborationGoals,
            Icons.group_work_outlined,
          ),

        if (profile.willingToMentor || profile.openToCrossCityCollaboration || profile.openToSpeakingAtEvents)
          _buildListSection(
            'Preferences',
            [
              if (profile.willingToMentor) 'Willing to Mentor',
              if (profile.openToCrossCityCollaboration) 'Open to Cross-City Collaboration',
              if (profile.openToSpeakingAtEvents) 'Open to Speaking at Events',
            ],
            Icons.settings_suggest_outlined,
          ),
      ],
    );
  }

  Widget _buildTextSection(String title, String content, IconData icon) {
    return Padding(
      padding: EdgeInsets.only(bottom: scaleFor(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(title),
          SizedBox(height: scaleFor(12)),
          Row(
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
                  content,
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColor.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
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
