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
      ('Business Deal', '5'),
      ('Referral', '1'),
      ('Testimonial', '5'),
      ('Mentorship', '1'),
      ('Joint Venture', '1'),
      ('Knowledge Sharing', '1'),
      ('Problem Solving', '1'),
      ('Vendor Connect', '1'),
      ('Funding Access', '1'),
      ('Visibility & PR', '1'),
      ('Emotional Support', '1'),
      ('Execution Support', '1'),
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
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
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
                    child: const Icon(
                      Iconsax.status_up,
                      color: AppColor.primary,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'The Impact System',
                    style: AppTypography.headingMedium.copyWith(
                      fontWeight: FontWeight.w900,
                      color: AppColor.textHeading,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Impact measures the positive difference you make in your peers\' lives. It reflects your commitment to supporting others through mentorship and guidance.',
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
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 12),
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
                      'IMPACT CATEGORY',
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
                      'POINTS',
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
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: Colors.grey.withValues(alpha: 0.1),
                        width: 1,
                      ),
                    ),
                  ),
                  child: Row(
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
                        child: Text(
                          impact.$1,
                          style: AppTypography.body.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColor.textHeading,
                          ),
                        ),
                      ),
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
                              style: const TextStyle(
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
