import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';

class HowToEarnCoinsScreen extends StatelessWidget {
  const HowToEarnCoinsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final rewards = [
      ('Testimonial', 5000),
      ('Referral', 3000),
      ('Referral signup', 1000),
      ('Requirement', 3000),
      ('Business deal', 10000),
      ('p2p meeting', 3000),
      ('Recommend peer', 1000),
      ('Register visitor', 1000),
      ('Attend circle meeting', 1000),
      ('Vyapaar jagat story', 2000),
      ('Host member spotlight', 1500),
      ('Bring speaker', 1500),
      ('Join circle', 1000),
      ('Renew membership', 2500),
      ('Invite visitor', 1000),
      ('New member addition', 5000),
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const SharedAppBar(
        titleText: 'Coin Guidelines',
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
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Image.asset(
                      'assets/coin.png',
                      width: 40,
                      height: 40,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'The Coin Reward System',
                    style: AppTypography.headingMedium.copyWith(
                      fontWeight: FontWeight.w900,
                      color: AppColor.textHeading,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Coins are rewards for being an active community builder. They reflect your engagement and contributions to the network.',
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
                      'ACTIVITY',
                      style: AppTypography.caption.copyWith(
                        fontWeight: FontWeight.w900,
                        color: AppColor.primary,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 120,
                    child: Text(
                      'EARN COINS',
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
                final reward = rewards[index];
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
                          reward.$1,
                          style: AppTypography.body.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColor.textHeading,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 90,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              NumberFormat.decimalPattern().format(reward.$2),
                              style: const TextStyle(
                                color: AppColor.primary,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'Inter',
                              ),
                            ),
                            const SizedBox(width: 6),
                            Image.asset(
                              'assets/coin.png',
                              width: 18,
                              height: 18,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }, childCount: rewards.length),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }
}
