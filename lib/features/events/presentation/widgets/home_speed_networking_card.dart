import 'package:flutter/material.dart';

import '../../../../core/theme/app_color.dart';
import 'home_speed_networking_action.dart';
import 'home_speed_networking_live_dot.dart';
import 'home_speed_networking_times.dart';
import 'home_speed_networking_title.dart';

/// Compact Speed Networking card at the top of Home. The title wraps and is
/// never cut; a live event fills the whole card with blue so it stands out.
class HomeSpeedNetworkingCard extends StatelessWidget {
  const HomeSpeedNetworkingCard({
    super.key,
    required this.title,
    required this.statusText,
    required this.detailText,
    required this.isLive,
    required this.isRegistered,
    required this.waitingAnimation,
    required this.onTap,
  });

  final String title;

  /// The countdown, or that the event is live.
  final String statusText;

  /// The start time, or the time left.
  final String detailText;
  final bool isLive;
  final bool isRegistered;

  /// Shown until the event is live.
  final Widget waitingAnimation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColor.darkSurface : AppColor.white;
    final radius = BorderRadius.circular(16);

    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: isLive ? AppColor.primaryBlue : surface,
          borderRadius: radius,
          border: Border.all(color: AppColor.primaryBlue, width: 1.5),
        ),
        child: Material(
          color: AppColor.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _LeadingTile(
                    isLive: isLive,
                    child: isLive
                        ? const HomeSpeedNetworkingLiveDot()
                        : waitingAnimation,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        HomeSpeedNetworkingTitle(title: title, isLive: isLive),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: HomeSpeedNetworkingTimes(
                                statusText: statusText,
                                detailText: detailText,
                                isLive: isLive,
                              ),
                            ),
                            const SizedBox(width: 8),
                            HomeSpeedNetworkingAction(
                              isLive: isLive,
                              isRegistered: isRegistered,
                            ),
                          ],
                        ),
                      ],
                    ),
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

class _LeadingTile extends StatelessWidget {
  const _LeadingTile({required this.isLive, required this.child});

  final bool isLive;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: isLive
          ? AppColor.white.withValues(alpha: 0.16)
          : AppColor.primaryBlue.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(12),
    ),
    child: child,
  );
}
