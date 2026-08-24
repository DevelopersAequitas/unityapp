import 'package:flutter/material.dart';
import 'package:unity/features/maintenance/data/models/maintenance_model.dart';
import 'package:unity/features/maintenance/domain/entities/maintenance_entity.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

/// MaintenanceTimerCard - Premium Peers Global countdown & status widget
class MaintenanceTimerCard extends StatelessWidget {
  final MaintenanceEntity entity;
  final Duration remaining;

  const MaintenanceTimerCard({
    super.key,
    required this.entity,
    required this.remaining,
  });

  @override
  Widget build(BuildContext context) {
    final hours = remaining.inHours.toString().padLeft(2, '0');
    final minutes = (remaining.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (remaining.inSeconds % 60).toString().padLeft(2, '0');

    final isScheduledOnly = entity.isScheduled && !entity.isActive;
    final isFinished = remaining <= Duration.zero;

    String returnTimeText = 'shortly';
    if (entity is MaintenanceModel) {
      returnTimeText = (entity as MaintenanceModel).formattedReturnTime;
    } else if (entity.endTime != null) {
      returnTimeText =
          '${entity.endTime!.hour.toString().padLeft(2, '0')}:${entity.endTime!.minute.toString().padLeft(2, '0')}';
    }

    final durationMins = entity.expectedDurationMinutes;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: AppColor.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColor.primary.withValues(alpha: 0.12),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColor.primary.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          // Live status badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: isScheduledOnly
                  ? const Color(0xFFFEF3C7)
                  : AppColor.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: isScheduledOnly
                        ? const Color(0xFFD97706)
                        : AppColor.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  isScheduledOnly
                      ? 'SCHEDULED MAINTENANCE'
                      : 'MAINTENANCE IN PROGRESS',
                  style: AppTypography.caption.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isScheduledOnly
                        ? const Color(0xFF92400E)
                        : AppColor.primary,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Countdown Units Row
          if (!isFinished) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildDigitBox(hours, 'HOURS'),
                _buildSeparator(),
                _buildDigitBox(minutes, 'MINUTES'),
                _buildSeparator(),
                _buildDigitBox(seconds, 'SECONDS'),
              ],
            ),
          ] else ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColor.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Finishing up improvements...',
                    style: AppTypography.body.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColor.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),

          // Estimated return subtext
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.access_time_rounded,
                size: 14,
                color: AppColor.textSecondary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  durationMins != null && durationMins > 0
                      ? 'Duration: $durationMins mins • Expected back $returnTimeText'
                      : 'Expected back $returnTimeText',
                  style: AppTypography.caption.copyWith(
                    fontWeight: FontWeight.w500,
                    color: AppColor.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDigitBox(String digits, String label) {
    return Column(
      children: [
        Container(
          constraints: const BoxConstraints(minWidth: 54),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: AppColor.backgroundDark,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: AppColor.cardBorder,
              width: 1.0,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            digits,
            style: AppTypography.title.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColor.primaryDark,
              letterSpacing: 1.2,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: AppTypography.caption.copyWith(
            fontSize: 9,
            fontWeight: FontWeight.w600,
            color: AppColor.textSecondary,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildSeparator() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Text(
        ':',
        style: AppTypography.title.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColor.textSecondary.withValues(alpha: 0.5),
        ),
      ),
    );
  }
}
