import 'package:flutter/material.dart';

import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import 'home_speed_networking_action.dart';
import 'home_speed_networking_times.dart';

/// Speed Networking card at the top of Home. The title is never cut, and a live
/// event turns the whole card into the brand gradient so it stands out.
class HomeSpeedNetworkingCard extends StatelessWidget {
  const HomeSpeedNetworkingCard({
    super.key,
    required this.title,
    required this.statusText,
    required this.scheduleText,
    required this.actionLabel,
    required this.isLive,
    required this.leading,
    required this.onTap,
  });

  final String title;
  final String statusText;
  final String scheduleText;
  final String actionLabel;
  final bool isLive;
  final Widget leading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isLive
        ? AppColor.white
        : (isDark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary);
    final secondary = isLive
        ? AppColor.white.withValues(alpha: 0.88)
        : (isDark ? AppColor.darkTextSecondary : AppColor.lightTextSecondary);
    final radius = BorderRadius.circular(16);

    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: isDark ? AppColor.darkSurface : AppColor.white,
          gradient: isLive ? AppColor.brandGradient : null,
          borderRadius: radius,
          border: Border.all(
            color: isLive
                ? AppColor.white.withValues(alpha: 0.5)
                : AppColor.primaryBlue.withValues(alpha: 0.24),
          ),
          boxShadow: [
            BoxShadow(
              color: (isLive ? AppColor.primaryPink : AppColor.primaryBlue)
                  .withValues(alpha: isLive ? 0.32 : 0.08),
              blurRadius: isLive ? 16 : 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: AppColor.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!isLive) ...[leading, const SizedBox(width: 12)],
                      Expanded(
                        child: Text(
                          title,
                          style: AppTypography.titleMedium.copyWith(
                            color: primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: HomeSpeedNetworkingTimes(
                          statusText: statusText,
                          scheduleText: scheduleText,
                          statusColor: isLive
                              ? AppColor.white
                              : AppColor.primaryPink,
                          scheduleColor: secondary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      HomeSpeedNetworkingAction(
                        label: actionLabel,
                        isLive: isLive,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
