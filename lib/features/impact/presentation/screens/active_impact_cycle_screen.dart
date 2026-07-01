import 'package:flutter/material.dart';
import 'package:unity/models/notification_payload_models.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class ActiveImpactCycleScreen extends StatelessWidget {
  final ActiveImpactCycleModel cycle;

  const ActiveImpactCycleScreen({
    super.key,
    required this.cycle,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: const SharedAppBar(
        titleText: 'Impact Cycle',
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cycle Header Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20.0),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColor.secondary, AppColor.secondaryLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16.0),
                boxShadow: [
                  BoxShadow(
                    color: AppColor.secondary.withValues(alpha: 0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10.0,
                      vertical: 4.0,
                    ),
                    decoration: BoxDecoration(
                      color: AppColor.success.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20.0),
                    ),
                    child: Text(
                      'ACTIVE CYCLE',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColor.success,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    cycle.cycleName,
                    style: AppTypography.headingLarge.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Timeframe: ${cycle.startDate} to ${cycle.endDate}',
                    style: AppTypography.bodySmall.copyWith(
                      color: Colors.white70,  
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // User Performance Stats
            Text(
              'Your Progress',
              style: AppTypography.title.copyWith(
                color: AppColor.textHeading,
              ),
            ),
            const SizedBox(height: 16),

            // Progress Circular Card
            Container(
              padding: const EdgeInsets.all(20.0),
              decoration: BoxDecoration(
                color: AppColor.cardBackground,
                borderRadius: BorderRadius.circular(16.0),
                border: Border.all(color: AppColor.cardBorder),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Marathon Progress',
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColor.textBody,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${cycle.userProgressPercentage.toInt()}%',
                        style: AppTypography.title.copyWith(
                          color: AppColor.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Progress Bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10.0),
                    child: LinearProgressIndicator(
                      value: cycle.userProgressPercentage / 100.0,
                      minHeight: 12,
                      backgroundColor: AppColor.backgroundDark,
                      valueColor: AlwaysStoppedAnimation<Color>(AppColor.primary),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatItem(
                        label: 'Points Earned',
                        value: '${cycle.userTotalPoints}',
                        icon: Icons.emoji_events_rounded,
                        color: AppColor.warning,
                      ),
                      _buildStatItem(
                        label: 'Target Points',
                        value: '${cycle.targetPoints}',
                        icon: Icons.flag_rounded,
                        color: AppColor.primary,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Leaderboard / Rank Card
            Container(
              padding: const EdgeInsets.all(20.0),
              decoration: BoxDecoration(
                color: AppColor.cardBackground,
                borderRadius: BorderRadius.circular(16.0),
                border: Border.all(color: AppColor.cardBorder),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12.0),
                    decoration: BoxDecoration(
                      color: AppColor.primaryUltraLight,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.trending_up_rounded,
                      color: AppColor.primary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Leaderboard Rank',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColor.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Rank #${cycle.rankInCycle}',
                          style: AppTypography.headingMedium.copyWith(
                            color: AppColor.textHeading,
                          ),
                        ),
                        if (cycle.badgeTier != null && cycle.badgeTier!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Tier: ${cycle.badgeTier}',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColor.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          style: AppTypography.headingMedium.copyWith(
            color: AppColor.textHeading,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTypography.bodySmall.copyWith(
            color: AppColor.textSecondary,
          ),
        ),
      ],
    );
  }
}
