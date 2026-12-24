import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/speed_networking_event_entity.dart';

class SpeedNetworkingLobbyCard extends StatelessWidget {
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  final SpeedNetworkingEventEntity event;

  const SpeedNetworkingLobbyCard({super.key, required this.event});

  String _formatFullEventSchedule(SpeedNetworkingEventEntity event) {
    final start = event.startDateTime;
    final end = event.endDateTime;
    if (start == null) {
      return event.scheduledStartTime.isNotEmpty
          ? event.scheduledStartTime
          : 'Schedule TBA';
    }

    final month = _months[start.month - 1];
    final day = start.day;
    final startHour = start.hour % 12 == 0 ? 12 : start.hour % 12;
    final startMinute = start.minute.toString().padLeft(2, '0');
    final startAmpm = start.hour >= 12 ? 'PM' : 'AM';

    if (end != null) {
      final endHour = end.hour % 12 == 0 ? 12 : end.hour % 12;
      final endMinute = end.minute.toString().padLeft(2, '0');
      final endAmpm = end.hour >= 12 ? 'PM' : 'AM';
      return '$day $month ${start.year}, $startHour:$startMinute $startAmpm – $endHour:$endMinute $endAmpm';
    }

    return '$day $month ${start.year}, $startHour:$startMinute $startAmpm';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColor.darkSurface : AppColor.lightSurface;
    final border = isDark ? AppColor.darkBorder : AppColor.lightBorder;
    final textPrimary = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final textSecondary = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;

    final isEnded = event.isEndedByTimeOrStatus;
    final isLive =
        !isEnded &&
        (event.isStartedByTime ||
            event.status.toLowerCase() == 'live' ||
            event.status.toLowerCase() == 'in_progress' ||
            event.status.toLowerCase() == 'active' ||
            event.status.toLowerCase() == 'started');

    final startDt = event.startDateTime;
    final isUpcoming =
        !isEnded &&
        !isLive &&
        (event.scheduledStartTime.isNotEmpty ||
            (startDt != null && startDt.isAfter(DateTime.now())));

    final bannerUrl = event.bannerUrl.trim();
    final roundMinutes = event.roundDurationSeconds > 0
        ? (event.roundDurationSeconds / 60).ceil()
        : 3;

    final Widget statusPill;
    if (isEnded) {
      statusPill = _buildTag('ENDED', AppColor.error);
    } else if (isLive) {
      statusPill = _buildTag('LIVE NOW', AppColor.error, showDot: true);
    } else if (isUpcoming) {
      statusPill = _buildTag('UPCOMING', AppColor.primaryBlue);
    } else {
      statusPill = _buildTag(event.status.toUpperCase(), AppColor.primaryBlue);
    }

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border, width: 1),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (bannerUrl.isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: CachedNetworkImage(
                imageUrl: bannerUrl,
                height: 132,
                width: double.infinity,
                fit: BoxFit.cover,
                errorWidget: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: 10),
          ],
          // Full width and no line limit, so the name is never cut. A title typed
          // with a literal "\n" reads as one line of text.
          Text(
            event.title.trim().isNotEmpty
                ? event.title.replaceAll(RegExp(r'\\n|\s+'), ' ').trim()
                : 'Speed Networking',
            style: AppTypography.titleMedium.copyWith(color: textPrimary),
          ),
          if (event.circleRestricted) ...[
            const SizedBox(height: 6),
            _buildTag(
              event.circleName?.isNotEmpty == true
                  ? event.circleName!
                  : 'Circle Only',
              AppColor.warning,
            ),
          ],
          if (event.description.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              event.description.trim(),
              style: AppTypography.bodySmall.copyWith(
                color: textSecondary,
                height: 1.4,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.calendar_month_rounded,
                size: 16,
                color: AppColor.primaryBlue,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _formatFullEventSchedule(event),
                  style: AppTypography.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              statusPill,
              _buildMetaPill(
                Icons.timer_outlined,
                '${roundMinutes}m per round',
                isDark,
              ),
              if (event.totalRounds > 0)
                _buildMetaPill(
                  Icons.repeat_rounded,
                  '${event.totalRounds} Rounds',
                  isDark,
                ),
              /* Commented out break flow for now
              if (event.breakDurationSeconds > 0)
                _buildMetaPill(
                  Icons.coffee_outlined,
                  '${event.breakDurationSeconds}s break',
                  isDark,
                ),
              */
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTag(String text, Color color, {bool showDot = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            text,
            style: AppTypography.labelSmall.copyWith(
              fontWeight: FontWeight.w600,
              color: color,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetaPill(IconData icon, String label, bool isDark) {
    final bg = isDark
        ? AppColor.darkSurfaceSubtle
        : AppColor.lightSurfaceSubtle;
    final textSecondary = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: textSecondary),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.bodySmall.copyWith(color: textSecondary),
          ),
        ],
      ),
    );
  }
}
