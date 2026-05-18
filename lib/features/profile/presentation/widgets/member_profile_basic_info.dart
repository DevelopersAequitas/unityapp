import 'package:flutter/material.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/features/profile/presentation/widgets/profile_info_row.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/utils/scale_utils.dart';
import 'package:unity/widgets/expandable_text.dart';

class MemberProfileBasicInfo extends StatelessWidget {
  final ProfileEntity member;
  final String connectionStatus;

  const MemberProfileBasicInfo({
    super.key,
    required this.member,
    required this.connectionStatus,
  });

  @override
  Widget build(BuildContext context) {
    double scaleFor(double val) => ScaleUtils.scaleByHeight(context, val);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Name
        ProfileInfoRow(
          icon: Icons.person,
          value: member.fullName.toUpperCase(),
          showDivider: true,
        ),

        // Company
        if (member.companyName != null && member.companyName!.isNotEmpty)
          ProfileInfoRow(
            icon: Icons.business,
            value: member.companyName!,
            showDivider: true,
          ),

        // Designation
        if (member.designation != null && member.designation!.isNotEmpty)
          ProfileInfoRow(
            icon: Icons.work,
            value: member.designation!,
            showDivider: true,
          ),

        // Email
        if (member.email != null && member.email!.isNotEmpty)
          if (!member.emailPrivacy || connectionStatus == 'connected')
            ProfileInfoRow(
              icon: Icons.email,
              value: (connectionStatus == 'connected' && !member.emailPrivacy)
                  ? member.email!
                  : _maskEmail(member.email!),
              showDivider: true,
            ),

        // Phone
        if (member.phone != null && member.phone!.isNotEmpty)
          if (!member.phonePrivacy || connectionStatus == 'connected')
            ProfileInfoRow(
              icon: Icons.phone,
              value: (connectionStatus == 'connected' && !member.phonePrivacy)
                  ? member.phone!
                  : _maskPhone(member.phone!),
              showDivider: true,
            ),

        // City/Location
        if (member.location != null && member.location!.isNotEmpty)
          ProfileInfoRow(
            icon: Icons.location_on,
            value: member.location!,
            showDivider: true,
          ),

        // Business Type
        if (member.businessType != null && member.businessType!.isNotEmpty)
          ProfileInfoRow(
            icon: Icons.category,
            value: (member.businessSubCategory != null &&
                    member.businessSubCategory!.trim().isNotEmpty)
                ? '${member.businessType} (${member.businessSubCategory})'
                : member.businessType!,
            showDivider: true,
          ),

        // Superpower
        if (member.superpower != null && member.superpower!.isNotEmpty)
          ProfileInfoRow(
            icon: Icons.bolt,
            value: member.superpower!,
            showDivider: true,
          ),

        // GST Number (only for connected users or if public)
        if (member.gstNumber != null && member.gstNumber!.isNotEmpty)
          ProfileInfoRow(
            icon: Icons.receipt_long_outlined,
            value: member.gstNumber!,
            showDivider: true,
          ),

        // Revenue Range
        if (member.annualRevenueRange != null &&
            member.annualRevenueRange!.isNotEmpty)
          ProfileInfoRow(
            icon: Icons.payments_outlined,
            value: 'Revenue: ${member.annualRevenueRange}',
            showDivider: true,
          ),

        // Number of Employees
        if (member.numberOfEmployees != null &&
            member.numberOfEmployees!.isNotEmpty)
          ProfileInfoRow(
            icon: Icons.people_outline,
            value: '${member.numberOfEmployees} Employees',
            showDivider: true,
          ),

        // Bio
        if (member.bio.isNotEmpty) ...[
          SizedBox(height: scaleFor(12)),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: EdgeInsets.all(scaleFor(8)),
                decoration: BoxDecoration(
                  color: AppColor.primaryUltraLight,
                  borderRadius: BorderRadius.circular(scaleFor(8)),
                ),
                child: Icon(
                  Icons.description_outlined,
                  size: scaleFor(18),
                  color: AppColor.primary,
                ),
              ),
              SizedBox(width: scaleFor(16)),
              Expanded(
                child: ExpandableText(
                  member.bio,
                  expandedLines: 2,
                  style: AppTypography.body.withColor(Colors.black87),
                  scaleFactorForButton: 1.0,
                ),
              ),
            ],
          ),
        ],

        const SizedBox(height: 16),
        Divider(height: 1, thickness: 1, color: Colors.grey.shade300),
        const SizedBox(height: 16),
      ],
    );
  }

  String _maskEmail(String email) {
    if (email.isEmpty) return 'Private';
    final parts = email.split('@');
    if (parts.length != 2) return email;
    final name = parts[0];
    if (name.length <= 2) return '***@${parts[1]}';
    return '${name.substring(0, 2)}*****@${parts[1]}';
  }

  String _maskPhone(String phone) {
    if (phone.isEmpty || phone.length < 4) return 'Private';
    final firstTwo = phone.substring(0, 2);
    final lastTwo = phone.substring(phone.length - 2);
    return '$firstTwo******$lastTwo';
  }
}
