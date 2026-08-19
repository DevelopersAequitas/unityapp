import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';
import 'package:unity/models/event_model.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'event_cta_button.dart';

class EventTimelineTile extends StatelessWidget {
  final EventModel event;
  final bool isLast;
  final bool isBookmarked;
  final bool isRegisteringThisEvent;
  final bool isCirclePeer;
  final bool hasAnyCircle;
  final VoidCallback onBookmarkTap;
  final VoidCallback onRegisterTap;
  final VoidCallback onShowQRCodeTap;
  final VoidCallback onCancelAttendanceTap;
  final ValueChanged<String> onOpenUrl;
  final VoidCallback onTap;

  const EventTimelineTile({
    super.key,
    required this.event,
    required this.isLast,
    required this.isBookmarked,
    required this.isRegisteringThisEvent,
    required this.isCirclePeer,
    required this.hasAnyCircle,
    required this.onBookmarkTap,
    required this.onRegisterTap,
    required this.onShowQRCodeTap,
    required this.onCancelAttendanceTap,
    required this.onOpenUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final startLocal = event.startAt.toLocal();
    final timeStr = DateFormat('h:mm a').format(startLocal);
    final now = DateTime.now();
    final isLive = now.isAfter(event.startAt) && now.isBefore(event.endAt);
    final isRegistered = event.userRegistration?.isRegistered == true;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Time Column
          SizedBox(
            width: 65,
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    timeStr,
                    textAlign: TextAlign.end,
                    style: AppTypography.captionSmall.bold.copyWith(
                      color: isLive ? AppColor.primary : AppColor.textPrimary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),

          // 2. Timeline Vertical Line & Dot
          SizedBox(
            width: 20,
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 18),
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: isLive
                        ? Colors.red
                        : isRegistered
                        ? AppColor.primary
                        : AppColor.borderLight,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: (isLive ? Colors.red : AppColor.primary)
                            .withValues(alpha: 0.25),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Container(
                    width: isLast ? 0 : 2,
                    color: AppColor.borderLight.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // 3. Compact Event Card
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColor.borderLight.withValues(alpha: 0.8),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: _buildCardContent(context, isLive, isRegistered),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardContent(
    BuildContext context,
    bool isLive,
    bool isRegistered,
  ) {
    final now = DateTime.now();
    final isEnded = now.isAfter(event.endAt);
    final isOnline =
        event.mode?.toLowerCase() == 'online' ||
        event.onlineMeetingUrl != null ||
        event.location == null;

    final statusText = isEnded
        ? 'Ended'
        : isRegistered
        ? 'Registered'
        : isLive
        ? 'Live Now'
        : 'Upcoming';

    final statusColor = isEnded
        ? AppColor.textSecondary
        : isRegistered
        ? const Color(0xFF059669)
        : isLive
        ? Colors.red
        : AppColor.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header row: Status + Circle + Bookmark
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                statusText,
                style: TextStyle(
                  color: statusColor,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 6),
            if (event.circle != null)
              Expanded(
                child: Text(
                  event.circle!.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColor.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
            else
              const Spacer(),
            GestureDetector(
              onTap: onBookmarkTap,
              child: Icon(
                isBookmarked ? Icons.bookmark : Icons.bookmark_outline,
                color: isBookmarked ? AppColor.primary : AppColor.textSecondary,
                size: 20,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Title
        Text(
          event.title,
          style: AppTypography.titleSmall.bold.copyWith(
            color: AppColor.textPrimary,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 8),

        // Location
        Row(
          children: [
            Icon(Iconsax.location, size: 14, color: AppColor.textSecondary),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                event.locationText ??
                    event.location?.venueName ??
                    (isOnline ? 'Online Meeting' : 'In-Person'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColor.textSecondary, fontSize: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),

        // Time / Duration
        Row(
          children: [
            Icon(Iconsax.clock, size: 14, color: AppColor.textSecondary),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                '${event.displayTime} (${event.displayDate})',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColor.textSecondary, fontSize: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // CTA Button
        SizedBox(
          width: double.infinity,
          child: EventCTAButton(
            event: event,
            isRegisteringThisEvent: isRegisteringThisEvent,
            isLive: isLive,
            isRegistered: isRegistered,
            isCirclePeer: isCirclePeer,
            hasAnyCircle: hasAnyCircle,
            onRegisterTap: onRegisterTap,
            onShowQRCodeTap: onShowQRCodeTap,
            onCancelAttendanceTap: onCancelAttendanceTap,
            onOpenUrl: onOpenUrl,
          ),
        ),
      ],
    );
  }
}
