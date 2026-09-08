import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';
import 'package:unity/models/event_model.dart';
import 'package:unity/features/peers/domain/utils/event_scope_helper.dart';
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
  final String? userCity;
  final Set<String> joinedCircleIds;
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
    this.userCity,
    this.joinedCircleIds = const {},
    required this.onBookmarkTap,
    required this.onRegisterTap,
    required this.onShowQRCodeTap,
    required this.onCancelAttendanceTap,
    required this.onOpenUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    String timeStr;
    if (event.displayTime.isNotEmpty) {
      final parts = event.displayTime.split(RegExp(r'\s*-\s*|\s*to\s*'));
      timeStr = parts.first.trim();
    } else {
      final startLocal = event.startAt.toLocal();
      timeStr = DateFormat('h:mm a').format(startLocal);
    }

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

    final scopeCategory = EventScopeHelper.classifyEvent(
      event,
      userCity: userCity,
      joinedCircleIds: joinedCircleIds,
    );
    final scopeLabel = EventScopeHelper.getCategoryLabel(scopeCategory);
    final scopeBgColor = EventScopeHelper.getCategoryBadgeBgColor(scopeCategory);
    final scopeTextColor = EventScopeHelper.getCategoryBadgeTextColor(scopeCategory);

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
        // 1. Scope Badge + Status Badge + Bookmark
        Row(
          children: [
            // Scope Category Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: scopeBgColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                scopeLabel,
                style: TextStyle(
                  color: scopeTextColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.3,
                ),
              ),
            ),
            const SizedBox(width: 6),
            // Live / Status Badge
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

        // 2. Circle / Organizer Context (if present)
        if (event.circle != null &&
            event.circle!.name.trim().toLowerCase() !=
                event.title.trim().toLowerCase()) ...[
          Row(
            children: [
              Icon(Iconsax.activity, size: 12, color: AppColor.primary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  event.circle!.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColor.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
        ],

        // 3. Title
        Text(
          event.title,
          style: AppTypography.titleSmall.bold.copyWith(
            color: AppColor.textPrimary,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 8),

        // 4. Speakers (if any present in API)
        if (event.speakers.isNotEmpty) ...[
          Row(
            children: [
              Icon(Iconsax.microphone, size: 14, color: AppColor.textSecondary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  event.speakers.map((s) => s.name).take(2).join(', ') +
                      (event.speakers.length > 2
                          ? ' +${event.speakers.length - 2} more'
                          : ''),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColor.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
        ],

        // 5. Location / Venue
        Row(
          children: [
            Icon(
              isOnline ? Iconsax.video : Iconsax.location,
              size: 14,
              color: AppColor.textSecondary,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                event.locationText ??
                    event.location?.venueName ??
                    (event.location?.city != null
                        ? '${event.location!.city}${event.location?.state != null ? ', ${event.location!.state}' : ''}'
                        : (isOnline ? 'Online Meeting' : 'In-Person')),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColor.textSecondary, fontSize: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),

        // 6. Time & Pricing / Seats Row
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
            // Price / Free Tag
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: event.isPaid
                    ? const Color(0xFFF59E0B).withValues(alpha: 0.1)
                    : const Color(0xFF10B981).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                event.isPaid ? '₹${event.ticketPrice}' : 'Free',
                style: TextStyle(
                  color: event.isPaid
                      ? const Color(0xFFD97706)
                      : const Color(0xFF059669),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // 7. CTA Button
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
