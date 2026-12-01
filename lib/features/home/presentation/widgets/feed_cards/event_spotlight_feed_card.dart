import 'package:flutter/material.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/theme/app_color.dart';
import 'package:unity_app/core/theme/app_typography.dart';
import 'package:unity_app/features/events/domain/entities/event_entity.dart';

enum EventSpotlightScope { city, circle, global, speedCollab }

/// Style 1: Community Spotlight Post format for Upcoming Events Spotlight.
/// Uses the app's brand red-blue gradient for the primary action button.
class EventSpotlightFeedCard extends StatelessWidget {
  final EventEntity? event;
  final EventSpotlightScope scope;
  final String? title;
  final String? dateString;
  final String? locationString;
  final int? attendeesCount;
  final VoidCallback? onViewDetails;
  final VoidCallback? onDismiss;

  const EventSpotlightFeedCard({
    super.key,
    this.event,
    this.scope = EventSpotlightScope.city,
    this.title,
    this.dateString,
    this.locationString,
    this.attendeesCount,
    this.onViewDetails,
    this.onDismiss,
  });

  static const _months = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MAY',
    'JUN',
    'JUL',
    'AUG',
    'SEP',
    'OCT',
    'NOV',
    'DEC',
  ];

  EventSpotlightScope get _resolvedScope {
    if (scope == EventSpotlightScope.speedCollab) {
      return EventSpotlightScope.speedCollab;
    }
    if (event != null) {
      final type = event!.eventType.toLowerCase();
      final cat = event!.eventCategory.toLowerCase();
      final t = event!.title.toLowerCase();
      if (t.contains('speed') ||
          type.contains('speed') ||
          cat.contains('speed')) {
        return EventSpotlightScope.speedCollab;
      }
      if (type.contains('circle') || cat.contains('circle')) {
        return EventSpotlightScope.circle;
      }
      if (type.contains('global') ||
          cat.contains('global') ||
          event!.mode.toLowerCase() == 'online') {
        return EventSpotlightScope.global;
      }
      return EventSpotlightScope.city;
    }
    return scope;
  }

  String get _resolvedTitle {
    if (title != null && title!.isNotEmpty) return title!;
    if (event != null && event!.title.isNotEmpty) return event!.title;
    return '';
  }

  String get _resolvedDay {
    if (event?.startAt != null) {
      return event!.startAt!.day.toString().padLeft(2, '0');
    }
    return '';
  }

  String get _resolvedMonth {
    if (event?.startAt != null &&
        event!.startAt!.month >= 1 &&
        event!.startAt!.month <= 12) {
      return _months[event!.startAt!.month - 1];
    }
    return '';
  }

  String get _resolvedScopeLabel {
    if (event?.eventCategory != null && event!.eventCategory.isNotEmpty) {
      return event!.eventCategory;
    }
    switch (_resolvedScope) {
      case EventSpotlightScope.city:
        return 'City Networking Meetup';
      case EventSpotlightScope.circle:
        return 'Circle Exclusive Meetup';
      case EventSpotlightScope.global:
        return 'Global Virtual Summit';
      case EventSpotlightScope.speedCollab:
        return 'Speed Networking Event';
    }
  }

  String get _resolvedLocation {
    if (locationString != null && locationString!.isNotEmpty) {
      return locationString!;
    }
    if (event != null) {
      if (event!.location != null && event!.location!.isNotEmpty) {
        return event!.location!;
      }
      if (event!.mode.toLowerCase() == 'online') return 'Virtual Event (App)';
      if (event!.circle?.name != null && event!.circle!.name.isNotEmpty) {
        return '${event!.circle!.name} · In-Person';
      }
      if (event!.mode.isNotEmpty) return event!.mode;
    }
    return 'In-Person Meetup';
  }

  int get _resolvedAttendees {
    if (attendeesCount != null) return attendeesCount!;
    if (event != null && event!.registeredCount > 0) {
      return event!.registeredCount;
    }
    return 0;
  }

  void _handleView(BuildContext context) {
    if (onViewDetails != null) {
      onViewDetails!();
    } else if (event != null && event!.eventId.isNotEmpty) {
      Navigator.of(context).pushNamed(
        AppRoutes.eventDetail,
        arguments: event,
      );
    } else {
      Navigator.of(context).pushNamed(AppRoutes.events);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_resolvedTitle.isEmpty && event == null) {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor =
        isDark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary;
    final secondaryTextColor =
        isDark ? AppColor.darkTextSecondary : AppColor.lightTextSecondary;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColor.darkBorder : AppColor.lightBorder,
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.035),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Top Eye-Catching Red-Blue Brand Gradient Accent Strip ──
            Container(
              height: 3,
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: AppColor.brandGradient,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
          // ── Post Card Header (Event Spotlight) ──
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColor.secondaryBlue.withValues(alpha: 0.12),
                ),
                child: const Icon(
                  Icons.event_available_rounded,
                  color: AppColor.secondaryBlue,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Upcoming Event',
                      style: AppTypography.titleSmall.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: primaryTextColor,
                      ),
                    ),
                    Text(
                      _resolvedScopeLabel,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: secondaryTextColor,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              if (onDismiss != null)
                GestureDetector(
                  onTap: onDismiss,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: secondaryTextColor,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 10),

          // ── Post Body Text ──
          Text(
            'Join upcoming meetings and events to connect and collaborate with fellow peers in person.',
            style: TextStyle(
              fontSize: 12.5,
              color: isDark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary,
              height: 1.35,
            ),
          ),

          const SizedBox(height: 12),

          // ── Inner Embedded Box (Date + Event Details) ──
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _handleView(context),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColor.darkSurfaceSubtle
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isDark ? AppColor.darkBorder : AppColor.lightBorder,
                    width: 0.8,
                  ),
                ),
                child: Row(
                  children: [
                    // Brand Gradient Date Block
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: AppColor.brandGradient,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF1D4ED8).withValues(alpha: 0.25),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: _resolvedDay.isNotEmpty
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _resolvedMonth,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                Text(
                                  _resolvedDay,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            )
                          : const Center(
                              child: Icon(
                                Icons.calendar_month_rounded,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                    ),

                    const SizedBox(width: 12),

                    // Event Info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _resolvedTitle,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: primaryTextColor,
                              height: 1.3,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '📍 $_resolvedLocation',
                            style: TextStyle(
                              fontSize: 11,
                              color: secondaryTextColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _resolvedAttendees > 0
                                ? '👥 $_resolvedAttendees Peers attending'
                                : '👥 Open for Registration',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColor.secondaryBlue,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 13,
                      color: AppColor.secondaryBlue,
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // ── Action Button with Brand Red-Blue Gradient ──
          Container(
            width: double.infinity,
            height: 38,
            decoration: BoxDecoration(
              gradient: AppColor.brandGradient,
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1D4ED8).withValues(alpha: 0.25),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _handleView(context),
                borderRadius: BorderRadius.circular(8),
                child: const Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.calendar_month_rounded,
                          color: Colors.white, size: 15),
                      SizedBox(width: 6),
                      Text(
                        'View Event',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  ],
),
),
);
  }
}
