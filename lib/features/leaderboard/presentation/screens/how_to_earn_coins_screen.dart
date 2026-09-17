import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';

class HowToEarnCoinsScreen extends StatelessWidget {
  const HowToEarnCoinsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final communityRewards = [
      ('Business deal', 10000),
      ('Testimonial', 5000),
      ('New peer addition', 5000),
      ('Referral', 3000),
      ('Requirement', 3000),
      ('p2p meeting', 3000),
      ('Renew membership', 2500),
      ('Vyapaar jagat story', 2000),
      ('Host peer spotlight', 1500),
      ('Bring speaker', 1500),
      ('Referral signup', 1000),
      ('Recommend peer', 1000),
      ('Register visitor', 1000),
      ('Attend circle meeting', 1000),
      ('Join circle', 1000),
      ('Invite visitor', 1000),
    ];

    final impactRewards = [
      ('Mentorship', 2500),
      ('Knowledge Sharing', 2500),
      ('Vendor Connect', 2500),
      ('Visibility & PR', 2500),
      ('Execution Support', 2500),
      ('Joint Venture', 2500),
      ('Problem Solving', 2500),
      ('Funding Access', 2500),
      ('Emotional Support', 2500),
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
                    'Coins are rewards for being an active community builder. They reflect your engagement, impact, and contributions to the network.',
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

          // Section 1 Header: Nine Impact Activities
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'THE COMPLETE ACTIVITY AND COIN TABLE',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: AppColor.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.star_rounded, color: AppColor.primary, size: 22),
                      const SizedBox(width: 6),
                      Text(
                        'Nine Impact Activities',
                        style: AppTypography.headingMedium.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColor.textHeading,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildHeaderRow(),
                ],
              ),
            ),
          ),

          // Impact Activities List
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                final reward = impactRewards[index];
                return _buildRewardTile(
                  index: index,
                  title: reward.$1,
                  coins: reward.$2,
                  isImpact: true,
                );
              }, childCount: impactRewards.length),
            ),
          ),

          // Impact note banner
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFFEDD5)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('★', style: TextStyle(color: Color(0xFFEA580C), fontSize: 14)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Recorded under Add Impact in the Unity App. Approval required.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFFC2410C),
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Section 2 Header: Community Activities
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.people_alt_rounded, color: AppColor.primary, size: 20),
                      const SizedBox(width: 6),
                      Text(
                        'Community Activities',
                        style: AppTypography.headingMedium.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColor.textHeading,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildHeaderRow(),
                ],
              ),
            ),
          ),

          // Community Activities List
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                final reward = communityRewards[index];
                return _buildRewardTile(
                  index: index,
                  title: reward.$1,
                  coins: reward.$2,
                  isImpact: false,
                );
              }, childCount: communityRewards.length),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }

  static Widget _buildHeaderRow() {
    return Row(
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
    );
  }

  static Widget _buildRewardTile({
    required int index,
    required String title,
    required int coins,
    required bool isImpact,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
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
          if (isImpact) ...[
            const Text(
              '★ ',
              style: TextStyle(
                color: Color(0xFFEA580C),
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
          Expanded(
            child: Text(
              title,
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
                  NumberFormat.decimalPattern().format(coins),
                  style: TextStyle(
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
  }
}
