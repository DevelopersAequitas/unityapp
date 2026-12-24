import 'package:flutter/material.dart';
import '../services/activity_limits_service.dart';
import '../theme/app_color.dart';
import '../theme/app_typography.dart';

/// "1 of 2 left", for a Peer whose plan limits [activityKey]. The numbers come
/// from the server. Shows nothing when there is no limit.
class ActivityLimitNote extends StatelessWidget {
  final String activityKey;

  const ActivityLimitNote(this.activityKey, {super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: ActivityLimitsService.instance.limits,
    builder: (context, limits, _) {
      final limit = limits[activityKey];
      final total = limit?.limit;
      final left = limit?.remaining;
      if (limit == null ||
          !limit.showCounter ||
          total == null ||
          left == null) {
        return const SizedBox.shrink();
      }
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final resetsAt = limit.resetsAt;
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          [
            '$left of $total left on your plan',
            if (resetsAt != null)
              'resets ${MaterialLocalizations.of(context).formatShortMonthDay(resetsAt)}',
          ].join(', '),
          textAlign: TextAlign.center,
          style: AppTypography.bodySmall.copyWith(
            color: isDark
                ? AppColor.darkTextSecondary
                : AppColor.lightTextSecondary,
          ),
        ),
      );
    },
  );
}
