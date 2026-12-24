import 'package:flutter/material.dart';

import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import 'home_speed_networking_shine.dart';

/// Looks like the card's button; the whole card handles the tap.
class HomeSpeedNetworkingAction extends StatelessWidget {
  const HomeSpeedNetworkingAction({
    super.key,
    required this.isLive,
    required this.isRegistered,
  });

  final bool isLive;
  final bool isRegistered;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isWaiting = !isLive && isRegistered;
    final (label, background, foreground) = isLive
        ? ('Join now', AppColor.white, AppColor.primaryBlue)
        : isWaiting
        ? (
            'Registered',
            AppColor.transparent,
            isDark ? AppColor.darkTextPrimary : AppColor.primaryBlue,
          )
        : ('Register', AppColor.primaryBlue, AppColor.white);
    final radius = BorderRadius.circular(24);
    final button = Container(
      constraints: const BoxConstraints(minHeight: 40),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: radius,
        border: isWaiting ? Border.all(color: foreground, width: 1.5) : null,
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          label,
          style: AppTypography.labelMedium.copyWith(color: foreground),
        ),
      ),
    );
    // Only a button that asks for something moves.
    if (isWaiting) return button;
    return HomeSpeedNetworkingShine(
      color: foreground.withValues(alpha: isLive ? 0.2 : 0.4),
      borderRadius: radius,
      child: button,
    );
  }
}
