import 'package:flutter/material.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import 'speed_networking_blocked_peers_sheet.dart';

class SpeedNetworkingTopActionBar extends StatelessWidget {
  final VoidCallback? onBlockedPeersChanged;
  final EdgeInsetsGeometry padding;

  const SpeedNetworkingTopActionBar({
    super.key,
    this.onBlockedPeersChanged,
    this.padding = const EdgeInsets.fromLTRB(16, 10, 16, 4),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: _TopActionButton(
              icon: Icons.block_outlined,
              iconColor: AppColor.error,
              label: 'Blocked Peers',
              onTap: () => SpeedNetworkingBlockedPeersSheet.show(
                context,
                onChanged: onBlockedPeersChanged,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _TopActionButton(
              icon: Icons.history_rounded,
              iconColor: AppColor.primaryBlue,
              label: 'Networking History',
              onTap: () => AppRouter.toSpeedNetworkingHistory(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopActionButton extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;

  const _TopActionButton({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColor.darkSurface : AppColor.lightSurface;
    final border = isDark ? AppColor.darkBorder : AppColor.lightBorder;
    final textPrimary = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;

    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border, width: 1),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: iconColor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelMedium.copyWith(
                    color: textPrimary,
                    fontWeight: FontWeight.w600,
                    height: 1.15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
