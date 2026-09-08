import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';

class HowToEarnImpactScreen extends StatelessWidget {
  const HowToEarnImpactScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final impacts = [
      (
        'Closed a business deal through Peers Global',
        '+5 Lives',
        'Business & Growth',
      ),
      ('Gave a qualified business referral', '+1 Life', 'Business & Growth'),
      ('Created a collaboration opportunity', '+1 Life', 'Business & Growth'),
      (
        'Connected two members for collaboration',
        '+1 Life',
        'Business & Growth',
      ),
      (
        'Received a testimonial or review from a peer',
        '+5 Lives',
        'Trust & Visibility',
      ),
      (
        'Guided someone with a clear solution to their problem',
        '+1 Life',
        'Guidance & Mentorship',
      ),
      (
        'Helped someone gain clarity on a challenge',
        '+1 Life',
        'Guidance & Mentorship',
      ),
      ('Mentored a struggling entrepreneur', '+1 Life', 'Guidance & Mentorship'),
      (
        'Supported someone through an important decision',
        '+1 Life',
        'Guidance & Mentorship',
      ),
      (
        'Motivated someone through a difficult period',
        '+1 Life',
        'Guidance & Mentorship',
      ),
      (
        'Helped someone overcome fear or self-doubt',
        '+1 Life',
        'Guidance & Mentorship',
      ),
      (
        'Brought a quality visitor to a circle meeting',
        '+1 Life',
        'Network & Community',
      ),
      (
        'Referred a new member who joins Peers Global',
        '+5 Lives',
        'Network & Community',
      ),
      (
        'Actively helped onboard a new member',
        '+1 Life',
        'Network & Community',
      ),
      (
        'Actively contributed to circle growth',
        '+1 Life',
        'Network & Community',
      ),
      (
        'Hosted or actively supported a meeting or event',
        '+1 Life',
        'Network & Community',
      ),
      (
        'Helped someone get a vendor or service they needed',
        '+1 Life',
        'Opportunity Creation',
      ),
      ('Helped someone hire or get hired', '+1 Life', 'Opportunity Creation'),
      ('Helped someone access funding', '+1 Life', 'Opportunity Creation'),
      (
        'Helped someone scale faster through your introduction',
        '+1 Life',
        'Opportunity Creation',
      ),
      (
        'Supported a social or community initiative',
        '+1 Life',
        'Social & Purpose',
      ),
      (
        'Helped create a job or business opportunity',
        '+1 Life',
        'Social & Purpose',
      ),
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const SharedAppBar(
        titleText: 'Impact Guidelines',
        backgroundColor: Colors.white,
      ),
      body: CustomScrollView(
        slivers: [
          // Educational Header Section
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              decoration: BoxDecoration(
                color: AppColor.primary.withValues(alpha: 0.05),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(32),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Iconsax.status_up,
                      color: AppColor.primary,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Your Life Impact Score',
                    style: AppTypography.headingMedium.copyWith(
                      fontWeight: FontWeight.w900,
                      color: AppColor.textHeading,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Study this. Know it. Start counting from today. Every action below earns you impact — tracked in the Unity App.',
                    style: AppTypography.body.copyWith(
                      color: AppColor.textSecondary,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),

          // Column Headers
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
              child: Row(
                children: [
                  SizedBox(
                    width: 35,
                    child: Text(
                      '#',
                      style: AppTypography.caption.copyWith(
                        fontWeight: FontWeight.w900,
                        color: AppColor.primary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'ACTION & CATEGORY',
                      style: AppTypography.caption.copyWith(
                        fontWeight: FontWeight.w900,
                        color: AppColor.primary,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 90,
                    child: Text(
                      'IMPACT',
                      style: AppTypography.caption.copyWith(
                        fontWeight: FontWeight.w900,
                        color: AppColor.primary,
                        letterSpacing: 1.2,
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // List section
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                final impact = impacts[index];
                return Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: Colors.grey.withValues(alpha: 0.12),
                        width: 1,
                      ),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 35,
                        child: Text(
                          '${index + 1}',
                          style: AppTypography.bodySmall.copyWith(
                            color: Colors.grey,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              impact.$1,
                              style: AppTypography.body.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColor.textHeading,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              impact.$3,
                              style: AppTypography.caption.copyWith(
                                color: Colors.grey[500],
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 90,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColor.primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              impact.$2,
                              style: TextStyle(
                                color: AppColor.primary,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'Inter',
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }, childCount: impacts.length),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }
}
