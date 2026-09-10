import 'package:flutter/material.dart';
import 'package:unity/features/impact/presentation/screens/impact_leaderboard_screen.dart';
import 'package:unity/features/leaderboard/presentation/screens/leaderboard_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:intl/intl.dart';
import 'package:unity/services/app_config_service.dart';

class HomeStatsCards extends StatefulWidget {
  final int livesImpacted;
  final int coins;

  const HomeStatsCards({
    super.key,
    required this.livesImpacted,
    required this.coins,
  });

  @override
  State<HomeStatsCards> createState() => _HomeStatsCardsState();
}

class _HomeStatsCardsState extends State<HomeStatsCards> {
  @override
  Widget build(BuildContext context) {
    final showImpact = AppConfigService.instance.isFeatureEnabled('impact_score') &&
        AppConfigService.instance.isWidgetEnabled('impact_tracker');
    final showCoins = AppConfigService.instance.isFeatureEnabled('coins_wallet') &&
        AppConfigService.instance.isFeatureEnabled('leaderboard') &&
        AppConfigService.instance.isWidgetEnabled('leaderboard_preview');

    if (!showImpact && !showCoins) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Row(
        children: [
          if (showImpact)
            Expanded(
              child: _buildStatCard(
                context,
                title: AppConfigService.instance.translate('lives_impacted', 'Lives Impacted'),
                value: NumberFormat.decimalPattern('en_us').format(widget.livesImpacted),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ImpactLeaderboardScreen(),
                  ),
                ),
              ),
            ),
          if (showImpact && showCoins) const SizedBox(width: 8),
          if (showCoins)
            Expanded(
              child: _buildStatCard(
                context,
                title: AppConfigService.instance.translate('coins', 'Coins Earned'),
                value: NumberFormat.decimalPattern('en_us').format(widget.coins),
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
    required String title,
    required String value,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 2),
            spreadRadius: 0,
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
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColor.textSecondary,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        value,
                        style: AppTypography.headingLarge.copyWith(
                          fontSize: 16,
                          color: AppColor.textHeading,
                          fontWeight: FontWeight.w800,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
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
