import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/app_date_formatter.dart';
import '../../domain/entities/event_registration_entity.dart';

enum MyEventAction {
  pass('View Pass & QR', Icons.qr_code_rounded),
  upcoming('View Speed Networking', Icons.groups_rounded),
  live('Join Now', Icons.videocam_rounded),
  history('View Networking History', Icons.history_rounded);

  const MyEventAction(this.label, this.icon);
  final String label;
  final IconData icon;

  static MyEventAction forRegistration(EventRegistrationEntity item) {
    if (!item.isSpeedNetworking) return pass;
    final now = DateTime.now();
    final status = item.eventStatus?.toLowerCase();
    if (const {'past', 'completed', 'ended', 'finished'}.contains(status) ||
        (item.endAt != null && !now.isBefore(item.endAt!))) {
      return history;
    }
    if (const {'live', 'ongoing', 'in_progress'}.contains(status) ||
        (item.startAt != null && !now.isBefore(item.startAt!) &&
            (item.endAt == null || now.isBefore(item.endAt!)))) {
      return live;
    }
    return upcoming;
  }
}

class MyEventCardItem extends StatelessWidget {
  final EventRegistrationEntity item;
  final VoidCallback onTap;
  final ValueChanged<MyEventAction> onAction;

  const MyEventCardItem({
    super.key,
    required this.item,
    required this.onTap,
    required this.onAction,
  });

  static const _months = [
    'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
    'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColor.primaryBlue : AppColor.primaryBlue;
    final dt = item.startAt;
    final action = MyEventAction.forRegistration(item);

    final dayStr = dt != null ? dt.day.toString().padLeft(2, '0') : '—';
    final monthStr = dt != null ? _months[dt.month - 1] : 'EVENT';

    final isConfirmed = item.isConfirmed;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSurface : AppColor.lightSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColor.darkBorder : AppColor.lightBorder,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Calendar Badge
                  Column(
                    children: [
                      Text(
                        dayStr,
                        style: AppTypography.displayLarge.copyWith(
                          color: primary,
                          fontSize: 22,
                          fontWeight: FontWeight.w500,
                          height: 1.1,
                        ),
                      ),
                      Text(
                        monthStr,
                        style: AppTypography.labelSmall.copyWith(
                          color: isDark ? AppColor.darkTextSecondary : AppColor.lightTextSecondary,
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  // Title & Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.eventTitle ?? 'Event Pass',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleMedium.copyWith(
                            color: isDark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (item.startAt != null)
                          Text(
                            AppDateFormatter.formatEventDateTime(item.startAt, item.endAt),
                            style: AppTypography.bodySmall.copyWith(
                              color: isDark ? AppColor.darkTextSecondary : AppColor.lightTextSecondary,
                            ),
                          ),
                        if (item.location != null && item.location!.isNotEmpty)
                          Text(
                            item.location!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodySmall.copyWith(
                              color: isDark ? AppColor.darkTextSecondary : AppColor.lightTextSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  // Status Chip
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: (isConfirmed ? AppColor.success : AppColor.warning)
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      item.status.toUpperCase(),
                      style: AppTypography.labelSmall.copyWith(
                        color: isConfirmed ? AppColor.success : AppColor.warning,
                        fontSize: 9,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Action Button
              SizedBox(
                width: double.infinity,
                height: 34,
                child: isConfirmed
                    ? OutlinedButton.icon(
                        onPressed: () => onAction(action),
                        icon: Icon(action.icon, size: 15),
                        label: Text(
                          action.label,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: primary,
                          side: BorderSide(color: primary),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                      )
                    : (item.isPendingApproval
                        ? OutlinedButton.icon(
                            onPressed: onTap,
                            icon: const Icon(Icons.hourglass_top_rounded, size: 15),
                            label: const Text(
                              'Pending Approval',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFD97706),
                              side: const BorderSide(color: Color(0xFFD97706)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                          )
                        : OutlinedButton.icon(
                            onPressed: onTap,
                            icon: const Icon(Icons.payment_rounded, size: 15),
                            label: const Text(
                              'Pay Fees',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF2563EB),
                              side: const BorderSide(color: Color(0xFF2563EB)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                          )),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
