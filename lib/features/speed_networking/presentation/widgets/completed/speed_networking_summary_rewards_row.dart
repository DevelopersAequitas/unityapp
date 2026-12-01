import 'package:flutter/material.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/app_asset_icon.dart';

/// Session rewards shown under the shareable creative: lives impacted and
/// coins earned. Quiet recognition, not confetti.
class SpeedNetworkingSummaryRewardsRow extends StatelessWidget {
  final int impactCount;
  final String formattedCoins;

  const SpeedNetworkingSummaryRewardsRow({
    super.key,
    required this.impactCount,
    required this.formattedCoins,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final border = isDark ? AppColor.darkBorder : AppColor.lightBorder;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSurfaceSubtle : AppColor.lightSurfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            _Stat(
              asset: _lifeImpactAsset,
              fallbackIcon: Icons.favorite_border_rounded,
              value: '+$impactCount',
              label: 'Lives Impacted',
            ),
            VerticalDivider(width: 1, color: border),
            _Stat(
              asset: _coinAsset,
              fallbackIcon: Icons.toll_outlined,
              value: '+$formattedCoins',
              label: 'Coins Earned',
            ),
          ],
        ),
      ),
    );
  }
}

/// The app's own reward artwork, as used on profiles and highlights.
const String _lifeImpactAsset = 'assets/icons-svg/life_impact_2d.svg';
const String _coinAsset = 'assets/images/coin.png';

class _Stat extends StatelessWidget {
  final String asset;
  final IconData fallbackIcon;
  final String value;
  final String label;

  const _Stat({
    required this.asset,
    required this.fallbackIcon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppAssetIcon(
            assetPath: asset,
            width: 24,
            height: 24,
            fallbackIcon: fallbackIcon,
            fallbackColor: AppColor.primaryBlue,
            fallbackSize: 24,
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: AppTypography.titleLarge.copyWith(
                color: isDark
                    ? AppColor.darkTextPrimary
                    : AppColor.lightTextPrimary,
              ),
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(
              color: isDark
                  ? AppColor.darkTextSecondary
                  : AppColor.lightTextSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
