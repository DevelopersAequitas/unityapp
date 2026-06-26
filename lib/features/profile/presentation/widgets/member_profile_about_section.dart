import 'package:flutter/material.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/expandable_text.dart';

class MemberProfileAboutSection extends StatelessWidget {
  final ProfileEntity member;

  const MemberProfileAboutSection({
    super.key,
    required this.member,
  });

  @override
  Widget build(BuildContext context) {
    if (member.bio.trim().isEmpty) return const SizedBox.shrink();

    final double w = MediaQuery.sizeOf(context).width;
    double scaleFor(double val) => w >= 600 ? val * 1.15 : val;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: scaleFor(13), vertical: scaleFor(6)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          Padding(
            padding: EdgeInsets.only(bottom: scaleFor(6), left: scaleFor(3)),
            child: Text(
              'ABOUT',
              style: TextStyle(
                fontSize: scaleFor(10.5),
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: Colors.grey.shade500,
              ),
            ),
          ),
          // Bio Card
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(scaleFor(14)),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(scaleFor(12)),
              border: Border.all(color: AppColor.borderLight),
            ),
            child: ExpandableText(
              member.bio,
              expandedLines: 3,
              style: AppTypography.body.copyWith(
                fontSize: scaleFor(13.5),
                height: 1.55,
                color: Colors.grey.shade800,
                fontWeight: FontWeight.w500,
              ),
              scaleFactorForButton: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}
