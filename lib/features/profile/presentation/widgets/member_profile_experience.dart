import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/theme/color/app_color.dart';

class MemberProfileExperience extends StatelessWidget {
  final ProfileEntity member;

  const MemberProfileExperience({
    super.key,
    required this.member,
  });

  @override
  Widget build(BuildContext context) {
    final double w = MediaQuery.sizeOf(context).width;
    double scaleFor(double val) => w >= 600 ? val * 1.15 : val;

    final hasYears = member.experienceYears != null;
    final hasRole = member.designation != null && member.designation!.isNotEmpty;
    final hasDob = member.dob != null;
    final hasAnniversary = member.anniversaryDate != null;
    final showGender = (AppEnvironment.product == Product.peers ||
            AppEnvironment.product == Product.greenpreneur) &&
        member.gender != null &&
        member.gender!.trim().isNotEmpty;
    final hasLanguage = member.preferredLanguage != null &&
        member.preferredLanguage!.trim().isNotEmpty;

    if (!hasYears &&
        !hasRole &&
        !hasDob &&
        !hasAnniversary &&
        !showGender &&
        !hasLanguage) {
      return const SizedBox.shrink();
    }

    String formatGender(String g) {
      if (g.isEmpty) return g;
      return g[0].toUpperCase() + g.substring(1).toLowerCase();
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
              'PROFESSIONAL & PERSONAL DETAILS',
              style: TextStyle(
                fontSize: scaleFor(10.5),
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: Colors.grey.shade500,
              ),
            ),
          ),

          // Details Card
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(scaleFor(12)),
              border: Border.all(color: AppColor.borderLight),
            ),
            child: Column(
              children: [
                // Experience Row
                if (hasYears)
                  _buildExpRow(
                    icon: Icons.work_history_outlined,
                    label: 'Experience',
                    value: '${member.experienceYears} Years',
                    subtitle: member.experienceSummary != null && member.experienceSummary!.isNotEmpty
                        ? ' · ${member.experienceSummary}'
                        : '',
                    iconColor: AppColor.primary,
                    iconBgColor: AppColor.primaryUltraLight,
                    scaleFor: scaleFor,
                  ),

                // Role Row
                if (hasRole)
                  _buildExpRow(
                    icon: Icons.trending_up,
                    label: 'Role',
                    value: member.designation!,
                    iconColor: const Color(0xFF6D44D6),
                    iconBgColor: const Color(0xFFEFEAFE),
                    scaleFor: scaleFor,
                  ),

                // Gender Row (Peers & Greenpreneur only)
                if (showGender)
                  _buildExpRow(
                    icon: Icons.person_outline_rounded,
                    label: 'Gender',
                    value: formatGender(member.gender!),
                    iconColor: const Color(0xFF00897B),
                    iconBgColor: const Color(0xFFE0F2F1),
                    scaleFor: scaleFor,
                  ),

                // Date of Birth Row
                if (hasDob)
                  _buildExpRow(
                    icon: Icons.cake_outlined,
                    label: 'Date of Birth',
                    value: DateFormat('dd MMM yyyy').format(member.dob!),
                    iconColor: const Color(0xFFE91E63),
                    iconBgColor: const Color(0xFFFCE4EC),
                    scaleFor: scaleFor,
                  ),

                // Anniversary Date Row
                if (hasAnniversary)
                  _buildExpRow(
                    icon: Icons.favorite_outline,
                    label: 'Anniversary Date',
                    value: DateFormat('dd MMM yyyy').format(member.anniversaryDate!),
                    iconColor: const Color(0xFFD32F2F),
                    iconBgColor: const Color(0xFFFFEBEE),
                    scaleFor: scaleFor,
                  ),

                // Preferred Language Row
                if (hasLanguage)
                  _buildExpRow(
                    icon: Icons.translate_rounded,
                    label: 'Preferred Language',
                    value: member.preferredLanguage!,
                    iconColor: const Color(0xFF3F51B5),
                    iconBgColor: const Color(0xFFE8EAF6),
                    scaleFor: scaleFor,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpRow({
    required IconData icon,
    required String label,
    required String value,
    String subtitle = '',
    required Color iconColor,
    required Color iconBgColor,
    required double Function(double) scaleFor,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: scaleFor(11), vertical: scaleFor(10)),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade200, width: 0.8),
        ),
      ),
      child: Row(
        children: [
          // Icon Left
          Container(
            width: scaleFor(36),
            height: scaleFor(36),
            decoration: BoxDecoration(
              color: iconBgColor,
              borderRadius: BorderRadius.circular(scaleFor(10)),
            ),
            child: Icon(icon, size: scaleFor(19), color: iconColor),
          ),
          SizedBox(width: scaleFor(12)),

          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    fontSize: scaleFor(10.5),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: Colors.grey.shade400,
                  ),
                ),
                SizedBox(height: scaleFor(2)),
                RichText(
                  text: TextSpan(
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: scaleFor(15),
                      fontWeight: FontWeight.w700,
                      color: Colors.grey.shade900,
                    ),
                    children: [
                      TextSpan(text: value),
                      if (subtitle.isNotEmpty)
                        TextSpan(
                          text: subtitle,
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontSize: scaleFor(11.5),
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade500,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
