import 'package:flutter/material.dart';
import 'package:unity/features/impact/presentation/screens/impact_leaderboard_screen.dart';
import 'package:unity/features/leaderboard/presentation/screens/leaderboard_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';

class HomeStatsCards extends StatelessWidget {
  final int livesImpacted;
  final int coins;

  const HomeStatsCards({
    super.key,
    required this.livesImpacted,
    required this.coins,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: _buildStatCard(
              context,
              isLeft: true,
              title: 'Lives Impacted',
              value: NumberFormat.decimalPattern('en_us').format(livesImpacted),
              icon: Icons.workspace_premium_rounded,
              color: AppColor.buttonbackgroundcolor,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ImpactLeaderboardScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildStatCard(
              context,
              isLeft: false,
              title: 'Coins Earned',
              value: NumberFormat.decimalPattern('en_us').format(coins),
              imagePath: 'assets/coin.png',
              color: AppColor.buttonbackgroundcolor,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const LeaderboardScreen(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required bool isLeft,
    required String title,
    required String value,
    IconData? icon,
    String? imagePath,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 0),
            spreadRadius: 1,
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        // color: imagePath != null
                        //     ? Colors.transparent
                        //     : color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: imagePath != null
                          ? Image.asset(imagePath, width: 32, height: 32)
                          : Icon(icon, color: color, size: 24),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColor.textSecondary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          value,
                          style: AppTypography.headingLarge.copyWith(
                            fontSize: 18,
                            color: AppColor.textHeading,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
