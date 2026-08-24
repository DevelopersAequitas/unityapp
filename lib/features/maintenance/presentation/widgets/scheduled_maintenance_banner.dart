import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/maintenance/data/models/maintenance_model.dart';
import 'package:unity/features/maintenance/domain/entities/maintenance_entity.dart';
import 'package:unity/features/maintenance/presentation/widgets/scheduled_maintenance_dialog.dart';
import 'package:unity/services/maintenance_service.dart';
import 'package:unity/theme/typography/app_typography.dart';

/// ScheduledMaintenanceBanner - Non-disruptive informational card on Home tab
class ScheduledMaintenanceBanner extends StatelessWidget {
  const ScheduledMaintenanceBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<MaintenanceEntity>(
      valueListenable: MaintenanceService.instance.maintenanceEntityNotifier,
      builder: (context, entity, _) {
        if (!entity.isScheduled || entity.isActive || entity.isCompleted) {
          return const SizedBox.shrink();
        }

        final remaining = entity.timeRemainingUntilStart;
        String countdownText = '';
        if (remaining != null && !remaining.isNegative) {
          if (remaining.inHours > 0) {
            countdownText =
                'Starts in ${remaining.inHours}h ${remaining.inMinutes % 60}m';
          } else if (remaining.inMinutes > 0) {
            countdownText = 'Starts in ${remaining.inMinutes}m';
          } else {
            countdownText = 'Starting shortly';
          }
        }

        String timeWindowText = '';
        if (entity is MaintenanceModel) {
          timeWindowText = (entity as MaintenanceModel).formattedTimeWindow;
        }

        return GestureDetector(
          onTap: () => ScheduledMaintenanceDialog.show(context, entity),
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFFFDE68A),
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: Color(0xFFFEF3C7),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.schedule_rounded,
                        size: 16,
                        color: Color(0xFFD97706),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        entity.title.isNotEmpty
                            ? entity.title
                            : 'We’re under maintenance',
                        style: AppTypography.subtitle.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF92400E),
                        ),
                      ),
                    ),
                    if (countdownText.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFDE68A),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          countdownText,
                          style: AppTypography.caption.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF78350F),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  entity.message.isNotEmpty
                      ? entity.message
                      : "We’re making a few improvements to the platform. The app will be back shortly. Thanks for waiting with us ❤️",
                  style: AppTypography.bodySmall.copyWith(
                    fontSize: 13,
                    color: const Color(0xFF78350F),
                    height: 1.35,
                  ),
                ),
                if (timeWindowText.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Iconsax.calendar_1,
                        size: 13,
                        color: Color(0xFFB45309),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          timeWindowText,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFB45309),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 16,
                        color: Color(0xFFB45309),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
